import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';

import '../data/demo_repository.dart';
import '../data/local_store.dart';
import '../data/repository.dart';
import '../l10n.dart';
import '../media.dart';
import '../models.dart';
import '../push/push_service.dart';
import '../theme.dart';

/// État de l'app vendeur : session, boutique (ouverture puis gestion), commandes, produits, revenus.
class AppState extends ChangeNotifier {
  AppState(this.repository, {this.demo = false, this.push = const NoPush(), LocalStore? store, Duration? pollEvery, MediaPicker? media})
    : store = store ?? MemoryStore(),
      media = media ?? DeviceMediaPicker() {
    locale = this.store.read('locale') ?? 'pt';
    K.use(this.store.read('theme'));
    _restoreSession();
    push.tokenRefresh.listen((t) {
      if (signedIn) registerDevice(token: t);
    });
    // nouvelle commande : notification reçue app ouverte, ou touchée pour ouvrir l'app
    push.received.listen((_) {
      if (signedIn) unawaited(refreshOrders(alert: true));
    });
    push.opened.listen((_) {
      if (signedIn) unawaited(refreshOrders());
    });
    // sans push (Firebase pas encore configuré) : l'app regarde elle-même s'il y a de nouvelles commandes
    if (pollEvery != null) {
      _poll = Timer.periodic(pollEvery, (_) {
        if (signedIn && (shop?.verified ?? false) && !loading) unawaited(refreshOrders(alert: true));
      });
    }
  }

  final SellerRepository repository;
  final PushService push;
  final LocalStore store;
  final bool demo;

  /// Caméra et galerie (photos des pièces, selfie vidéo, photos produit).
  final MediaPicker media;
  Timer? _poll;
  String? _deviceToken;

  String locale = 'pt';
  Seller? seller;
  Shop? shop;

  /// Boutique déjà demandée au serveur (sinon on ne sait pas encore s'il en a une).
  bool shopLoaded = false;
  List<SellerOrder> orders = [];
  List<Product> products = [];
  List<Category> categories = [];
  Earnings earnings = const Earnings();
  bool loading = false;
  Object? error;

  /// Nombre de nouvelles commandes arrivées depuis la dernière fois (bandeau « Nova encomenda! »).
  int newOrders = 0;

  S get s => S(locale);
  bool get signedIn => seller != null;
  int get toHandle => orders.where((o) => o.toHandle).length;

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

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

  void _restoreSession() {
    try {
      final raw = store.read('session');
      if (raw == null) return;
      final saved = Seller.fromJson(Map<String, dynamic>.from(jsonDecode(raw) as Map));
      if (saved == null) return;
      repository.resume(saved);
      seller = saved;
      unawaited(refresh());
    } catch (_) {
      unawaited(store.write('session', null));
    }
  }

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

  Future<void> signIn(String phone, String code) => _signedIn(repository.verifyCode(phone, code));

  Future<void> signInWithPassword(String login, String password) => _signedIn(repository.login(login, password));

  /// Inscription complète : compte, boutique, puis conditions acceptées (case cochée dans le formulaire).
  /// Si une étape après la création du compte échoue, le vendeur est connecté et la reprend dans l'app.
  Future<void> register({
    required String name,
    required String phone,
    String? email,
    required String password,
    required String shopName,
    required String neighborhood,
    String? whatsapp,
    String? description,
    required ContractInfo contract,
    required String contractLocale,
  }) async {
    seller = await repository.register(name: name, phone: phone, email: email, password: password);
    await store.write('session', jsonEncode(seller!.toJson()));
    unawaited(registerDevice());
    try {
      shop = await repository.createShop(name: shopName, neighborhood: neighborhood, whatsapp: whatsapp, description: description);
      shopLoaded = true;
      final agreement = await repository.acceptContract(version: contract.version, locale: contractLocale, signerName: name.trim());
      shop = shop!.copyWith(contract: agreement);
    } finally {
      if (!shopLoaded) await refresh();
      notifyListeners();
    }
  }

  Future<ContractInfo> publicContract() => repository.publicContract();

  Future<void> _signedIn(Future<Seller> signingIn) async {
    seller = await signingIn;
    await store.write('session', jsonEncode(seller!.toJson()));
    unawaited(registerDevice());
    await refresh();
  }

