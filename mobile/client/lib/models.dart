/// Modèles alignés sur les réponses de l'API Laravel (/api/v1).
/// Clés d'icônes choisies par l'admin (mêmes que l'API et le site).
const categoryIconKeys = {'phone', 'moda', 'beleza', 'casa', 'cozinha', 'comida', 'bebe', 'desporto', 'informatica', 'ferramentas', 'livros', 'auto', 'saude', 'presentes', 'outros'};

class Category {
  const Category({required this.id, required this.slug, required this.names, required this.icon, this.parentId, this.children = const []});

  final int id;
  final String slug;
  final Map<String, String> names;
  final String icon;
  final int? parentId;

  /// Sous-catégories (écran Categorias, colonne de droite).
  final List<Category> children;

  String name(String locale) => names[locale] ?? names['pt'] ?? slug;
}

/// Bannière publicitaire du carrousel de l'accueil (promotions gérées par l'admin).
/// Sans photo, seule la couleur sert de fond : rien à télécharger.
class PromoBanner {
  const PromoBanner({required this.id, required this.title, this.subtitle, this.cta, required this.color, this.imageUrl, this.linkType = 'none', this.linkValue});

  final int id;
  final String title;
  final String? subtitle;
  final String? cta;

  /// Couleur de fond, « #RRGGBB ».
  final String color;
  final String? imageUrl;

  /// none, category (slug), product (slug) ou search (mots).
  final String linkType;
  final String? linkValue;
}

class Shop {
  const Shop({
    required this.id,
    required this.name,
    required this.neighborhood,
    required this.rating,
    required this.reviews,
    required this.sales,
    required this.whatsapp,
    this.slug = '',
    this.description = '',
  });

  /// Adresse de la boutique (page boutique : /shops/{slug}).
  final String slug;
  final String description;

  final int id;
  final String name;
  final String neighborhood;
  final double rating;
  final int reviews;
  final int sales;
  final String whatsapp;
}

class Variant {
  const Variant({required this.id, required this.label, required this.price, required this.stock, this.compareAtPrice});

  final int id;
  final String label;
  final int price;
  final int? compareAtPrice;
  final int stock;
}

/// Photo d'un produit : grande taille pour la fiche, miniature carrée pour les listes (WebP compressé côté serveur).
class ProductPhoto {
  const ProductPhoto({required this.url, required this.thumbUrl});

  final String url;
  final String thumbUrl;
}

class Product {
  const Product({
    required this.id,
    required this.slug,
    required this.name,
    required this.description,
    required this.categoryId,
    required this.shop,
    required this.variants,
    required this.photos,
    this.images = const [],
    this.rating,
    this.ratingCount = 0,
  });

  /// Note moyenne des avis publiés (null : pas encore d'avis).
  final double? rating;
  final int ratingCount;

  final int id;
  final String slug;
  final String name;
  final String description;
  final int categoryId;
  final Shop shop;
  final List<Variant> variants;
  /// Nombre de photos (sans adresse en mode démo : rayures à la place).
  final int photos;

  /// Vraies photos envoyées par le vendeur, dans l'ordre choisi.
  final List<ProductPhoto> images;

  /// Miniature de la première photo, pour les cartes et le panier.
  String? get thumbUrl => images.isEmpty ? null : images.first.thumbUrl;

  /// Même produit rattaché à une autre boutique (même boutique déjà dans le panier : regroupement).
  Product withShop(Shop shop) => Product(
      id: id, slug: slug, name: name, description: description, categoryId: categoryId, shop: shop, variants: variants, photos: photos, images: images, rating: rating, ratingCount: ratingCount);

  int get priceFrom => variants.map((v) => v.price).reduce((a, b) => a < b ? a : b);
  bool get inStock => variants.any((v) => v.stock > 0);
}

/// Ordre des listes de produits (mêmes valeurs que `sort` de l'API).
enum ProductSort {
  newest('newest'),
  priceAsc('price_asc'),
  priceDesc('price_desc'),
  bestSelling('best_selling');

  const ProductSort(this.api);
  final String api;
}

/// Tri et filtres d'une liste de produits. Envoyés à l'API ; appliqués sur le téléphone hors ligne et en démo.
class ProductFilter {
  const ProductFilter({this.sort = ProductSort.newest, this.minPrice, this.maxPrice, this.inStockOnly = false});

  final ProductSort sort;
  final int? minPrice;
  final int? maxPrice;
  final bool inStockOnly;

