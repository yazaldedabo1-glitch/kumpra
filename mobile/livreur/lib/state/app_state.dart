import 'package:flutter/widgets.dart';

import '../data/repository.dart';
import '../l10n.dart';
import '../models.dart';

/// État de l'app livreur : session, courses du jour, historique, cash en main.
class AppState extends ChangeNotifier {
  AppState(this.repository, {this.demo = false});

  final CourierRepository repository;
  final bool demo;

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

  void setLocale(String value) {
    locale = value;
    notifyListeners();
  }

  Future<void> signIn(String phone, String code) async {
    courier = await repository.verifyCode(phone, code);
    await refresh();
  }

  Future<void> signOut() async {
    await repository.logout();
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

  Future<void> pickUp(int id) => _apply(repository.pickUp(id));

  Future<void> deliver(int id, int cashCollected) => _apply(repository.deliver(id, cashCollected));

  Future<void> fail(int id, String reason) => _apply(repository.fail(id, reason));

  /// Met la course à jour localement puis recharge listes et cash.
  Future<void> _apply(Future<Delivery> action) async {
    final updated = await action;
    active = [for (final d in active) if (d.id != updated.id) d];
    history = [for (final d in history) if (d.id != updated.id) d];
    if (updated.status.active) {
      active = [...active, updated];
    } else {
      history = [updated, ...history];
    }
    notifyListeners();
    await refresh();
  }
}

/// Accès à l'état depuis les widgets (sans paquet externe).
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  static AppState of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