  Future<void> signOut() async {
    await repository.logout(deviceToken: _deviceToken);
    _deviceToken = null;
    await store.write('session', null);
    seller = null;
    shop = null;
    shopLoaded = false;
    orders = [];
    products = [];
    notifyListeners();
  }

  /// Boutique, puis (si elle est ouverte) commandes, produits et revenus.
  Future<void> refresh() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      shop = await repository.shop();
      shopLoaded = true;
      if (shop?.verified ?? false) {
        final results = await Future.wait([repository.orders(), repository.products(), repository.earnings()]);
        orders = results[0] as List<SellerOrder>;
        products = results[1] as List<Product>;
        earnings = results[2] as Earnings;
      }
    } catch (e) {
      error = e;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  /// Recharge les commandes ; avec [alert], compte celles qui viennent d'arriver.
  Future<void> refreshOrders({bool alert = false}) async {
    try {
      final before = {for (final o in orders) o.reference};
      final fresh = await repository.orders();
      final arrived = fresh.where((o) => o.toConfirm && !before.contains(o.reference)).length;
      orders = fresh;
      if (alert && before.isNotEmpty && arrived > 0) newOrders += arrived;
      notifyListeners();
    } catch (_) {
      // réseau : on réessaiera
    }
  }

  void dismissNewOrders() {
    newOrders = 0;
    notifyListeners();
  }

  Future<void> createShop({required String name, required String neighborhood, String? whatsapp, String? description}) async {
    shop = await repository.createShop(name: name, neighborhood: neighborhood, whatsapp: whatsapp, description: description);
    shopLoaded = true;
    notifyListeners();
  }

  Future<void> updateShop({required String name, required String neighborhood, String? whatsapp, String? description}) async {
    shop = await repository.updateShop(name: name, neighborhood: neighborhood, whatsapp: whatsapp, description: description);
    notifyListeners();
  }

  Future<void> sendIdentity({String? documentType, String? documentNumber, PickedFile? front, PickedFile? back, PickedFile? selfie}) async {
    final identity = await repository.sendIdentity(documentType: documentType, documentNumber: documentNumber, front: front, back: back, selfie: selfie);
    shop = shop?.copyWith(identity: identity);
    // un dossier complété après un refus repart en vérification (le serveur l'a fait)
    if (identity.complete && shop?.status == ShopStatus.rejected) shop = await repository.shop();
    notifyListeners();
  }

  Future<ContractInfo> contract() => repository.contract();

  Future<void> acceptContract({required String version, required String locale, required String signerName}) async {
    final agreement = await repository.acceptContract(version: version, locale: locale, signerName: signerName);
    shop = shop?.copyWith(contract: agreement);
    notifyListeners();
  }

  Future<String?> contractCopyLink() => repository.contractCopyLink();

  Future<void> confirmOrder(String reference) async {
    await repository.confirmOrder(reference);
    await refreshOrders();
  }

  Future<void> markReady(String reference) async {
    await repository.markReady(reference);
    await refreshOrders();
  }

  Future<List<Category>> loadCategories() async {
    if (categories.isEmpty) categories = await repository.categories();
    return categories;
  }

  Future<Product> saveProduct({int? id, required String name, required int categoryId, String? description, required List<Variant> variants}) async {
    final p = await repository.saveProduct(id: id, name: name, categoryId: categoryId, description: description, variants: variants);
    _replace(p);
    return p;
  }

  Future<Product> addImage(int productId, PickedFile image) async => _replace(await repository.addImage(productId, image));

  Future<Product> deleteImage(int productId, int imageId) async => _replace(await repository.deleteImage(productId, imageId));

  Product _replace(Product p) {
    final i = products.indexWhere((x) => x.id == p.id);
    products = i < 0 ? [p, ...products] : [for (final x in products) x.id == p.id ? p : x];
    notifyListeners();
    return p;
  }

  /// Démo : l'équipe Kumpra « valide » la boutique.
  Future<void> demoVerify() async {
    shop = shop?.copyWith(status: ShopStatus.verified);
    final repo = repository;
    if (repo is DemoRepository) repo.verifyShop();
    await refresh();
  }

  Future<void> refreshEarnings() async {
    try {
      earnings = await repository.earnings();
      notifyListeners();
    } catch (_) {}
  }
}

/// Accès à l'état depuis les widgets (sans paquet externe).
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  static AppState of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
