import 'dart:convert';
import 'dart:math';

import '../models.dart';
import 'local_store.dart';
import 'repository.dart';

/// Données d'exemple pour la démonstration (aucun appel réseau).
class DemoRepository implements Repository {
  /// [store] garde les commandes passées en démo, pour les retrouver après un redémarrage de l'app.
  DemoRepository({LocalStore? store}) : _store = store {
    final raw = store?.read(_ordersKey);
    if (raw == null) return;
    try {
      for (final e in (jsonDecode(raw) as Map).entries) {
        _placed[e.key as String] = storedOrderFromJson(Map<String, dynamic>.from(e.value as Map));
      }
    } catch (_) {
      _placed.clear(); // données abîmées : on repart de zéro
    }
  }

  static const _ordersKey = 'demo_orders';
  final LocalStore? _store;

  PlacedOrder _put(String key, PlacedOrder order) {
    _placed[key] = order;
    _store?.write(_ordersKey, jsonEncode({for (final e in _placed.entries) e.key: storedOrderToJson(e.value)}));
    return order;
  }

  static const _shops = [
    Shop(id: 1, slug: 'loja-djassi', name: 'Loja Djassi', neighborhood: 'Bandim', rating: 4.6, reviews: 38, sales: 120, whatsapp: '+245955000101', description: 'Telemóveis e acessórios com garantia, perto do mercado de Bandim.'),
    Shop(id: 2, slug: 'mindjer-moda', name: 'Mindjer Moda', neighborhood: 'Pluba', rating: 4.8, reviews: 52, sales: 210, whatsapp: '+245955000102', description: 'Roupa em pano di pinti e wax, feita em Bissau.'),
    Shop(id: 3, slug: 'bonita-beleza', name: 'Bonita Beleza', neighborhood: 'Cuntum', rating: 4.5, reviews: 19, sales: 64, whatsapp: '+245955000103', description: 'Cosméticos e cuidados de cabelo.'),
    Shop(id: 4, slug: 'casa-fidjus', name: 'Casa Fidjus', neighborhood: 'Bissau Velho', rating: 4.3, reviews: 11, sales: 40, whatsapp: '+245955000104', description: 'Eletrodomésticos e cozinha.'),
  ];

  static const _categories = [
    Category(id: 1, slug: 'telemoveis', icon: 'phone', names: {'pt': 'Telemóveis', 'kea': 'Telefoni', 'fr': 'Téléphones'}, children: [
      Category(id: 11, slug: 'telemoveis-smartphones', icon: 'phone', parentId: 1, names: {'pt': 'Smartphones', 'kea': 'Smartphone', 'fr': 'Smartphones'}),
      Category(id: 12, slug: 'telemoveis-acessorios', icon: 'phone', parentId: 1, names: {'pt': 'Acessórios', 'kea': 'Akisoriu', 'fr': 'Accessoires'}),
    ]),
    Category(id: 2, slug: 'moda', icon: 'moda', names: {'pt': 'Moda', 'kea': 'Ropa', 'fr': 'Mode'}, children: [
      Category(id: 21, slug: 'moda-mulher', icon: 'moda', parentId: 2, names: {'pt': 'Mulher', 'kea': 'Mindjer', 'fr': 'Femme'}),
      Category(id: 22, slug: 'moda-homem', icon: 'moda', parentId: 2, names: {'pt': 'Homem', 'kea': 'Omi', 'fr': 'Homme'}),
      Category(id: 23, slug: 'moda-calcado', icon: 'moda', parentId: 2, names: {'pt': 'Calçado', 'kea': 'Sapatu', 'fr': 'Chaussures'}),
    ]),
    Category(id: 3, slug: 'cosmeticos', icon: 'beleza', names: {'pt': 'Beleza', 'kea': 'Beleza', 'fr': 'Beauté'}, children: [
      Category(id: 31, slug: 'cosmeticos-pele', icon: 'beleza', parentId: 3, names: {'pt': 'Cuidados de pele', 'kea': 'Kuidadu di kuru', 'fr': 'Soins de la peau'}),
      Category(id: 32, slug: 'cosmeticos-cabelo', icon: 'beleza', parentId: 3, names: {'pt': 'Cabelo', 'kea': 'Kabelu', 'fr': 'Cheveux'}),
    ]),
    Category(id: 4, slug: 'eletrodomesticos', icon: 'casa', names: {'pt': 'Casa', 'kea': 'Kasa', 'fr': 'Maison'}, children: [
      Category(id: 41, slug: 'eletrodomesticos-casa', icon: 'casa', parentId: 4, names: {'pt': 'Ventoinhas', 'kea': 'Ventoinha', 'fr': 'Ventilateurs'}),
      Category(id: 42, slug: 'eletrodomesticos-cozinha', icon: 'casa', parentId: 4, names: {'pt': 'Cozinha', 'kea': 'Kusinha', 'fr': 'Cuisine'}),
    ]),
  ];

