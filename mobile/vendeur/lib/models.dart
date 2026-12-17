/// Données de l'app vendeur (montants en francs CFA, entiers).
library;

int _int(dynamic v) => v is int ? v : (v is num ? v.toInt() : int.tryParse('$v') ?? 0);

DateTime? _date(dynamic v) => v == null ? null : DateTime.tryParse(v.toString())?.toLocal();

/// Erreur de l'API : [message] est un code connu ('network', …) ou le texte déjà traduit du serveur.
class ApiFailure implements Exception {
  ApiFailure(this.message, {this.status});

  final String message;
  final int? status;

  @override
  String toString() => message;
}

/// Compte connecté (n'importe quel client peut ouvrir une boutique).
class Seller {
  const Seller({required this.name, required this.phone, required this.token});

  final String name;
  final String phone;
  final String token;

  Map<String, dynamic> toJson() => {'name': name, 'phone': phone, 'token': token};

  static Seller? fromJson(Map<String, dynamic> json) {
    final token = json['token'];
    if (token is! String || token.isEmpty) return null;
    return Seller(name: json['name'] as String? ?? '', phone: json['phone'] as String? ?? '', token: token);
  }
}

enum ShopStatus { pending, verified, rejected, suspended }

/// Dossier d'identité : ce qui a été envoyé (jamais les fichiers eux-mêmes).
class Identity {
  const Identity({
    this.documentType,
    this.documentNumber,
    this.hasFront = false,
    this.hasBack = false,
    this.hasSelfie = false,
    this.complete = false,
    this.missing = const [],
  });

  final String? documentType; // national_id, passport
  final String? documentNumber;
  final bool hasFront, hasBack, hasSelfie, complete;
  final List<String> missing;

  bool get isPassport => documentType == 'passport';

  factory Identity.fromJson(Map<String, dynamic>? j) => j == null
      ? const Identity()
      : Identity(
          documentType: j['document_type'] as String?,
          documentNumber: j['document_number'] as String?,
          hasFront: j['has_front'] == true,
          hasBack: j['has_back'] == true,
          hasSelfie: j['has_selfie'] == true,
          complete: j['complete'] == true,
          missing: [for (final m in (j['missing'] as List? ?? const [])) '$m'],
        );
}

/// Contrat accepté (preuve de la signature électronique).
class Agreement {
  const Agreement({required this.version, required this.current, required this.locale, required this.signerName, required this.acceptedAt});

  final String version;
  final bool current;
  final String locale;
  final String signerName;
  final DateTime? acceptedAt;

  factory Agreement.fromJson(Map<String, dynamic> j) => Agreement(
    version: '${j['version']}',
    current: j['current'] == true,
    locale: j['locale'] as String? ?? 'pt',
    signerName: j['signer_name'] as String? ?? '',
    acceptedAt: _date(j['accepted_at']),
  );

  static Agreement? maybe(dynamic j) => j is Map ? Agreement.fromJson(Map<String, dynamic>.from(j)) : null;
}

class Shop {
  const Shop({
    required this.id,
    required this.name,
    required this.neighborhood,
    required this.status,
    this.description,
    this.phone,
    this.whatsapp,
    this.statusReason,
    this.identity = const Identity(),
    this.contract,
  });

  final int id;
  final String name;
  final String neighborhood;
  final ShopStatus status;
  final String? description, phone, whatsapp, statusReason;
  final Identity identity;
  final Agreement? contract;

  bool get verified => status == ShopStatus.verified;
  bool get contractOk => contract?.current ?? false;

  /// Le vendeur peut encore compléter son dossier (avant la validation).
  bool get inReview => status == ShopStatus.pending || status == ShopStatus.rejected;

  Shop copyWith({Identity? identity, Agreement? contract, ShopStatus? status}) => Shop(
    id: id,
    name: name,
    neighborhood: neighborhood,
    status: status ?? this.status,
    description: description,
    phone: phone,
    whatsapp: whatsapp,
    statusReason: statusReason,
    identity: identity ?? this.identity,
    contract: contract ?? this.contract,
  );