  /// Aucun tri ni filtre choisi.
  bool get isDefault => sort == ProductSort.newest && !hasFilters;

  /// Filtres (prix, stock) actifs, hors tri : pastille sur le bouton « Filtros ».
  bool get hasFilters => minPrice != null || maxPrice != null || inStockOnly;

  /// Paramètres de l'API (sans « newest », l'ordre par défaut).
  List<String> get queryParams => [
        if (sort != ProductSort.newest) 'sort=${sort.api}',
        if (minPrice != null) 'min_price=$minPrice',
        if (maxPrice != null) 'max_price=$maxPrice',
        if (inStockOnly) 'in_stock=1',
      ];

  ProductFilter copyWith({ProductSort? sort, int? Function()? minPrice, int? Function()? maxPrice, bool? inStockOnly}) => ProductFilter(
        sort: sort ?? this.sort,
        minPrice: minPrice != null ? minPrice() : this.minPrice,
        maxPrice: maxPrice != null ? maxPrice() : this.maxPrice,
        inStockOnly: inStockOnly ?? this.inStockOnly,
      );

  /// Même règle que l'API : une variante au moins dans la fourchette de prix (et en stock si demandé).
  /// [sold] : ventes connues pour « Mais vendidos » ; sinon l'ordre reçu est gardé.
  List<Product> apply(List<Product> products, {Map<int, int>? sold}) {
    bool keep(Variant v) =>
        (minPrice == null || v.price >= minPrice!) && (maxPrice == null || v.price <= maxPrice!) && (!inStockOnly || v.stock > 0);
    final list = [for (final p in products) if (!hasFilters || p.variants.any(keep)) p];
    switch (sort) {
      case ProductSort.priceAsc:
        list.sort((a, b) => a.priceFrom.compareTo(b.priceFrom));
      case ProductSort.priceDesc:
        list.sort((a, b) => b.priceFrom.compareTo(a.priceFrom));
      case ProductSort.bestSelling when sold != null:
        list.sort((a, b) => (sold[b.id] ?? 0).compareTo(sold[a.id] ?? 0));
      default:
        break;
    }
    return list;
  }
}

class CartLine {
  CartLine({required this.product, required this.variant, required this.quantity});

  final Product product;
  final Variant variant;
  int quantity;

  int get total => variant.price * quantity;
}

class DeliveryAddress {
  const DeliveryAddress({required this.neighborhood, required this.landmark, required this.phone, required this.latitude, required this.longitude, required this.hasWhatsapp, this.accuracy});

  final String neighborhood;
  final String landmark;
  final String phone;
  final double latitude;
  final double longitude;
  final bool hasWhatsapp;

  /// Précision du GPS en mètres ; null si le point a été posé à la main sur la carte.
  final double? accuracy;
}

enum PaymentMethod { cashOnDelivery, orangeMoney }

/// Statut du paiement mobile (null : paiement à la livraison).
enum PaymentState { pending, paid, failed }

class PlacedOrder {
  const PlacedOrder({
    required this.reference,
    required this.total,
    required this.address,
    required this.method,
    required this.shops,
    this.paymentState,
    this.paymentUrl,
    this.status = 'pending',
    this.courier,
    this.cancellationReason,
    this.items = const [],
    this.etaFrom,
    this.etaTo,
    this.deliveryCode,
  });

  /// Code à 4 chiffres à donner au livreur à la remise du colis (pendant la course seulement).
  final String? deliveryCode;

  /// Arrivée prévue chez le client (fenêtre), absente une fois la commande terminée.
  final DateTime? etaFrom;
  final DateTime? etaTo;

  /// Articles commandés (pour les avis après livraison).
  final List<OrderLine> items;

  PlacedOrder copyWith({
    String? status,
    ({String name, String phone})? courier,
    bool clearCourier = false,
    List<OrderLine>? items,
    ({DateTime from, DateTime to})? eta,
    bool clearEta = false,
    String? deliveryCode,
    bool clearCode = false,
  }) =>
      PlacedOrder(
        reference: reference,
        total: total,
        address: address,
        method: method,
        shops: shops,
        paymentState: paymentState,
        paymentUrl: paymentUrl,
        status: status ?? this.status,
        courier: clearCourier ? null : (courier ?? this.courier),
        cancellationReason: cancellationReason,
        items: items ?? this.items,
        etaFrom: clearEta ? null : (eta?.from ?? etaFrom),
        etaTo: clearEta ? null : (eta?.to ?? etaTo),
        deliveryCode: clearCode ? null : (deliveryCode ?? this.deliveryCode),
      );