  /// Sous-catégorie de chaque produit d'exemple (le produit garde sa catégorie principale).
  static const _subcategory = {1: 11, 2: 11, 3: 12, 4: 21, 5: 22, 6: 23, 7: 31, 8: 32, 9: 41, 10: 42};

  static const _banners = [
    PromoBanner(id: 1, title: 'Telemóveis em promoção', subtitle: 'Smartphones com garantia, entrega em Bissau', cta: 'Ver ofertas', color: '#0F6B4F', linkType: 'category', linkValue: 'telemoveis'),
    PromoBanner(id: 2, title: 'Moda feita em Bissau', subtitle: 'Pano di pinti e wax', cta: 'Descobrir', color: '#B5179E', linkType: 'category', linkValue: 'moda'),
    PromoBanner(id: 3, title: 'Tecno Spark 20 a 72 000 F', subtitle: 'Antes 80 000 F, stock limitado', cta: 'Comprar', color: '#E85D04', linkType: 'product', linkValue: 'tecno-spark-20'),
  ];

  static final _products = <Product>[
    Product(id: 1, slug: 'samsung-galaxy-a15', name: 'Samsung Galaxy A15 · 128 GB', categoryId: 1, shop: _shops[0], photos: 4,
        description: 'Ecrã 6,5", bateria 5000 mAh, dual SIM. Garantia de 6 meses na loja.',
        variants: const [Variant(id: 11, label: 'Preto', price: 95000, stock: 4), Variant(id: 12, label: 'Azul', price: 95000, stock: 2), Variant(id: 13, label: 'Verde', price: 97000, stock: 0)]),
    Product(id: 2, slug: 'tecno-spark-20', name: 'Tecno Spark 20', categoryId: 1, shop: _shops[0], photos: 3, rating: 5, ratingCount: 1,
        description: '128 GB, câmara 50 MP, carregador incluído.',
        variants: const [Variant(id: 21, label: 'Preto', price: 72000, compareAtPrice: 80000, stock: 6)]),
    Product(id: 3, slug: 'capa-silicone', name: 'Capa silicone + película', categoryId: 1, shop: _shops[0], photos: 1,
        description: 'Para Samsung A15 e Tecno Spark 20.',
        variants: const [Variant(id: 31, label: 'A15', price: 2500, stock: 20), Variant(id: 32, label: 'Spark 20', price: 2500, stock: 15)]),
    Product(id: 4, slug: 'vestido-pano-di-pinti', name: 'Vestido pano di pinti', categoryId: 2, shop: _shops[1], photos: 3,
        description: 'Tecido tradicional tecido à mão em Bissau. Feito por encomenda em 3 dias.',
        variants: const [Variant(id: 41, label: 'S', price: 12500, stock: 3), Variant(id: 42, label: 'M', price: 12500, stock: 5), Variant(id: 43, label: 'L', price: 13500, stock: 2)]),
    Product(id: 5, slug: 'camisa-wax', name: 'Camisa wax homem', categoryId: 2, shop: _shops[1], photos: 2,
        description: 'Algodão, manga curta.',
        variants: const [Variant(id: 51, label: 'M', price: 8000, stock: 4), Variant(id: 52, label: 'L', price: 8000, stock: 4), Variant(id: 53, label: 'XL', price: 8500, stock: 1)]),
    Product(id: 6, slug: 'sandalias-couro', name: 'Sandálias de couro', categoryId: 2, shop: _shops[1], photos: 2,
        description: 'Couro local, sola reforçada.',
        variants: const [Variant(id: 61, label: '40', price: 7500, stock: 3), Variant(id: 62, label: '42', price: 7500, stock: 0)]),
    Product(id: 7, slug: 'creme-karite', name: 'Creme corporal karité', categoryId: 3, shop: _shops[2], photos: 1, rating: 4.5, ratingCount: 2,
        description: 'Manteiga de karité pura, 250 ml.',
        variants: const [Variant(id: 71, label: '250 ml', price: 3500, stock: 25)]),
    Product(id: 8, slug: 'oleo-coco', name: 'Óleo de coco para cabelo', categoryId: 3, shop: _shops[2], photos: 1,
        description: 'Prensado a frio, 200 ml.',
        variants: const [Variant(id: 81, label: '200 ml', price: 2000, stock: 30)]),
    Product(id: 9, slug: 'ventoinha-pe-40', name: 'Ventoinha de pé 40 cm', categoryId: 4, shop: _shops[3], photos: 2,
        description: '3 velocidades, silenciosa. Funciona com gerador.',
        variants: const [Variant(id: 91, label: 'Branca', price: 18000, stock: 7)]),
    Product(id: 10, slug: 'panela-pressao', name: 'Panela de pressão 7 L', categoryId: 4, shop: _shops[3], photos: 1,
        description: 'Alumínio, para gás e carvão.',
        variants: const [Variant(id: 101, label: '7 L', price: 14500, stock: 5)]),
  ];