  factory Shop.fromJson(Map<String, dynamic> j) => Shop(
    id: _int(j['id']),
    name: j['name'] as String? ?? '',
    neighborhood: j['neighborhood'] as String? ?? '',
    status: ShopStatus.values.firstWhere((s) => s.name == j['status'], orElse: () => ShopStatus.pending),
    description: j['description'] as String?,
    phone: j['phone'] as String?,
    whatsapp: j['whatsapp'] as String?,
    statusReason: j['status_reason'] as String?,
    identity: Identity.fromJson(j['identity'] is Map ? Map<String, dynamic>.from(j['identity'] as Map) : null),
    contract: Agreement.maybe(j['contract']),
  );
}

/// Texte du contrat dans une langue.
class ContractText {
  const ContractText(this.title, this.body);

  final String title;
  final String body;
}

class ContractInfo {
  const ContractInfo({required this.version, required this.texts, this.accepted, required this.needsAcceptance});

  final String version;
  final Map<String, ContractText> texts;
  final Agreement? accepted;
  final bool needsAcceptance;

  factory ContractInfo.fromJson(Map<String, dynamic> j) => ContractInfo(
    version: '${j['version']}',
    texts: {for (final e in (j['texts'] as Map).entries) '${e.key}': ContractText('${(e.value as Map)['title'] ?? ''}', '${(e.value as Map)['body'] ?? ''}')},
    accepted: Agreement.maybe(j['accepted']),
    needsAcceptance: j['needs_acceptance'] == true,
  );
}

class OrderLine {
  const OrderLine({required this.id, required this.name, required this.quantity, required this.lineTotal, required this.status, this.attributes = const {}});

  final int id;
  final String name;
  final int quantity;
  final int lineTotal;
  final String status; // pending, confirmed, ready, delivered, cancelled
  final Map<String, String> attributes;

  String get attributesLabel => attributes.values.where((v) => v.isNotEmpty).join(' · ');

  factory OrderLine.fromJson(Map<String, dynamic> j) => OrderLine(
    id: _int(j['id']),
    name: j['product_name'] as String? ?? '',
    quantity: _int(j['quantity']),
    lineTotal: _int(j['line_total']),
    status: j['status'] as String? ?? 'pending',
    attributes: j['variant_attributes'] is Map ? {for (final e in (j['variant_attributes'] as Map).entries) '${e.key}': '${e.value}'} : const {},
  );
}

class SellerOrder {
  const SellerOrder({
    required this.reference,
    required this.status,
    required this.neighborhood,
    required this.items,
    required this.total,
    required this.net,
    required this.createdAt,
    this.paymentMethod,
  });

  final String reference;
  final String status;
  final String neighborhood;
  final List<OrderLine> items;
  final int total;
  final int net;
  final DateTime? createdAt;
  final String? paymentMethod;

  bool get toConfirm => items.any((i) => i.status == 'pending');
  bool get toPrepare => !toConfirm && items.any((i) => i.status == 'confirmed');
  bool get toHandle => toConfirm || toPrepare;

  factory SellerOrder.fromJson(Map<String, dynamic> j) => SellerOrder(
    reference: '${j['reference']}',
    status: '${j['status']}',
    neighborhood: j['delivery_neighborhood'] as String? ?? '',
    items: [for (final i in (j['items'] as List? ?? const [])) OrderLine.fromJson(Map<String, dynamic>.from(i as Map))],
    total: _int(j['shop_total']),
    net: _int(j['net']),
    createdAt: _date(j['created_at']),
    paymentMethod: j['payment_method'] as String?,
  );
}

class Variant {
  const Variant({this.id, required this.price, required this.stock, this.comparePrice, this.attributes = const {}});

  final int? id;
  final int price;
  final int stock;
  final int? comparePrice;
  final Map<String, String> attributes;

  Map<String, dynamic> toJson() => {
    'id': ?id,
    'price': price,
    'stock': stock,
    'compare_at_price': comparePrice != null && comparePrice! > price ? comparePrice : null,
    if (attributes.isNotEmpty) 'attributes': attributes,
  };

  factory Variant.fromJson(Map<String, dynamic> j) => Variant(
    id: _int(j['id']),
    price: _int(j['price']),
    stock: _int(j['stock']),
    comparePrice: j['compare_at_price'] == null ? null : _int(j['compare_at_price']),
    attributes: j['attributes'] is Map ? {for (final e in (j['attributes'] as Map).entries) '${e.key}': '${e.value}'} : const {},
  );
}

class ProductImage {
  const ProductImage({required this.id, required this.url, required this.thumbUrl});

  final int id;
  final String url;
  final String thumbUrl;