  /// Livreur en route (nom, téléphone), seulement pendant la course.
  final ({String name, String phone})? courier;

  final String? cancellationReason;

  /// Statut de la commande côté serveur : pending, confirmed, preparing, out_for_delivery, delivered, cancelled, returned.
  final String status;

  final String reference;
  final int total;
  final DeliveryAddress address;
  final PaymentMethod method;
  final int shops;
  final PaymentState? paymentState;

  /// Page Orange Money où le client confirme, tant que le paiement est en attente.
  final String? paymentUrl;

  bool get awaitingPayment => method == PaymentMethod.orangeMoney && paymentState == PaymentState.pending;

  PlacedOrder withPayment(PaymentState state) =>
      PlacedOrder(reference: reference, total: total, address: address, method: method, shops: shops, paymentState: state, paymentUrl: null, status: state == PaymentState.failed ? 'cancelled' : status, items: items, etaFrom: etaFrom, etaTo: etaTo);
}

/// Article d'une commande ; [reviewRating] est la note donnée par le client (null : pas encore d'avis).
class OrderLine {
  const OrderLine({required this.id, required this.name, required this.quantity, this.label = '', this.reviewRating, this.productSlug, this.variantId});

  /// Produit et variante commandés, pour « Comprar de novo » (null : produit retiré depuis).
  final String? productSlug;
  final int? variantId;

  final int id;
  final String name;
  final String label;
  final int quantity;
  final int? reviewRating;
}

/// Avis publié sur un produit.
class Review {
  const Review({required this.rating, required this.author, this.comment, this.date});

  final int rating;
  final String author;
  final String? comment;
  final DateTime? date;
}

/// Client connecté (jeton Sanctum).
class ClientUser {
  const ClientUser({required this.phone, this.name, this.email, this.notifyFavorites = true, this.hasPassword = true});

  final String phone;
  final String? name;
  final String? email;

  /// Faux pour un compte créé par code SMS : l'app propose de choisir un mot de passe.
  final bool hasPassword;

  /// Alertes push quand un favori baisse de prix (activées par défaut).
  final bool notifyFavorites;

  ClientUser copyWith({String? name, String? email, bool? notifyFavorites, bool? hasPassword}) => ClientUser(
        phone: phone,
        name: name ?? this.name,
        email: email ?? this.email,
        notifyFavorites: notifyFavorites ?? this.notifyFavorites,
        hasPassword: hasPassword ?? this.hasPassword,
      );
}

/// Erreur lisible : code connu (traduit par l'app) ou message déjà traduit par le serveur.
class ApiFailure implements Exception {
  ApiFailure(this.message, {this.status});

  final String message;
  final int? status;

  /// Problème de réseau ou de serveur (pas une réponse « normale » de l'API comme 404 ou 422) :
  /// la copie gardée sur le téléphone peut servir à la place.
  bool get isUnreachable => message == 'network' || (status != null && status! >= 500);

  @override
  String toString() => message;
}

/// « 955 12 34 56 », « 00245… », « +245… » → « +245955123456 » ; null si invalide (même règle que le backend).
String? normalizePhone(String input) {
  var digits = input.replaceAll(RegExp(r'\D'), '');
  if (digits.startsWith('00')) digits = digits.substring(2);
  if (digits.length == 9) digits = '245$digits';
  return RegExp(r'^2459\d{8}$').hasMatch(digits) ? '+$digits' : null;
}

/// Partie locale d'un numéro, sans indicatif : « +245955123456 » → « 955 12 34 56 ».
/// Sert à préremplir un champ qui affiche déjà « +245 » devant.
String localPhone(String input) {
  final full = normalizePhone(input);
  if (full == null) return input.replaceFirst(RegExp(r'^\s*(\+|00)245\s*'), '').trim();
  final d = full.substring(4);
  return '${d.substring(0, 3)} ${d.substring(3, 5)} ${d.substring(5, 7)} ${d.substring(7)}';
}

/// Numéro complet lisible : « +245 955 12 34 56 ».
String displayPhone(String input) => normalizePhone(input) == null ? input : '+245 ${localPhone(input)}';

/// Texte sans accents ni majuscules, pour une recherche tolérante (« Karité » ≈ « karite »).
String foldText(String input) {
  const from = 'àáâãäåçèéêëìíîïñòóôõöùúûüýÿ';
  const to = 'aaaaaaceeeeiiiinooooouuuuyy';
  final lower = input.toLowerCase();
  final out = StringBuffer();
  for (final ch in lower.split('')) {
    final i = from.indexOf(ch);
    out.write(i < 0 ? ch : to[i]);
  }
  return out.toString();
}