  @override
  Future<List<Category>> categories() async => _categories;

  @override
  Future<List<PromoBanner>> banners() async => _banners;

  @override
  Future<DeliveryZones> deliveryZones() async => DeliveryZones.initial;

  @override
  Future<List<Product>> products({int? categoryId, String? query, String? shop, ProductFilter filter = const ProductFilter(), int page = 1}) async {
    final q = foldText(query?.trim() ?? '');
    final all = filter.apply(
      _products
          .where((p) => categoryId == null || p.categoryId == categoryId || _subcategory[p.id] == categoryId)
          .where((p) => shop == null || p.shop.slug == shop)
          .where((p) => q.isEmpty || foldText('${p.name} ${p.shop.name} ${p.description}').contains(q))
          .toList(),
      sold: _sold,
    );
    return all.skip((page - 1) * pageSize).take(pageSize).toList();
  }

  /// Taille des pages de la démo (les tests la réduisent pour voir « Ver mais »).
  int pageSize = Repository.pageSize;

  @override
  Future<Shop> shop(String slug) async => _shops.firstWhere((s) => s.slug == slug, orElse: () => throw ApiFailure('not_found', status: 404));

  /// Ventes fictives pour « Mais vendidos ».
  static const _sold = {1: 42, 2: 35, 5: 28, 9: 25, 7: 22, 4: 18, 3: 15, 8: 12, 6: 9, 10: 7};

  @override
  Future<List<Product>> bestSellers() async => [..._products]..sort((a, b) => (_sold[b.id] ?? 0).compareTo(_sold[a.id] ?? 0));

  /// Gestes reçus (démonstration et tests), les plus anciens d'abord.
  final List<Map<String, dynamic>> events = [];

  /// Démo : les produits des rayons regardés d'abord, puis les plus vendus.
  @override
  Future<List<Product>> recommendations({String? visitorId, bool personalized = true}) async {
    final best = await bestSellers();
    if (!personalized) return best;
    final seen = {for (final e in events) if (e['product_id'] != null) e['product_id'] as int};
    final aisles = {for (final p in _products) if (seen.contains(p.id)) p.categoryId};
    return [...best.where((p) => aisles.contains(p.categoryId) && !seen.contains(p.id)), ...best.where((p) => !aisles.contains(p.categoryId) || seen.contains(p.id))];
  }

  /// Démo : même catégorie, en stock, du prix le plus proche au plus éloigné.
  @override
  Future<List<Product>> similar(Product product) async {
    final price = product.priceFrom;
    final list = await products(categoryId: product.categoryId);
    return ([for (final p in list) if (p.id != product.id && p.inStock) p]..sort((a, b) => (a.priceFrom - price).abs().compareTo((b.priceFrom - price).abs()))).take(10).toList();
  }

  @override
  Future<void> sendEvents(String? visitorId, List<Map<String, dynamic>> events) async => this.events.addAll(events);

