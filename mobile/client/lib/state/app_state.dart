import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/widgets.dart';

import '../data/local_store.dart';
import '../data/locator.dart';
import '../data/offline_repository.dart';
import '../data/repository.dart';
import '../l10n.dart';
import '../models.dart';
import '../push/push_service.dart';
import '../theme.dart';

/// État de l'app : langue, panier (multi-vendeurs), adresse, commandes, réseau.
class AppState extends ChangeNotifier {
  AppState(this.repository, {LocalStore? store, Locator? locator, this.push = const NoPush()})
      : store = store ?? MemoryStore(),
        locator = locator ?? DeviceLocator() {
    _restore();
    _listenPush();
    final repo = repository;
    if (repo is OfflineRepository) {
      repo.offline.addListener(() {
        if (offline == repo.offline.value) return;
        offline = repo.offline.value;
        notifyListeners();
      });
    }
  }

  /// Notifications push (Firebase) ; [NoPush] sans configuration.
  final PushService push;
  String? _deviceToken;

  /// Commande à ouvrir : le client a touché une notification. L'écran d'accueil l'ouvre puis la remet à null.
  String? openOrder;

  /// Fiche produit à ouvrir (notification de baisse de prix touchée).
  String? openProduct;

  /// Panier à montrer (après « Comprar de novo ») : l'écran d'accueil ouvre l'onglet puis remet à false.
  bool openCart = false;

  /// Texte de la dernière notification reçue app ouverte (affiché en bandeau), remis à null après affichage.
  String? pushNotice;

  void _listenPush() {
    push.tokenRefresh.listen((t) {
      if (signedIn) registerDevice(token: t);
    });
    push.received.listen((m) {
      pushNotice = m.body;
      loadOrders(); // le statut a changé : on recharge (loadOrders prévient l'écran)
    });
    push.opened.listen((m) {
      if (m.product != null) {
        openProduct = m.product;
        notifyListeners();
        return;
      }
      if (m.reference == null) return;
      openOrder = m.reference;
      notifyListeners();
      loadOrders();
    });
  }

  /// Envoie le jeton du téléphone au serveur (après connexion, au démarrage, quand il change).
  Future<void> registerDevice({String? token}) async {
    try {
      final t = token ?? await push.token();
      if (t == null || !signedIn) return;
      await repository.registerDevice(t);
      _deviceToken = t;
    } catch (_) {
      // hors ligne : on réessaiera au prochain démarrage
    }
  }

  final Repository repository;

  /// Panier, adresse, langue et session gardés sur le téléphone.
  final LocalStore store;

  /// GPS du téléphone, pour le point de livraison.
  final Locator locator;

  String locale = 'pt';

  /// Thème choisi avec le bouton palette (voir kThemes dans theme.dart).
  String get theme => K.palette.id;
  bool offline = false;
  final List<CartLine> cart = [];
  DeliveryAddress? address;
  PaymentMethod method = PaymentMethod.cashOnDelivery;
  final List<PlacedOrder> orders = [];
  ClientUser? user;

  /// Délais de livraison par quartier (serveur, sinon copie du téléphone, sinon valeurs de lancement).
  DeliveryZones zones = DeliveryZones.initial;

  /// Délai pour l'adresse enregistrée, ou du plus rapide au plus lent sans adresse.
  DeliveryEstimate get deliveryEstimate => address == null ? zones.overall : zones.forNeighborhood(address!.neighborhood);

  Future<void> loadZones() async {
    try {
      final loaded = await repository.deliveryZones();
      if (loaded.zones.isEmpty && loaded.fallback.max == zones.fallback.max) return;
      zones = loaded;
      notifyListeners();
    } catch (_) {} // sans réseau ni copie : on garde les valeurs connues
  }

  /// Produits gardés « pour plus tard », les derniers ajoutés d'abord (copie sur le téléphone, synchronisée avec le compte).
  final List<Product> favorites = [];

  /// Produits consultés récemment (sur le téléphone seulement), les derniers d'abord.
  final List<Product> recent = [];

  /// Dernière recherche faite depuis l'accueil (rayon « Última pesquisa »), gardée sur le téléphone.
  String? lastSearch;
  static const maxRecent = 20;

  /// Clé d'idempotence de la commande en cours : gardée jusqu'au succès pour qu'un nouvel essai ne crée pas de doublon.
  String? _pendingKey;

  S get s => S(locale);

  /// Suggestions personnalisées (réglage dans Conta). Coupées : rien n'est envoyé, l'historique est effacé
  /// sur le serveur et « Para si » montre les produits populaires.
  bool personalized = true;

