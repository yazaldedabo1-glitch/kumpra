import '../models.dart';
import 'repository.dart';

/// Démo intégrée (sans API_URL) : un nouveau vendeur qui ouvre sa boutique, puis une boutique validée.
class DemoRepository implements SellerRepository {
  DemoRepository({this.latency = const Duration(milliseconds: 250), bool verified = false}) {
    if (verified) {
      _shop = Shop(
        id: 7,
        name: 'Loja Aua',
        neighborhood: 'Bandim',
        status: ShopStatus.verified,
        identity: const Identity(documentType: 'national_id', hasFront: true, hasBack: true, hasSelfie: true, complete: true),
        contract: Agreement(version: contractVersion, current: true, locale: 'pt', signerName: 'Aua Djaló', acceptedAt: DateTime(2026, 12, 17, 10)),
      );
    }
  }

  static const demoPhone = '955 000 301';
  static const demoCode = '123456';
  static const demoPassword = 'kumpra123';
  static const contractVersion = '2026-12';

  final Duration latency;
  Shop? _shop;

  final _orders = <SellerOrder>[
    SellerOrder(
      reference: 'KMP-24017',
      status: 'pending',
      neighborhood: 'Bairro Militar',
      total: 45000,
      net: 40500,
      createdAt: DateTime.now().subtract(const Duration(minutes: 12)),
      items: const [
        OrderLine(id: 1, name: 'Tecnos Spark 20 · 128 Go', quantity: 1, lineTotal: 45000, status: 'pending', attributes: {'cor': 'Preto'}),
      ],
    ),
    SellerOrder(
      reference: 'KMP-24009',
      status: 'confirmed',
      neighborhood: 'Pluba',
      total: 7000,
      net: 6300,
      createdAt: DateTime.now().subtract(const Duration(hours: 2)),
      items: const [OrderLine(id: 2, name: 'Capa de silicone', quantity: 2, lineTotal: 7000, status: 'confirmed')],
    ),
    SellerOrder(
      reference: 'KMP-23990',
      status: 'delivered',
      neighborhood: 'Cuntum',
      total: 12000,
      net: 10800,
      createdAt: DateTime.now().subtract(const Duration(days: 2)),
      items: const [OrderLine(id: 3, name: 'Carregador rápido 25 W', quantity: 1, lineTotal: 12000, status: 'delivered')],
    ),
  ];

  late final _products = <Product>[
    const Product(
      id: 1,
      name: 'Tecnos Spark 20 · 128 Go',
      status: 'active',
      categoryId: 2,
      favorites: 6,
      variants: [
        Variant(id: 1, price: 45000, stock: 3, attributes: {'cor': 'Preto'}),
      ],
    ),
    const Product(id: 2, name: 'Capa de silicone', status: 'active', categoryId: 3, variants: [Variant(id: 2, price: 3500, stock: 1)]),
    const Product(id: 3, name: 'Auriculares Bluetooth', status: 'pending_review', categoryId: 3, variants: [Variant(id: 3, price: 9000, stock: 10)]),
  ];

  Future<void> _wait() => Future.delayed(latency);

  @override
  Future<String> requestCode(String phone) async {
    await _wait();
    if (normalizePhone(phone) == null) throw ApiFailure('invalid_phone');
    return 'whatsapp';
  }

  @override
  Future<Seller> verifyCode(String phone, String code) async {
    await _wait();
    if (code != demoCode) throw ApiFailure('invalid_code');
    return Seller(name: 'Aua Djaló', phone: normalizePhone(phone) ?? phone, token: 'demo');
  }

  @override
  Future<Seller> login(String login, String password) async {
    await _wait();
    if (password != demoPassword) throw ApiFailure('login_failed');
    return Seller(name: 'Aua Djaló', phone: normalizePhone(login) ?? login, token: 'demo');
  }

  @override
  Future<Seller> register({required String name, required String phone, String? email, required String password}) async {
    await _wait();
    final normalized = normalizePhone(phone);
    if (normalized == null) throw ApiFailure('invalid_phone');
    if (normalized == normalizePhone(demoPhone) && _shop != null) throw ApiFailure('phone_taken');
    return Seller(name: name, phone: normalized, token: 'demo');
  }

  @override
  Future<ContractInfo> publicContract() async {
    await _wait();
    return const ContractInfo(version: contractVersion, texts: demoContract, needsAcceptance: true);
  }