  @override
  Future<void> forgetHistory(String? visitorId) async => events.clear();

  /// Favoris du compte de démonstration (en mémoire).
  final List<int> _favorites = [];

  @override
  Future<Product> product(String slug) async =>
      _products.firstWhere((p) => p.slug == slug, orElse: () => throw ApiFailure('not_found', status: 404));

  @override
  Future<List<Product>> favorites() async => [for (final id in _favorites.reversed) ..._products.where((p) => p.id == id)];

  @override
  Future<void> setFavorite(int productId, bool favorite) async {
    _favorites.remove(productId);
    if (favorite) _favorites.add(productId);
  }

  static const demoCode = '123456';
  static const demoPassword = 'kumpra123';

  final Map<String, PlacedOrder> _placed = {};

  @override
  bool get isDemo => true;

  @override
  bool get orangeMoney => true;

  @override
  Future<String> requestCode(String phone) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (normalizePhone(phone) == null) throw ApiFailure('invalid_phone');
    return 'whatsapp';
  }

  @override
  Future<ClientUser> verifyCode(String phone, String code, {String? name}) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (code != demoCode) throw ApiFailure('invalid_code');
    _session = 'demo';
    return _user = ClientUser(phone: normalizePhone(phone) ?? phone, name: name, hasPassword: false);
  }

  ClientUser? _user;

  /// Mot de passe de démonstration : kumpra123 (ou celui choisi pendant la session).
  String _password = demoPassword;

  @override
  Future<ClientUser> login(String login, String password) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (password != _password) throw ApiFailure('login_failed');
    _session = 'demo';
    final phone = login.contains('@') ? '+245955123456' : (normalizePhone(login) ?? login);
    return _user = ClientUser(phone: phone, name: _user?.name, email: login.contains('@') ? login.trim().toLowerCase() : _user?.email);
  }

  @override
  Future<ClientUser> register({required String name, required String phone, String? email, required String password}) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    _password = password;
    _session = 'demo';
    return _user = ClientUser(phone: phone, name: name.trim(), email: email == null || email.trim().isEmpty ? null : email.trim());
  }

  @override
  Future<void> setPassword({String? current, required String password}) async {
    if (_session == null) throw ApiFailure('unauthenticated', status: 401);
    if ((_user?.hasPassword ?? true) && current != _password) throw ApiFailure('password_wrong');
    _password = password;
    _user = _user?.copyWith(hasPassword: true);
  }

  @override
  Future<ClientUser> updateProfile({String? name, String? email}) async {
    if (_session == null) throw ApiFailure('unauthenticated', status: 401);
    return _user = ClientUser(phone: _user?.phone ?? '+245955123456', name: name, email: email, notifyFavorites: _user?.notifyFavorites ?? true);
  }

  @override
  Future<ClientUser> setFavoriteAlerts(bool on) async {
    if (_session == null) throw ApiFailure('unauthenticated', status: 401);
    return _user = (_user ?? const ClientUser(phone: '+245955123456')).copyWith(notifyFavorites: on);
  }

  @override
  Future<void> deleteAccount() async {
    if (_placed.values.any((o) => !['delivered', 'cancelled', 'returned'].contains(o.status))) {
      throw ApiFailure('Tem encomendas em curso. Feche a conta depois da entrega ou do cancelamento.', status: 422);
    }
    _session = null;
    _user = null;
    _favorites.clear();
  }

  String? _session;

  @override
  String? get sessionToken => _session;

  @override
  void resumeSession(String token) => _session = token;

  @override
  Future<void> logout({String? deviceToken}) async {
    _session = null;
    if (deviceToken != null) devices.remove(deviceToken);
  }

  /// Démo : rien à enregistrer (pas de serveur).
  final List<String> devices = [];

  @override
  Future<void> registerDevice(String token) async => devices.add(token);

  /// Démo : chaque actualisation fait avancer la commande d'une étape, pour voir le suivi et les avis.
  @override
  Future<PlacedOrder> refreshOrder(String reference) async {
    final key = _placed.keys.firstWhere((k) => _placed[k]!.reference == reference);
    final order = _placed[key]!;
    if (order.awaitingPayment || order.status == 'cancelled' || order.status == 'delivered') return order;
    const next = {'pending': 'confirmed', 'confirmed': 'out_for_delivery', 'out_for_delivery': 'delivered'};
    final status = next[order.status] ?? order.status;
    // comme l'API : colis récupéré → le livreur arrive d'ici (trajet − 10) à (trajet + 15) minutes
    final ride = DeliveryZones.initial.forNeighborhood(order.address.neighborhood).ride;
    final now = DateTime.now();
    return _put(key, order.copyWith(
      status: status,
      courier: status == 'out_for_delivery' ? (name: 'Braima Djaló', phone: '+245955000201') : null,
      clearCourier: status != 'out_for_delivery',
      eta: status == 'out_for_delivery' ? (from: now.add(Duration(minutes: max(5, ride - 10))), to: now.add(Duration(minutes: ride + 15))) : null,
      clearEta: status == 'delivered',
      deliveryCode: status == 'out_for_delivery' ? demoDeliveryCode : null,
      clearCode: status != 'out_for_delivery',
    ));
  }

  /// Code de remise des commandes de démonstration (le même que l'app livreur de démo).
  static const demoDeliveryCode = '1234';

  final Map<String, List<Review>> _reviews = {
    'creme-karite': [
      Review(rating: 5, author: 'Fatumata C.', comment: 'Creme muito bom, cheira bem. Chegou no dia seguinte.', date: DateTime(2026, 11, 28)),
      Review(rating: 4, author: 'Mamadu S.', comment: 'Bom produto, embalagem simples.', date: DateTime(2026, 11, 20)),
    ],
    'tecno-spark-20': [Review(rating: 5, author: 'Iaia B.', comment: 'Telefone novo, com garantia. O vendedor ligou antes de enviar.', date: DateTime(2026, 11, 30))],
  };

  @override
  Future<List<Review>> reviews(String productSlug) async => _reviews[productSlug] ?? const [];

  @override
  Future<PlacedOrder> submitReview(String reference, int orderItemId, int rating, String? comment) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final key = _placed.keys.firstWhere((k) => _placed[k]!.reference == reference);
    final order = _placed[key]!;
    if (order.status != 'delivered') throw ApiFailure('review_not_delivered');
    return _put(key, order.copyWith(items: [
      for (final i in order.items)
        i.id == orderItemId
            ? OrderLine(id: i.id, name: i.name, label: i.label, quantity: i.quantity, reviewRating: rating, productSlug: i.productSlug, variantId: i.variantId)
            : i,
    ]));
  }

  /// Démo : réponse de la « page Orange Money » simulée dans l'app.
  void settlePayment(String reference, bool success) {
    final key = _placed.keys.firstWhere((k) => _placed[k]!.reference == reference);
    _put(key, _placed[key]!.withPayment(success ? PaymentState.paid : PaymentState.failed));
  }

  @override
  Future<List<PlacedOrder>> orders() async => _placed.values.toList().reversed.toList();

  @override
  Future<PlacedOrder> placeOrder(List<CartLine> lines, DeliveryAddress address, PaymentMethod method, int deliveryFee, {required String idempotencyKey}) async {
    await Future<void>.delayed(const Duration(milliseconds: 700));
    final existing = _placed[idempotencyKey];
    if (existing != null) return existing;
    const alphabet = '23456789ABCDEFGHJKLMNPQRSTUVWXYZ';
    final rnd = Random();
    final reference = 'KP-${List.generate(6, (_) => alphabet[rnd.nextInt(alphabet.length)]).join()}';
    final subtotal = lines.fold<int>(0, (sum, l) => sum + l.total);
    final window = deliveryWindow(DeliveryZones.initial.forNeighborhood(address.neighborhood), DateTime.now());

    return _put(idempotencyKey, PlacedOrder(
      reference: reference,
      total: subtotal + deliveryFee,
      address: address,
      method: method,
      shops: lines.map((l) => l.product.shop.id).toSet().length,
      paymentState: method == PaymentMethod.orangeMoney ? PaymentState.pending : null,
      items: [
        for (final l in lines)
          OrderLine(id: l.variant.id, name: l.product.name, label: l.variant.label, quantity: l.quantity, productSlug: l.product.slug, variantId: l.variant.id),
      ],
      // après 16 h (ou avant 8 h) : livraison au prochain matin, dès 8 h
      etaFrom: window.from,
      etaTo: window.to,
    ));
  }
}