  /// Identifiant anonyme du téléphone pour les suggestions, même sans compte ; renouvelé quand on coupe.
  String visitorId = '';

  /// Gestes pas encore envoyés (produit vu, recherche, panier) : gardés sur le téléphone sans réseau.
  final List<Map<String, dynamic>> _events = [];
  static const _maxEvents = 100;
  bool _flushing = false;

  /// Note un geste pour les suggestions ; envoyé par lots (au retour à l'accueil, ou tous les 10 gestes).
  void track(String type, {int? productId, String? query}) {
    if (!personalized) return;
    _events.add({'type': type, 'product_id': ?productId, 'query': ?query, 'at': DateTime.now().toUtc().toIso8601String()});
    if (_events.length > _maxEvents) _events.removeRange(0, _events.length - _maxEvents);
    store.write('events_queue', jsonEncode(_events));
    if (_events.length >= 10) unawaited(flushEvents());
  }

  /// Envoie les gestes en attente ; sans réseau, ils restent sur le téléphone pour la prochaine fois.
  Future<void> flushEvents() async {
    if (_events.isEmpty || _flushing || !personalized) return;
    _flushing = true;
    final batch = _events.take(50).toList();
    try {
      await repository.sendEvents(visitorId, batch);
      _events.removeRange(0, batch.length.clamp(0, _events.length));
      store.write('events_queue', jsonEncode(_events));
    } catch (_) {
      // hors ligne : nouvel essai au prochain envoi
    } finally {
      _flushing = false;
    }
  }

  /// Coupe ou remet les suggestions personnalisées. Coupées : historique effacé sur le serveur, nouvel identifiant.
  Future<void> setPersonalized(bool on) async {
    if (on == personalized) return;
    personalized = on;
    store.write('personalized', on ? '1' : '0');
    if (on) {
      notifyListeners();
      return;
    }
    final old = visitorId;
    _events.clear();
    store.write('events_queue', null);
    visitorId = _newKey();
    store.write('visitor_id', visitorId);
    notifyListeners();
    try {
      await repository.forgetHistory(old);
    } catch (_) {}
  }

  /// Relit ce qui a été gardé sur le téléphone ; une donnée illisible est simplement ignorée.
  void _restore() {
    locale = store.read('locale') ?? locale;
    personalized = store.read('personalized') != '0';
    visitorId = store.read('visitor_id') ?? '';
    if (visitorId.length < 16) {
      visitorId = _newKey();
      store.write('visitor_id', visitorId);
    }
    try {
      final q = store.read('events_queue');
      if (q != null) _events.addAll([for (final e in jsonDecode(q) as List) Map<String, dynamic>.from(e as Map)]);
    } catch (_) {
      _events.clear();
    }
    K.use(store.read('theme'));
    try {
      final a = store.read('address');
      if (a != null) address = addressFromJson(Map<String, dynamic>.from(jsonDecode(a) as Map));
    } catch (_) {}
    try {
      final c = store.read('cart');
      if (c != null) {
        final shops = <int, Shop>{};
        for (final raw in jsonDecode(c) as List) {
          final j = Map<String, dynamic>.from(raw as Map);
          final product = productFromJson(Map<String, dynamic>.from(j['product'] as Map), shops);
          final variantId = (j['variant_id'] as num).toInt();
          final variant = product.variants.where((v) => v.id == variantId).firstOrNull;
          if (variant != null) cart.add(CartLine(product: product, variant: variant, quantity: (j['quantity'] as num).toInt()));
        }
      }
    } catch (_) {
      cart.clear();
    }
    try {
      final f = store.read('favorites');
      if (f != null) {
        final shops = <int, Shop>{};
        favorites.addAll([for (final raw in jsonDecode(f) as List) productFromJson(Map<String, dynamic>.from(raw as Map), shops)]);
      }
    } catch (_) {
      favorites.clear();
    }
    lastSearch = store.read('last_search');
    try {
      final r = store.read('recent');
      if (r != null) {
        final shops = <int, Shop>{};
        recent.addAll([for (final raw in jsonDecode(r) as List) productFromJson(Map<String, dynamic>.from(raw as Map), shops)]);
      }
    } catch (_) {
      recent.clear();
    }
    try {
      final u = store.read('session');
      if (u != null) {
        final j = Map<String, dynamic>.from(jsonDecode(u) as Map);
        repository.resumeSession(j['token'] as String);
        user = ClientUser(phone: j['phone'] as String, name: j['name'] as String?, email: j['email'] as String?, notifyFavorites: j['notify_favorites'] as bool? ?? true, hasPassword: j['has_password'] as bool? ?? true);
      }
    } catch (_) {}
  }

