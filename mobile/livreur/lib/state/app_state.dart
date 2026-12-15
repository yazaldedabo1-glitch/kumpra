import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';

import '../data/local_store.dart';
import '../data/offline_repository.dart';
import '../data/repository.dart';
import '../l10n.dart';
import '../theme.dart';
import '../models.dart';
import '../push/push_service.dart';

/// État de l'app livreur : session, courses du jour, historique, cash en main.
class AppState extends ChangeNotifier {
  AppState(this.repository, {this.demo = false, this.push = const NoPush(), LocalStore? store, Duration? retryEvery})
      : store = store ?? MemoryStore() {
    // actions en attente : nouvel essai régulier, sans attendre que le livreur tire la liste
    if (retryEvery != null) {
      _retry = Timer.periodic(retryEvery, (_) {
        if (signedIn && pendingActions > 0 && !loading && !simulatingOffline) refresh();
      });
    }
    locale = this.store.read('locale') ?? 'pt';
    K.use(this.store.read('theme'));
    _restoreSession();
    _offlineRepo?.offline.addListener(notifyListeners);
    _offlineRepo?.pending.addListener(notifyListeners);
    push.tokenRefresh.listen((t) {
      if (signedIn) registerDevice(token: t);
    });
    // nouvelle course : notification reçue app ouverte, ou touchée pour ouvrir l'app
    push.received.listen((_) {
      if (signedIn) refresh();
    });
    push.opened.listen((_) {
      if (signedIn) refresh();
    });
  }

  /// Notifications push (Firebase) ; [NoPush] sans configuration.
  final PushService push;
  String? _deviceToken;

  /// Envoie le jeton du téléphone au serveur après la connexion (ou quand Firebase le change).
  Future<void> registerDevice({String? token}) async {
    try {
      final t = token ?? await push.token();
      if (t == null || !signedIn) return;
      await repository.registerDevice(t);
      _deviceToken = t;
    } catch (_) {
      // hors ligne : on réessaiera à la prochaine connexion
    }
  }

  final CourierRepository repository;
  final bool demo;

  Timer? _retry;

  @override
  void dispose() {
    _retry?.cancel();
    super.dispose();
  }

  /// Session, langue, courses et actions en attente gardées sur le téléphone.
  final LocalStore store;

  OfflineRepository? get _offlineRepo => repository is OfflineRepository ? repository as OfflineRepository : null;

  /// Le dernier appel n'a pas pu joindre le serveur : l'app montre les données gardées.
  bool get offline => _offlineRepo?.offline.value ?? false;

  /// Actions faites sans réseau, pas encore envoyées.
  int get pendingActions => _offlineRepo?.pending.value ?? 0;

  /// Actions refusées par le serveur au dernier envoi (déjà faites ou plus possibles).
  int rejectedActions = 0;

  /// Démo : couper / rétablir le réseau pour essayer le mode hors ligne.
  void toggleOffline() {
    final repo = _offlineRepo;
    if (repo == null) return;
    repo.simulateOffline = !repo.simulateOffline;
    repo.offline.value = repo.simulateOffline;
    if (!repo.simulateOffline) unawaited(refresh());
  }

  bool get simulatingOffline => _offlineRepo?.simulateOffline ?? false;

  /// Le livreur reste connecté quand Android ferme l'app, même sans réseau.
  void _restoreSession() {
    try {
      final raw = store.read('session');
      if (raw == null) return;
      final saved = Courier.fromJson(Map<String, dynamic>.from(jsonDecode(raw) as Map));
      if (saved == null) return;
      repository.resume(saved);
      courier = saved;
      unawaited(refresh());
    } catch (_) {
      unawaited(store.write('session', null));
    }
  }

  String locale = 'pt';
  Courier? courier;
  List<Delivery> active = [];
  List<Delivery> history = [];
  CashSummary cash = const CashSummary(cashInHand: 0, deliveries: 0);
  bool loading = false;
  Object? error;

  S get s => S(locale);
  bool get signedIn => courier != null;
  int get cashToCollectToday => active.fold(0, (sum, d) => sum + d.cashToCollect);

  /// Thème choisi avec le bouton palette (voir kThemes dans theme.dart), gardé sur le téléphone.
  String get theme => K.palette.id;

  void setTheme(String id) {
    K.use(id);
    unawaited(store.write('theme', theme));
    notifyListeners();
  }

  void setLocale(String value) {
    locale = value;
    unawaited(store.write('locale', value));
    notifyListeners();
  }

  Future<void> signIn(String phone, String code) => _signedIn(repository.verifyCode(phone, code));

  /// Connexion par téléphone ou e-mail + mot de passe.
  Future<void> signInWithPassword(String login, String password) => _signedIn(repository.login(login, password));

  Future<void> setPassword({String? current, required String password}) => repository.setPassword(current: current, password: password);

  Future<void> _signedIn(Future<Courier> signingIn) async {
    courier = await signingIn;
    await store.write('session', jsonEncode(courier!.toJson()));
    unawaited(registerDevice());
    await refresh();
  }

  Future<void> signOut() async {
    await repository.logout(deviceToken: _deviceToken);
    _deviceToken = null;
    await store.write('session', null);
    courier = null;
    active = [];
    history = [];
    notifyListeners();
  }

  Future<void> refresh() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      // d'abord les actions faites sans réseau, pour que les listes rechargées en tiennent compte
      final repo = _offlineRepo;
      if (repo != null && repo.pending.value > 0) {
        await repo.flush();
        if (repo.rejected > 0) rejectedActions = repo.rejected;
      }
      final results = await Future.wait([repository.deliveries(), repository.deliveries(history: true), repository.cash()]);
      active = results[0] as List<Delivery>;
      history = results[1] as List<Delivery>;
      cash = results[2] as CashSummary;
    } catch (e) {
      error = e;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Delivery? find(int id) => [...active, ...history].where((d) => d.id == id).firstOrNull;

  void dismissRejected() {
    rejectedActions = 0;
    notifyListeners();
  }

  Future<void> pickUp(int id) => _apply(repository.pickUp(id));

  Future<void> deliver(int id, int cashCollected, {String? code}) => _apply(repository.deliver(id, cashCollected, code: code));

  Future<void> fail(int id, String reason) => _apply(repository.fail(id, reason));

  /// Met la course à jour localement puis recharge listes et cash.
  Future<void> _apply(Future<Delivery> action) async {
    final before = pendingActions;
    final updated = await action;
    active = [for (final d in active) if (d.id != updated.id) d];
    history = [for (final d in history) if (d.id != updated.id) d];
    if (updated.status.active) {
      active = [...active, updated];
    } else {
      history = [updated, ...history];
    }
    notifyListeners();
    // gardée pour plus tard : pas la peine d'attendre le réseau pour recharger
    if (pendingActions > before) {
      if (updated.status == DeliveryStatus.delivered) {
        cash = CashSummary(cashInHand: cash.cashInHand + (updated.cashCollected ?? 0), deliveries: cash.deliveries + 1);
        notifyListeners();
      }
      return;
    }
    await refresh();
  }
}

/// Accès à l'état depuis les widgets (sans paquet externe).
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  static AppState of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