// --- Sauvegarde locale (panier et adresse gardés sur le téléphone) ---

Map<String, Object?> shopToJson(Shop s) =>
    {'id': s.id, 'slug': s.slug, 'name': s.name, 'neighborhood': s.neighborhood, 'rating': s.rating, 'reviews': s.reviews, 'sales': s.sales, 'whatsapp': s.whatsapp};

Shop shopFromJson(Map<String, dynamic> j) => Shop(
      id: (j['id'] as num).toInt(),
      name: j['name'] as String? ?? '',
      neighborhood: j['neighborhood'] as String? ?? '',
      rating: (j['rating'] as num?)?.toDouble() ?? 0,
      reviews: (j['reviews'] as num?)?.toInt() ?? 0,
      sales: (j['sales'] as num?)?.toInt() ?? 0,
      whatsapp: j['whatsapp'] as String? ?? '',
      slug: j['slug'] as String? ?? '',
    );

Map<String, Object?> variantToJson(Variant v) => {'id': v.id, 'label': v.label, 'price': v.price, 'compare_at_price': v.compareAtPrice, 'stock': v.stock};

Variant variantFromJson(Map<String, dynamic> j) => Variant(
      id: (j['id'] as num).toInt(),
      label: j['label'] as String? ?? '',
      price: (j['price'] as num).toInt(),
      compareAtPrice: (j['compare_at_price'] as num?)?.toInt(),
      stock: (j['stock'] as num?)?.toInt() ?? 0,
    );

Map<String, Object?> productToJson(Product p) => {
      'id': p.id,
      'slug': p.slug,
      'name': p.name,
      'description': p.description,
      'category_id': p.categoryId,
      'shop': shopToJson(p.shop),
      'variants': [for (final v in p.variants) variantToJson(v)],
      'photos': p.photos,
      'images': [for (final i in p.images) {'url': i.url, 'thumb_url': i.thumbUrl}],
      'rating': p.rating,
      'rating_count': p.ratingCount,
    };

/// [shops] : boutiques déjà lues, pour que deux produits d'une même boutique partagent le même objet (regroupement du panier).
Product productFromJson(Map<String, dynamic> j, Map<int, Shop> shops) {
  final shop = shopFromJson(Map<String, dynamic>.from(j['shop'] as Map));
  return Product(
    id: (j['id'] as num).toInt(),
    slug: j['slug'] as String? ?? '',
    name: j['name'] as String? ?? '',
    description: j['description'] as String? ?? '',
    categoryId: (j['category_id'] as num?)?.toInt() ?? 0,
    shop: shops.putIfAbsent(shop.id, () => shop),
    variants: [for (final v in j['variants'] as List) variantFromJson(Map<String, dynamic>.from(v as Map))],
    photos: (j['photos'] as num?)?.toInt() ?? 0,
    images: productPhotosFromJson(j['images']),
    rating: (j['rating'] as num?)?.toDouble(),
    ratingCount: (j['rating_count'] as num?)?.toInt() ?? 0,
  );
}

/// Photos d'un produit telles que l'API les renvoie (`images` : url, thumb_url) ; ignore les entrées sans adresse.
List<ProductPhoto> productPhotosFromJson(Object? raw) => [
      if (raw is List)
        for (final i in raw)
          if (i is Map && i['url'] is String && (i['url'] as String).isNotEmpty)
            ProductPhoto(url: i['url'] as String, thumbUrl: i['thumb_url'] as String? ?? i['url'] as String),
    ];

Map<String, Object?> addressToJson(DeliveryAddress a) =>
    {'neighborhood': a.neighborhood, 'landmark': a.landmark, 'phone': a.phone, 'latitude': a.latitude, 'longitude': a.longitude, 'whatsapp': a.hasWhatsapp, 'accuracy': a.accuracy};

DeliveryAddress addressFromJson(Map<String, dynamic> j) => DeliveryAddress(
      neighborhood: j['neighborhood'] as String? ?? '',
      landmark: j['landmark'] as String? ?? '',
      phone: j['phone'] as String? ?? '',
      latitude: (j['latitude'] as num?)?.toDouble() ?? 0,
      longitude: (j['longitude'] as num?)?.toDouble() ?? 0,
      hasWhatsapp: j['whatsapp'] as bool? ?? false,
      accuracy: (j['accuracy'] as num?)?.toDouble(),
    );