  /// Session gardée mais refusée par le serveur (jeton révoqué ou expiré).
  void _sessionExpired() {
    user = null;
    notifyListeners();
  }

  @override
  void notifyListeners() {
    _persist();
    super.notifyListeners();
  }

  void _persist() {
    store.write('locale', locale);
    store.write('theme', theme);
    store.write('address', address == null ? null : jsonEncode(addressToJson(address!)));
    store.write('cart', jsonEncode([
      for (final l in cart) {'product': productToJson(l.product), 'variant_id': l.variant.id, 'quantity': l.quantity},
    ]));
    store.write('favorites', jsonEncode([for (final p in favorites) productToJson(p)]));
    store.write('recent', jsonEncode([for (final p in recent) productToJson(p)]));
    store.write('last_search', lastSearch);
    final token = repository.sessionToken;
    store.write('session', user == null || token == null ? null : jsonEncode({'token': token, 'phone': user!.phone, 'name': user!.name, 'email': user!.email, 'notify_favorites': user!.notifyFavorites, 'has_password': user!.hasPassword}));
  }
  bool get signedIn => user != null;

  Future<void> signIn(String phone, String code, {String? name}) => _signedIn(repository.verifyCode(phone, code, name: name));

  /// Connexion par téléphone ou e-mail + mot de passe.
  Future<void> signInWithPassword(String login, String password) => _signedIn(repository.login(login, password));

  Future<void> register({required String name, required String phone, String? email, required String password}) =>
      _signedIn(repository.register(name: name, phone: phone, email: email, password: password));

  Future<void> _signedIn(Future<ClientUser> signingIn) async {
    user = await signingIn;
    notifyListeners();
    unawaited(registerDevice());
    unawaited(syncFavorites());
    await loadOrders();
  }

  Future<void> setPassword({String? current, required String password}) async {
    await repository.setPassword(current: current, password: password);
    user = user?.copyWith(hasPassword: true);
    notifyListeners();
  }

  Future<void> signOut() async {
    await repository.logout(deviceToken: _deviceToken);
    _deviceToken = null;
    user = null;
    orders.clear();
    notifyListeners();
  }

  /// Fiche ouverte : le produit passe en tête des « Vistos recentemente ».
  void addRecent(Product p) {
    recent.removeWhere((r) => r.id == p.id);
    recent.insert(0, p);
    if (recent.length > maxRecent) recent.removeRange(maxRecent, recent.length);
    track('view', productId: p.id);
    notifyListeners();
  }

  void rememberSearch(String query) {
    final q = query.trim();
    if (q.isNotEmpty) track('search', query: q);
    if (q.isEmpty || q == lastSearch) return;
    lastSearch = q;
    notifyListeners();
  }

  /// Nombre d'articles de ce produit déjà dans le panier (toutes variantes).
  int cartQuantityOf(Product p) => cart.where((l) => l.product.id == p.id).fold(0, (sum, l) => sum + l.quantity);

  void clearRecent() {
    recent.clear();
    notifyListeners();
  }

  /// Coupe ou remet les alertes de prix : affiché tout de suite, annulé si le serveur refuse.
  Future<void> setFavoriteAlerts(bool on) async {
    final before = user;
    if (before == null) return;
    user = before.copyWith(notifyFavorites: on);
    notifyListeners();
    try {
      user = await repository.setFavoriteAlerts(on);
    } catch (_) {
      user = before;
      rethrow;
    } finally {
      notifyListeners();
    }
  }

  Future<void> updateProfile({String? name, String? email}) async {
    user = await repository.updateProfile(name: name, email: email);
    notifyListeners();
  }

  /// Ferme le compte sur le serveur puis oublie tout ce qui est personnel sur le téléphone.
  Future<void> closeAccount() async {
    await repository.deleteAccount();
    _deviceToken = null;
    user = null;
    orders.clear();
    favorites.clear();
    recent.clear();
    address = null;
    _events.clear();
    store.write('events_queue', null);
    visitorId = _newKey();
    store.write('visitor_id', visitorId);
    notifyListeners();
  }

  Future<void> loadOrders() async {
    try {
      final list = await repository.orders();
      orders
        ..clear()
        ..addAll(list);
      notifyListeners();
    } on ApiFailure catch (e) {
      if (e.status == 401) _sessionExpired();
    } catch (_) {
      // hors ligne : on garde la liste connue
    }
  }

  bool isFavorite(Product p) => favorites.any((f) => f.id == p.id);

