import 'dart:math';

import '../models.dart';
import 'repository.dart';

/// Données d'exemple pour la démonstration (aucun appel réseau).
class DemoRepository implements Repository {
  static const _shops = [
    Shop(id: 1, name: 'Loja Djassi', neighborhood: 'Bandim', rating: 4.6, reviews: 38, sales: 120, whatsapp: '+245955000101'),
    Shop(id: 2, name: 'Mindjer Moda', neighborhood: 'Pluba', rating: 4.8, reviews: 52, sales: 210, whatsapp: '+245955000102'),
    Shop(id: 3, name: 'Bonita Beleza', neighborhood: 'Cuntum', rating: 4.5, reviews: 19, sales: 64, whatsapp: '+245955000103'),
    Shop(id: 4, name: 'Casa Fidjus', neighborhood: 'Bissau Velho', rating: 4.3, reviews: 11, sales: 40, whatsapp: '+245955000104'),
  ];

  static const _categories = [
    Category(id: 1, slug: 'telemoveis', icon: 'phone', names: {'pt': 'Telemóveis', 'kea': 'Telefoni', 'fr': 'Téléphones'}),
    Category(id: 2, slug: 'moda', icon: 'moda', names: {'pt': 'Moda', 'kea': 'Ropa', 'fr': 'Mode'}),
    Category(id: 3, slug: 'cosmeticos', icon: 'beleza', names: {'pt': 'Beleza', 'kea': 'Beleza', 'fr': 'Beauté'}),
    Category(id: 4, slug: 'eletrodomesticos', icon: 'casa', names: {'pt': 'Casa', 'kea': 'Kasa', 'fr': 'Maison'}),
  ];

  static final _products = <Product>[
    Product(id: 1, slug: 'samsung-galaxy-a15', name: 'Samsung Galaxy A15 · 128 GB', categoryId: 1, shop: _shops[0], photos: 4,
        description: 'Ecrã 6,5", bateria 5000 mAh, dual SIM. Garantia de 6 meses na loja.',
        variants: const [Variant(id: 11, label: 'Preto', price: 95000, stock: 4), Variant(id: 12, label: 'Azul', price: 95000, stock: 2), Variant(id: 13, label: 'Verde', price: 97000, stock: 0)]),
    Product(id: 2, slug: 'tecno-spark-20', name: 'Tecno Spark 20', categoryId: 1, shop: _shops[0], photos: 3,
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
    Product(id: 7, slug: 'creme-karite', name: 'Creme corporal karité', categoryId: 3, shop: _shops[2], photos: 1,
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
  Future<List<Product>> products({int? categoryId, String? query}) async {
    final q = foldText(query?.trim() ?? '');
    return _products
        .where((p) => categoryId == null || p.categoryId == categoryId)
        .where((p) => q.isEmpty || foldText('${p.name} ${p.shop.name} ${p.description}').contains(q))
        .toList();
  }

  static const demoCode = '123456';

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
    return ClientUser(phone: normalizePhone(phone) ?? phone, name: name);
  }

  String? _session;

  @override
  String? get sessionToken => _session;

  @override
  void resumeSession(String token) => _session = token;

  @override
  Future<void> logout() async => _session = null;

  @override
  Future<PlacedOrder> refreshOrder(String reference) async => _placed.values.firstWhere((o) => o.reference == reference);

  /// Démo : réponse de la « page Orange Money » simulée dans l'app.
  void settlePayment(String reference, bool success) {
    final key = _placed.keys.firstWhere((k) => _placed[k]!.reference == reference);
    _placed[key] = _placed[key]!.withPayment(success ? PaymentState.paid : PaymentState.failed);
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

    return _placed[idempotencyKey] = PlacedOrder(
      reference: reference,
      total: subtotal + deliveryFee,
      address: address,
      method: method,
      shops: lines.map((l) => l.product.shop.id).toSet().length,
      paymentState: method == PaymentMethod.orangeMoney ? PaymentState.pending : null,
    );
  }
}