/// Commande gardée sur le téléphone (mode démo : les commandes survivent au redémarrage de l'app).
Map<String, Object?> storedOrderToJson(PlacedOrder o) => {
      'reference': o.reference,
      'total': o.total,
      'address': addressToJson(o.address),
      'method': o.method.name,
      'shops': o.shops,
      'payment_state': o.paymentState?.name,
      'status': o.status,
      'courier': o.courier == null ? null : {'name': o.courier!.name, 'phone': o.courier!.phone},
      'delivery_code': o.deliveryCode,
      'cancellation_reason': o.cancellationReason,
      'eta_from': o.etaFrom?.toIso8601String(),
      'eta_to': o.etaTo?.toIso8601String(),
      'items': [
        for (final i in o.items)
          {'id': i.id, 'name': i.name, 'label': i.label, 'quantity': i.quantity, 'review_rating': i.reviewRating, 'product_slug': i.productSlug, 'variant_id': i.variantId},
      ],
    };

PlacedOrder storedOrderFromJson(Map<String, dynamic> j) {
  final courier = j['courier'] as Map?;
  return PlacedOrder(
    reference: j['reference'] as String,
    total: j['total'] as int,
    address: addressFromJson(Map<String, dynamic>.from(j['address'] as Map)),
    method: PaymentMethod.values.byName(j['method'] as String),
    shops: j['shops'] as int? ?? 1,
    paymentState: j['payment_state'] == null ? null : PaymentState.values.byName(j['payment_state'] as String),
    status: j['status'] as String? ?? 'pending',
    courier: courier == null ? null : (name: courier['name'] as String, phone: courier['phone'] as String),
    deliveryCode: j['delivery_code'] as String?,
    cancellationReason: j['cancellation_reason'] as String?,
    etaFrom: DateTime.tryParse(j['eta_from'] as String? ?? ''),
    etaTo: DateTime.tryParse(j['eta_to'] as String? ?? ''),
    items: [
      for (final raw in (j['items'] as List? ?? const []))
        OrderLine(
          id: (raw as Map)['id'] as int,
          name: raw['name'] as String,
          label: raw['label'] as String? ?? '',
          quantity: raw['quantity'] as int,
          reviewRating: raw['review_rating'] as int?,
          productSlug: raw['product_slug'] as String?,
          variantId: raw['variant_id'] as int?,
        ),
    ],
  );
}

Map<String, Object?> categoryToJson(Category c) => {
      'id': c.id,
      'slug': c.slug,
      'names': c.names,
      'icon': c.icon,
      'parent_id': c.parentId,
      if (c.children.isNotEmpty) 'children': [for (final child in c.children) categoryToJson(child)],
    };

Category categoryFromJson(Map<String, dynamic> j) => Category(
      id: (j['id'] as num).toInt(),
      slug: j['slug'] as String? ?? '',
      names: Map<String, String>.from(j['names'] as Map? ?? const {}),
      icon: j['icon'] as String? ?? '',
      parentId: (j['parent_id'] as num?)?.toInt(),
      children: [for (final child in (j['children'] as List? ?? const [])) categoryFromJson(Map<String, dynamic>.from(child as Map))],
    );

Map<String, Object?> bannerToJson(PromoBanner b) => {
      'id': b.id,
      'title': b.title,
      'subtitle': b.subtitle,
      'cta': b.cta,
      'color': b.color,
      'image_url': b.imageUrl,
      'link_type': b.linkType,
      'link_value': b.linkValue,
    };

PromoBanner bannerFromJson(Map<String, dynamic> j) => PromoBanner(
      id: (j['id'] as num).toInt(),
      title: j['title'] as String? ?? '',
      subtitle: j['subtitle'] as String?,
      cta: j['cta'] as String?,
      color: j['color'] as String? ?? '#0F6B4F',
      imageUrl: j['image_url'] as String?,
      linkType: j['link_type'] as String? ?? 'none',
      linkValue: j['link_value'] as String?,
    );

Map<String, Object?> reviewToJson(Review r) => {'rating': r.rating, 'author': r.author, 'comment': r.comment, 'date': r.date?.toIso8601String()};

Review reviewFromJson(Map<String, dynamic> j) => Review(
      rating: (j['rating'] as num).toInt(),
      author: j['author'] as String? ?? '',
      comment: j['comment'] as String?,
      date: j['date'] == null ? null : DateTime.tryParse(j['date'] as String),
    );