  factory ProductImage.fromJson(Map<String, dynamic> j) => ProductImage(id: _int(j['id']), url: '${j['url']}', thumbUrl: '${j['thumb_url'] ?? j['url']}');
}

class Product {
  const Product({
    required this.id,
    required this.name,
    required this.status,
    required this.categoryId,
    this.description,
    this.statusReason,
    this.variants = const [],
    this.images = const [],
    this.favorites = 0,
  });

  final int id;
  final String name;
  final String status; // draft, pending_review, active, rejected, archived
  final int categoryId;
  final String? description, statusReason;
  final List<Variant> variants;
  final List<ProductImage> images;
  final int favorites;

  int get stock => variants.fold(0, (s, v) => s + v.stock);
  int get priceFrom => variants.isEmpty ? 0 : variants.map((v) => v.price).reduce((a, b) => a < b ? a : b);

  factory Product.fromJson(Map<String, dynamic> j) => Product(
    id: _int(j['id']),
    name: j['name'] as String? ?? '',
    status: j['status'] as String? ?? 'pending_review',
    categoryId: _int(j['category_id']),
    description: j['description'] as String?,
    statusReason: j['status_reason'] as String?,
    variants: [for (final v in (j['variants'] as List? ?? const [])) Variant.fromJson(Map<String, dynamic>.from(v as Map))],
    images: [for (final i in (j['images'] as List? ?? const [])) ProductImage.fromJson(Map<String, dynamic>.from(i as Map))],
    favorites: _int(j['favorites_count']),
  );
}

class Category {
  const Category({required this.id, required this.name, this.children = const []});

  final int id;
  final String name;
  final List<Category> children;

  factory Category.fromJson(Map<String, dynamic> j) => Category(
    id: _int(j['id']),
    name: j['name'] as String? ?? '',
    children: [for (final c in (j['children'] as List? ?? const [])) Category.fromJson(Map<String, dynamic>.from(c as Map))],
  );

  /// Liste à plat « Parent › Enfant » pour un menu déroulant.
  static List<(int, String)> flatten(List<Category> roots, [String prefix = '']) => [
    for (final c in roots) ...[(c.id, '$prefix${c.name}'), ...flatten(c.children, '$prefix${c.name} › ')],
  ];
}

class Payout {
  const Payout({required this.id, required this.net, required this.status, this.periodStart, this.periodEnd, this.paidAt, this.method});

  final int id;
  final int net;
  final String status; // pending, paid
  final String? periodStart, periodEnd, method;
  final DateTime? paidAt;

  factory Payout.fromJson(Map<String, dynamic> j) => Payout(
    id: _int(j['id']),
    net: _int(j['net_amount']),
    status: '${j['status']}',
    periodStart: j['period_start'] as String?,
    periodEnd: j['period_end'] as String?,
    paidAt: _date(j['paid_at']),
    method: j['method'] as String?,
  );
}

class Earnings {
  const Earnings({this.net = 0, this.gross = 0, this.commission = 0, this.awaitingCash = 0, this.pendingPayouts = 0, this.payouts = const []});

  final int net, gross, commission, awaitingCash, pendingPayouts;
  final List<Payout> payouts;

  factory Earnings.fromJson(Map<String, dynamic> j) {
    final b = Map<String, dynamic>.from(j['balance'] as Map? ?? const {});
    return Earnings(
      net: _int(b['net']),
      gross: _int(b['gross']),
      commission: _int(b['commission']),
      awaitingCash: _int(b['awaiting_cash']),
      pendingPayouts: _int(b['pending_payouts']),
      payouts: [for (final p in (j['payouts'] as List? ?? const [])) Payout.fromJson(Map<String, dynamic>.from(p as Map))],
    );
  }
}

/// Fichier choisi dans le téléphone (photo ou vidéo), envoyé tel quel.
class PickedFile {
  const PickedFile(this.name, this.bytes, this.mime);

  final String name;
  final List<int> bytes;
  final String mime;
}

/// « 955 12 34 56 » → « +245955123456 » ; null si le numéro n'est pas valable.
String? normalizePhone(String input) {
  var digits = input.replaceAll(RegExp(r'\D'), '');
  if (digits.startsWith('00')) digits = digits.substring(2);
  if (digits.length == 9) digits = '245$digits';
  return RegExp(r'^2459\d{8}$').hasMatch(digits) ? '+$digits' : null;
}