  @override
  void resume(Seller seller) {}

  @override
  Future<void> logout({String? deviceToken}) async {}

  @override
  Future<void> registerDevice(String token) async {}

  void verifyShop() => _shop = _shop?.copyWith(status: ShopStatus.verified);

  @override
  Future<Shop?> shop() async {
    await _wait();
    return _shop;
  }

  @override
  Future<Shop> createShop({required String name, required String neighborhood, String? whatsapp, String? description}) async {
    await _wait();
    return _shop = Shop(id: 7, name: name, neighborhood: neighborhood, whatsapp: whatsapp, description: description, status: ShopStatus.pending);
  }

  @override
  Future<Shop> updateShop({required String name, required String neighborhood, String? whatsapp, String? description}) async {
    await _wait();
    final s = _shop!;
    return _shop = Shop(
      id: s.id,
      name: name,
      neighborhood: neighborhood,
      whatsapp: whatsapp,
      description: description,
      status: s.status == ShopStatus.rejected ? ShopStatus.pending : s.status,
      identity: s.identity,
      contract: s.contract,
    );
  }

  @override
  Future<Identity> sendIdentity({String? documentType, String? documentNumber, PickedFile? front, PickedFile? back, PickedFile? selfie}) async {
    await _wait();
    final i = _shop!.identity;
    final type = documentType ?? i.documentType;
    final hasFront = i.hasFront || front != null;
    final hasBack = i.hasBack || back != null;
    final hasSelfie = i.hasSelfie || selfie != null;
    final missing = [if (type == null) 'document_type', if (!hasFront) 'front', if (type != 'passport' && !hasBack) 'back', if (!hasSelfie) 'selfie'];
    final identity = Identity(
      documentType: type,
      documentNumber: documentNumber ?? i.documentNumber,
      hasFront: hasFront,
      hasBack: hasBack,
      hasSelfie: hasSelfie,
      complete: missing.isEmpty,
      missing: missing,
    );
    _shop = _shop!.copyWith(identity: identity);
    return identity;
  }

  @override
  Future<ContractInfo> contract() async {
    await _wait();
    return ContractInfo(version: contractVersion, texts: demoContract, accepted: _shop?.contract, needsAcceptance: !(_shop?.contractOk ?? false));
  }

  @override
  Future<Agreement> acceptContract({required String version, required String locale, required String signerName}) async {
    await _wait();
    final a = Agreement(version: version, current: true, locale: locale, signerName: signerName, acceptedAt: DateTime.now());
    _shop = _shop!.copyWith(contract: a);
    return a;
  }

  @override
  Future<String?> contractCopyLink() async => null;

  @override
  Future<List<SellerOrder>> orders({bool toHandle = false}) async {
    await _wait();
    return [
      for (final o in _orders)
        if (!toHandle || o.toHandle) o,
    ];
  }

  void _setItems(String reference, String from, String to) {
    final i = _orders.indexWhere((o) => o.reference == reference);
    if (i < 0) throw ApiFailure('not_found');
    final o = _orders[i];
    _orders[i] = SellerOrder(
      reference: o.reference,
      status: to,
      neighborhood: o.neighborhood,
      total: o.total,
      net: o.net,
      createdAt: o.createdAt,
      items: [
        for (final l in o.items)
          l.status == from ? OrderLine(id: l.id, name: l.name, quantity: l.quantity, lineTotal: l.lineTotal, status: to, attributes: l.attributes) : l,
      ],
    );
  }

  @override
  Future<void> confirmOrder(String reference) async {
    await _wait();
    _setItems(reference, 'pending', 'confirmed');
  }

  @override
  Future<void> markReady(String reference) async {
    await _wait();
    _setItems(reference, 'confirmed', 'ready');
  }

  @override
  Future<List<Product>> products() async {
    await _wait();
    return List.of(_products);
  }

  @override
  Future<List<Category>> categories() async => const [
    Category(
      id: 1,
      name: 'Telemóveis e acessórios',
      children: [
        Category(id: 2, name: 'Telemóveis'),
        Category(id: 3, name: 'Acessórios'),
      ],
    ),
    Category(id: 4, name: 'Moda'),
    Category(id: 5, name: 'Cosméticos'),
    Category(id: 6, name: 'Eletrodomésticos'),
  ];