  /// Ajoute ou retire un favori tout de suite sur le téléphone ; le compte suit quand le réseau le permet.
  /// Renvoie true si le produit est maintenant en favori.
  bool toggleFavorite(Product p) {
    final on = !isFavorite(p);
    favorites.removeWhere((f) => f.id == p.id);
    if (on) favorites.insert(0, p);
    notifyListeners();
    if (signedIn) unawaited(repository.setFavorite(p.id, on).catchError((_) {}));
    return on;
  }

  /// Remet favoris et stock à jour : avec un compte, envoie les favoris du téléphone puis relit ceux du compte ;
  /// sinon, relit chaque produit (un produit retiré de la vente disparaît).
  Future<void> syncFavorites() async {
    try {
      if (signedIn) {
        final remote = await repository.favorites();
        final missing = favorites.where((f) => !remote.any((r) => r.id == f.id)).toList();
        for (final p in missing) {
          try {
            await repository.setFavorite(p.id, true);
          } on ApiFailure catch (e) {
            if (e.status != 404) rethrow; // 404 : plus en vente, on l'oublie
            favorites.removeWhere((f) => f.id == p.id);
          }
        }
        final fresh = missing.isEmpty ? remote : await repository.favorites();
        favorites
          ..clear()
          ..addAll(fresh);
      } else {
        for (final p in List.of(favorites.take(30))) {
          try {
            updateProduct(await repository.product(p.slug), notify: false);
          } on ApiFailure catch (e) {
            if (e.status == 404) favorites.removeWhere((f) => f.id == p.id);
            if (e.message == 'network') break;
          }
        }
      }
      notifyListeners();
    } on ApiFailure catch (e) {
      if (e.status == 401) _sessionExpired();
    } catch (_) {
      // hors ligne : on garde la copie du téléphone
    }
  }

  /// Produit relu au serveur : met à jour sa copie dans les favoris et le stock des lignes du panier.
  void updateProduct(Product fresh, {bool notify = true}) {
    var changed = false;
    final i = favorites.indexWhere((f) => f.id == fresh.id);
    if (i >= 0) {
      favorites[i] = fresh;
      changed = true;
    }
    final r = recent.indexWhere((p) => p.id == fresh.id);
    if (r >= 0) recent[r] = fresh;
    for (var j = 0; j < cart.length; j++) {
      final line = cart[j];
      if (line.product.id != fresh.id) continue;
      final v = fresh.variants.where((v) => v.id == line.variant.id).firstOrNull;
      if (v == null) continue;
      // même objet boutique que les autres lignes : le panier regroupe par boutique
      final product = Product(id: fresh.id, slug: fresh.slug, name: fresh.name, description: fresh.description, categoryId: fresh.categoryId,
          shop: line.product.shop, variants: fresh.variants, photos: fresh.photos, images: fresh.images, rating: fresh.rating, ratingCount: fresh.ratingCount);
      cart[j] = CartLine(product: product, variant: v, quantity: line.quantity);
      changed = true;
    }
    if (changed && notify) notifyListeners();
  }

  void setTheme(String id) {
    K.use(id);
    notifyListeners();
  }

  void setLocale(String value) {
    locale = value;
    notifyListeners();
  }

  /// Démonstration : coupe le réseau « pour de faux » ; l'app relit alors ce qui est gardé sur le téléphone.
  void toggleOffline() {
    offline = !offline;
    final repo = repository;
    if (repo is OfflineRepository) repo.simulateOffline = offline;
    notifyListeners();
  }

  int get cartCount => cart.fold(0, (sum, l) => sum + l.quantity);
  int get subtotal => cart.fold(0, (sum, l) => sum + l.total);
  int get shopCount => cart.map((l) => l.product.shop.id).toSet().length;
  int get deliveryFee => deliveryFeeFor(shopCount);
  int get total => subtotal + deliveryFee;

  /// Lignes regroupées par boutique, dans l'ordre d'ajout.
  Map<Shop, List<CartLine>> get cartByShop {
    final map = <Shop, List<CartLine>>{};
    for (final line in cart) {
      map.putIfAbsent(line.product.shop, () => []).add(line);
    }
    return map;
  }

  /// Renvoie false si le stock ne permet pas d'en ajouter un de plus.
  bool add(Product product, Variant variant) {
    _pendingKey = null;
    final existing = cart.where((l) => l.variant.id == variant.id).firstOrNull;
    if ((existing?.quantity ?? 0) + 1 > variant.stock) return false;
    if (existing != null) {
      existing.quantity++;
    } else {
      cart.add(CartLine(product: product, variant: variant, quantity: 1));
    }
    track('cart', productId: product.id);
    notifyListeners();
    return true;
  }