/// Délai de livraison d'un quartier (minutes), réglé par l'admin ; [ride] = trajet du livreur depuis la boutique.
class DeliveryEstimate {
  const DeliveryEstimate({required this.min, required this.max, this.ride = 30, this.neighborhood});

  final String? neighborhood;
  final int min;
  final int max;
  final int ride;

  Map<String, Object?> toJson() => {'neighborhood': neighborhood, 'min_minutes': min, 'max_minutes': max, 'ride_minutes': ride};

  factory DeliveryEstimate.fromJson(Map<String, dynamic> j) => DeliveryEstimate(
        neighborhood: j['neighborhood'] as String?,
        min: ((j['min_minutes'] ?? j['min']) as num).toInt(),
        max: ((j['max_minutes'] ?? j['max']) as num).toInt(),
        ride: ((j['ride_minutes'] ?? j['ride'] ?? 30) as num).toInt(),
      );
}

/// Fenêtre d'arrivée d'une commande passée à [now] (même règle que le serveur) : de 8 h à 16 h,
/// délais du quartier à partir de maintenant ; après 16 h ou avant 8 h, le prochain matin dès 8 h.
({DateTime from, DateTime to}) deliveryWindow(DeliveryEstimate estimate, DateTime now) {
  if (now.hour >= 8 && now.hour < 16) {
    return (from: now.add(Duration(minutes: estimate.min)), to: now.add(Duration(minutes: estimate.max)));
  }
  final start = DateTime(now.year, now.month, now.hour < 8 ? now.day : now.day + 1, 8);
  return (from: start, to: start.add(Duration(minutes: estimate.max)));
}

/// Délais par quartier de Bissau, avec celui des quartiers non listés.
class DeliveryZones {
  const DeliveryZones(this.zones, {this.fallback = const DeliveryEstimate(min: 60, max: 180)});

  /// Valeurs du serveur à son lancement : utilisées tant que l'app n'a jamais pu les lire.
  static const initial = DeliveryZones([
    DeliveryEstimate(neighborhood: 'Bissau Velho', min: 45, max: 120, ride: 15),
    DeliveryEstimate(neighborhood: 'Bandim', min: 60, max: 120, ride: 20),
    DeliveryEstimate(neighborhood: 'Pluba', min: 60, max: 150, ride: 25),
    DeliveryEstimate(neighborhood: 'Cuntum', min: 60, max: 150, ride: 25),
    DeliveryEstimate(neighborhood: 'Bairro Militar', min: 60, max: 150, ride: 25),
    DeliveryEstimate(neighborhood: 'Bairro de Ajuda', min: 60, max: 150, ride: 25),
    DeliveryEstimate(neighborhood: 'Missirá', min: 60, max: 150, ride: 20),
    DeliveryEstimate(neighborhood: 'Reno', min: 90, max: 180, ride: 30),
    DeliveryEstimate(neighborhood: 'Plack', min: 90, max: 180, ride: 30),
    DeliveryEstimate(neighborhood: 'Antula', min: 90, max: 180, ride: 35),
  ]);

  final List<DeliveryEstimate> zones;
  final DeliveryEstimate fallback;

  List<String> get neighborhoods => [for (final z in zones) z.neighborhood!];

  DeliveryEstimate forNeighborhood(String? name) {
    final key = name?.trim().toLowerCase();
    return zones.where((z) => z.neighborhood?.toLowerCase() == key).firstOrNull ?? fallback;
  }

  /// Du quartier le plus rapide au plus lent (fiche produit sans adresse connue).
  DeliveryEstimate get overall => zones.isEmpty
      ? fallback
      : DeliveryEstimate(min: zones.map((z) => z.min).reduce((a, b) => a < b ? a : b), max: zones.map((z) => z.max).reduce((a, b) => a > b ? a : b));

  Map<String, Object?> toJson() => {'data': [for (final z in zones) z.toJson()], 'default': fallback.toJson()};

  factory DeliveryZones.fromJson(Map<String, dynamic> j) => DeliveryZones(
        [for (final z in (j['data'] as List? ?? const [])) DeliveryEstimate.fromJson(Map<String, dynamic>.from(z as Map))],
        fallback: j['default'] is Map ? DeliveryEstimate.fromJson(Map<String, dynamic>.from(j['default'] as Map)) : const DeliveryEstimate(min: 60, max: 180),
      );
}