  @override
  Future<Product> saveProduct({int? id, required String name, required int categoryId, String? description, required List<Variant> variants}) async {
    await _wait();
    final index = id == null ? -1 : _products.indexWhere((p) => p.id == id);
    final old = index < 0 ? null : _products[index];
    final product = Product(
      id: id ?? (_products.length + 1),
      name: name,
      status: old?.status == 'active' ? 'active' : 'pending_review',
      categoryId: categoryId,
      description: description,
      variants: variants,
      images: old?.images ?? const [],
    );
    if (index < 0) {
      _products.insert(0, product);
    } else {
      _products[index] = product;
    }
    return product;
  }

  Product _withImages(int productId, List<ProductImage> Function(List<ProductImage>) change) {
    final i = _products.indexWhere((p) => p.id == productId);
    final p = _products[i];
    return _products[i] = Product(
      id: p.id,
      name: p.name,
      status: p.status,
      categoryId: p.categoryId,
      description: p.description,
      variants: p.variants,
      images: change(p.images),
      favorites: p.favorites,
    );
  }

  @override
  Future<Product> addImage(int productId, PickedFile image) async {
    await _wait();
    // pas de serveur pour garder la photo : une image d'exemple (data URL) la représente
    const url =
        'data:image/svg+xml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHdpZHRoPSI4MCIgaGVpZ2h0PSI4MCI+PHJlY3Qgd2lkdGg9IjgwIiBoZWlnaHQ9IjgwIiBmaWxsPSIjRTNGMEVBIi8+PC9zdmc+';
    return _withImages(productId, (l) => [...l, ProductImage(id: DateTime.now().microsecondsSinceEpoch, url: url, thumbUrl: url)]);
  }

  @override
  Future<Product> deleteImage(int productId, int imageId) async {
    await _wait();
    return _withImages(
      productId,
      (l) => [
        for (final i in l)
          if (i.id != imageId) i,
      ],
    );
  }

  @override
  Future<Earnings> earnings() async {
    await _wait();
    return Earnings(
      net: 10800,
      gross: 12000,
      commission: 1200,
      awaitingCash: 0,
      pendingPayouts: 0,
      payouts: [
        Payout(id: 1, net: 63000, status: 'paid', periodStart: '2026-12-01', periodEnd: '2026-12-07', paidAt: DateTime(2026, 12, 9), method: 'orange_money'),
      ],
    );
  }

  /// Texte court pour la démo ; le vrai contrat vient du serveur (backend/resources/contracts).
  static const demoContract = {
    'pt': ContractText('Contrato de vendedor e política de utilização da Kumpra (demonstração)', '''
Este é um resumo de demonstração. Com a API, a app mostra o contrato completo.

## 1. Inscrição e verificação
- O Vendedor dá informações verdadeiras e envia um documento de identidade e um selfie em vídeo.
- A loja só abre depois da validação pela Kumpra.

## 2. Produtos
- Só produtos reais e autorizados, com fotos verdadeiras e preço em francos CFA.

## 3. Pagamento e comissão
- O cliente paga à Kumpra. A Kumpra paga ao Vendedor o preço de venda menos uma comissão de 10 %.'''),
    'kea': ContractText('Kontratu di bindidur ku regra di uzu di Kumpra (demonstrason)', '''
Es i un rezumu di demonstrason. Ku API, aplikason ta mostra kontratu interu.

## 1. Inskrison ku verifikason
- Bindidur ta da informason di bardadi i i ta manda dukumentu di identidadi ku selfie na vídeu.
- Loja ta abri son dipus di Kumpra valida.

## 2. Produtus
- Son produtus di bardadi ku lei ta aseita, ku futu di bardadi ku presu na franku CFA.

## 3. Pagamentu ku komison
- Klienti ta paga Kumpra. Kumpra ta paga Bindidur presu di bindi menus un komison di 10 %.'''),
    'fr': ContractText('Contrat vendeur et politique d\'utilisation de Kumpra (démonstration)', '''
Ceci est un résumé de démonstration. Avec l'API, l'app affiche le contrat complet.

## 1. Inscription et vérification
- Le Vendeur donne des informations exactes et envoie une pièce d'identité et un selfie vidéo.
- La boutique n'ouvre qu'après la validation par Kumpra.

## 2. Produits
- Uniquement des produits réels et autorisés, avec de vraies photos et un prix en francs CFA.

## 3. Paiement et commission
- Le client paie Kumpra. Kumpra reverse au Vendeur le prix de vente moins une commission de 10 %.'''),
  };
}