  /// Ouvre l'onglet Carrinho (écran d'accueil).
  void showCart() {
    openCart = true;
    notifyListeners();
  }

  /// « Comprar de novo » : remet au panier les articles d'une commande, relus au serveur (prix et stock du jour).
  /// [added] : articles ajoutés ; [missing] : lignes retirées, épuisées ou introuvables.
  Future<({int added, int missing})> reorder(PlacedOrder order) async {
    var added = 0;
    var missing = 0;
    for (final item in order.items) {
      Product? product;
      if (item.productSlug != null) {
        try {
          product = await repository.product(item.productSlug!);
        } catch (_) {}
      }
      final variant = product?.variants.where((v) => v.id == item.variantId).firstOrNull;
      if (product == null || variant == null || variant.stock <= 0) {
        missing++;
        continue;
      }
      // même objet boutique que les lignes déjà au panier : le panier regroupe par boutique
      final shop = cart.where((l) => l.product.shop.id == product!.shop.id).firstOrNull?.product.shop;
      if (shop != null) product = product.withShop(shop);
      final existing = cart.where((l) => l.variant.id == variant.id).firstOrNull;
      final before = existing?.quantity ?? 0;
      final quantity = (before + item.quantity).clamp(0, variant.stock);
      if (quantity <= before) continue;
      if (existing != null) {
        cart[cart.indexOf(existing)] = CartLine(product: product, variant: variant, quantity: quantity);
      } else {
        cart.add(CartLine(product: product, variant: variant, quantity: quantity));
      }
      added += quantity - before;
    }
    if (added > 0) {
      _pendingKey = null;
      notifyListeners();
    }
    return (added: added, missing: missing);
  }

  void setQuantity(CartLine line, int quantity) {
    _pendingKey = null;
    if (quantity <= 0) {
      cart.remove(line);
    } else if (quantity <= line.variant.stock) {
      line.quantity = quantity;
    }
    notifyListeners();
  }

  /// Retire la ligne du panier ; renvoie sa place pour pouvoir l'annuler.
  int removeLine(CartLine line) {
    _pendingKey = null;
    final index = cart.indexOf(line);
    if (index >= 0) {
      cart.removeAt(index);
      notifyListeners();
    }
    return index;
  }

  /// Annule un retrait : la ligne revient à sa place (ou se fond dans une ligne ajoutée entre-temps).
  void restoreLine(CartLine line, int index) {
    _pendingKey = null;
    final existing = cart.where((l) => l.variant.id == line.variant.id).firstOrNull;
    if (existing != null) {
      existing.quantity = (existing.quantity + line.quantity).clamp(1, line.variant.stock);
    } else {
      cart.insert(index.clamp(0, cart.length), line);
    }
    notifyListeners();
  }

  void setAddress(DeliveryAddress value) {
    _pendingKey = null;
    address = value;
    notifyListeners();
  }

  void setMethod(PaymentMethod value) {
    _pendingKey = null;
    method = value;
    notifyListeners();
  }

  /// Relit une commande et la remplace dans « Mes commandes ».
  Future<PlacedOrder> refreshOrder(String reference) async {
    final order = await repository.refreshOrder(reference);
    final i = orders.indexWhere((o) => o.reference == reference);
    if (i >= 0) orders[i] = order;
    notifyListeners();
    return order;
  }

  Future<void> submitReview(String reference, int orderItemId, int rating, String? comment) async {
    final order = await repository.submitReview(reference, orderItemId, rating, comment);
    final i = orders.indexWhere((o) => o.reference == reference);
    if (i >= 0) orders[i] = order;
    notifyListeners();
  }

  Future<PlacedOrder> placeOrder() async {
    _pendingKey ??= _newKey();
    final PlacedOrder order;
    try {
      order = await repository.placeOrder(List.of(cart), address!, method, deliveryFee, idempotencyKey: _pendingKey!);
    } on ApiFailure catch (e) {
      if (e.status == 401) _sessionExpired(); // au prochain essai, l'app redemande le code
      rethrow;
    }
    _pendingKey = null;
    orders.removeWhere((o) => o.reference == order.reference);
    orders.insert(0, order);
    cart.clear();
    notifyListeners();
    return order;
  }
}

String _newKey() {
  final rnd = Random.secure();
  return List.generate(32, (_) => rnd.nextInt(16).toRadixString(16)).join();
}

/// Accès à l'état depuis les widgets (sans paquet externe).
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  static AppState of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
