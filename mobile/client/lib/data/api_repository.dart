import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models.dart';
import 'repository.dart';

/// Catalogue, connexion et commande via l'API Laravel (/api/v1, jeton Sanctum).
class ApiRepository implements Repository {
  ApiRepository(this.baseUrl, {this.locale = 'pt', http.Client? client}) : _client = client ?? http.Client();

  final String baseUrl;
  final http.Client _client;
  String locale;
  String? _token;

  /// Adresses déjà créées sur le serveur, pour ne pas en recréer une à chaque commande.
  final Map<String, int> _addressIds = {};

  /// Pauses entre deux essais d'une lecture (GET) ratée : réseau mobile instable, proxy qui coupe.
  /// Modifiable dans les tests.
  List<Duration> retryDelays = const [Duration(milliseconds: 800), Duration(seconds: 2)];

  /// Une lecture (GET) est réessayée en silence sur coupure, réponse illisible ou erreur 5xx/429 ;
  /// une écriture jamais (elle a pu passer : la commande a son propre identifiant d'idempotence).
  Future<dynamic> _send(String method, String path, {Map<String, dynamic>? body, Map<String, String> headers = const {}}) async {
    for (var attempt = 0;; attempt++) {
      try {
        return await _sendOnce(method, path, body: body, headers: headers);
      } on ApiFailure catch (e) {
        final retryable = e.message == 'network' || e.status == null || e.status! >= 500 || e.status == 429;
        if (method != 'GET' || !retryable || attempt >= retryDelays.length) rethrow;
        await Future<void>.delayed(retryDelays[attempt]);
      }
    }
  }

  Future<dynamic> _sendOnce(String method, String path, {Map<String, dynamic>? body, Map<String, String> headers = const {}}) async {
    final request = http.Request(method, Uri.parse('$baseUrl/api/v1$path'))
      ..headers.addAll({
        'Accept': 'application/json',
        'Accept-Language': locale,
        if (body != null) 'Content-Type': 'application/json',
        if (_token != null) 'Authorization': 'Bearer $_token',
        ...headers,
      });
    if (body != null) request.body = jsonEncode(body);

    final http.Response response;
    try {
      response = await http.Response.fromStream(await _client.send(request).timeout(const Duration(seconds: 25)));
    } catch (_) {
      throw ApiFailure('network');
    }

    // une page HTML (portail wifi, proxy de l'opérateur, serveur en panne) n'est pas une réponse de l'API
    dynamic data;
    try {
      final text = utf8.decode(response.bodyBytes, allowMalformed: true);
      data = text.trim().isEmpty ? null : jsonDecode(text);
    } on FormatException {
      if (response.statusCode >= 500) throw ApiFailure('network', status: response.statusCode);
      throw ApiFailure('network');
    }
    if (response.statusCode >= 400) throw ApiFailure(_firstMessage(data) ?? 'HTTP ${response.statusCode}', status: response.statusCode);
    return data;
  }

  static String? _firstMessage(dynamic data) {
    if (data is! Map) return null;
    final errors = data['errors'];
    if (errors is Map && errors.isNotEmpty) {
      final first = errors.values.first;
      if (first is List && first.isNotEmpty) return first.first.toString();
    }
    return data['message']?.toString();
  }

  /// Sous-catégorie → catégorie principale (l'accueil ne montre que les catégories principales).
  final Map<int, int> _topCategory = {};

  void _rememberTree(Object? children, int top) {
    if (children is! List) return;
    for (final c in children) {
      if (c is! Map || c['id'] is! int) continue;
      _topCategory[c['id'] as int] = top;
      _rememberTree(c['children'], top);
    }
  }

  @override
  Future<List<Category>> categories() async {
    final data = (await _send('GET', '/categories'))['data'] as List;
    for (final c in data) {
      _topCategory[c['id'] as int] = c['id'] as int;
      _rememberTree(c['children'], c['id'] as int);
    }
    return [
      for (final c in data)
        Category(
          id: c['id'],
          slug: c['slug'],
          icon: _iconOf(c),
          names: {locale: c['name'] as String},
          children: [
            for (final child in (c['children'] as List? ?? const []))
              Category(id: child['id'], slug: child['slug'], icon: _iconOf(c), names: {locale: child['name'] as String}, parentId: c['id'] as int),
          ],
        ),
    ];
  }

  /// Icône choisie par l'admin si l'app la connaît, sinon le slug (catégories de départ).
  String _iconOf(Map c) => categoryIconKeys.contains(c['icon']) ? c['icon'] as String : c['slug'] as String;

  @override
  Future<DeliveryZones> deliveryZones() async => DeliveryZones.fromJson(Map<String, dynamic>.from(await _send('GET', '/delivery-zones') as Map));

  @override
  Future<List<PromoBanner>> banners() async {
    final data = (await _send('GET', '/banners'))['data'] as List;
    return [for (final b in data) bannerFromJson(Map<String, dynamic>.from(b as Map))];
  }

  @override
  Future<List<Product>> products({int? categoryId, String? query, String? shop, ProductFilter filter = const ProductFilter(), int page = 1}) async {
    final params = <String>[
      if (categoryId != null) 'category=$categoryId',
      if (query != null && query.isNotEmpty) 'q=${Uri.encodeQueryComponent(query)}',
      if (shop != null) 'shop=${Uri.encodeQueryComponent(shop)}',
      ...filter.queryParams,
      'per_page=${Repository.pageSize}',
      if (page > 1) 'page=$page',
    ];
    final data = (await _send('GET', '/products${params.isEmpty ? '' : '?${params.join('&')}'}'))['data'] as List;

    return [for (final p in data) _product(p as Map)];
  }

  @override
  Future<List<Product>> bestSellers() async {
    final data = (await _send('GET', '/products?sort=best_selling&per_page=50'))['data'] as List;
    return [for (final p in data) _product(p as Map)];
  }

  @override
  Future<List<Product>> recommendations({String? visitorId, bool personalized = true}) async {
    final data = (await _send('GET', '/recommendations?limit=20&personalized=${personalized ? 1 : 0}', headers: {if (visitorId != null && personalized) 'X-Visitor-Id': visitorId}))['data'] as List;
    return [for (final p in data) _product(p as Map)];
  }

  @override
  Future<List<Product>> similar(Product product) async {
    final data = (await _send('GET', '/products/${Uri.encodeComponent(product.slug)}/similar?limit=10'))['data'] as List;
    return [for (final p in data) _product(p as Map)];
  }

  @override
  Future<void> sendEvents(String? visitorId, List<Map<String, dynamic>> events) async {
    await _send('POST', '/events', body: {'events': events}, headers: {'X-Visitor-Id': ?visitorId});
  }

  @override
  Future<void> forgetHistory(String? visitorId) async {
    await _send('DELETE', '/events', headers: {'X-Visitor-Id': ?visitorId});
  }

  Product _product(Map p) => Product(
        id: p['id'],
        slug: p['slug'],
        name: p['name'],
        description: p['description'] ?? '',
        categoryId: _topCategory[p['category_id'] ?? p['category']?['id']] ?? p['category_id'] ?? p['category']?['id'] ?? 0,
        photos: (p['images'] as List?)?.length ?? 0,
        images: productPhotosFromJson(p['images']),
        rating: (p['rating']?['average'] as num?)?.toDouble(),
        ratingCount: (p['rating']?['count'] as num?)?.toInt() ?? 0,
        shop: Shop(id: p['shop']['id'], slug: p['shop']['slug'] ?? '', name: p['shop']['name'], neighborhood: p['shop']['neighborhood'] ?? '', rating: 0, reviews: 0, sales: 0, whatsapp: ''),
        variants: [
          for (final v in p['variants'] as List)
            Variant(id: v['id'], label: attributesLabel(v['attributes']), price: v['price'], compareAtPrice: v['compare_at_price'], stock: v['stock']),
        ],
      );

  @override
  Future<Shop> shop(String slug) async {
    final s = (await _send('GET', '/shops/${Uri.encodeComponent(slug)}'))['data'] as Map;
    return Shop(
      id: s['id'],
      slug: s['slug'] ?? slug,
      name: s['name'] ?? '',
      neighborhood: s['neighborhood'] ?? '',
      description: s['description'] ?? '',
      rating: (s['rating']?['average'] as num?)?.toDouble() ?? 0,
      reviews: (s['rating']?['count'] as num?)?.toInt() ?? 0,
      sales: 0,
      whatsapp: s['whatsapp'] ?? s['phone'] ?? '',
    );
  }

  @override
  Future<Product> product(String slug) async => _product((await _send('GET', '/products/${Uri.encodeComponent(slug)}'))['data'] as Map);

  @override
  Future<List<Product>> favorites() async => [for (final p in (await _send('GET', '/favorites'))['data'] as List) _product(p as Map)];

  @override
  Future<void> setFavorite(int productId, bool favorite) async {
    if (favorite) {
      await _send('POST', '/favorites', body: {'product_id': productId});
    } else {
      await _send('DELETE', '/favorites/$productId');
    }
  }

  @override
  Future<List<Review>> reviews(String productSlug) async {
    final data = (await _send('GET', '/products/$productSlug/reviews'))['data'] as List;
    return [
      for (final r in data)
        Review(
          rating: (r['rating'] as num).toInt(),
          author: r['author'] as String? ?? '',
          comment: r['comment'] as String?,
          date: DateTime.tryParse(r['created_at'] as String? ?? ''),
        ),
    ];
  }

  @override
  Future<PlacedOrder> submitReview(String reference, int orderItemId, int rating, String? comment) async {
    await _send('POST', '/reviews', body: {'order_item_id': orderItemId, 'rating': rating, if (comment != null && comment.trim().isNotEmpty) 'comment': comment.trim()});
    return refreshOrder(reference);
  }

  @override
  bool get isDemo => false;

  /// Le serveur propose Orange Money (simulé tant que le compte marchand n'est pas ouvert).
  @override
  bool get orangeMoney => true;

  @override
  Future<String> requestCode(String phone) async {
    final data = await _send('POST', '/auth/otp/request', body: {'phone': phone});
    return data['channel'] as String? ?? 'sms';
  }

  @override
  Future<ClientUser> verifyCode(String phone, String code, {String? name}) async {
    final data = await _send('POST', '/auth/otp/verify', body: {
      'phone': phone,
      'code': code,
      'device_name': 'app-cliente',
      if (name != null && name.trim().isNotEmpty) 'name': name.trim(),
    });
    _token = data['token'] as String;
    final user = data['user'] as Map;
    return _clientUser(user);
  }

  @override
  Future<ClientUser> login(String login, String password) async {
    final data = await _send('POST', '/auth/login', body: {'login': login.trim(), 'password': password, 'device_name': 'app-cliente'});
    _token = data['token'] as String;
    return _clientUser(data['user'] as Map);
  }

  @override
  Future<ClientUser> register({required String name, required String phone, String? email, required String password}) async {
    final data = await _send('POST', '/auth/register', body: {
      'name': name.trim(),
      'phone': phone,
      if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
      'password': password,
      'password_confirmation': password,
      'device_name': 'app-cliente',
    });
    _token = data['token'] as String;
    return _clientUser(data['user'] as Map);
  }

  @override
  Future<void> setPassword({String? current, required String password}) async {
    await _send('PUT', '/me/password', body: {'current_password': ?current, 'password': password, 'password_confirmation': password});
  }

  @override
  Future<ClientUser> updateProfile({String? name, String? email}) async {
    final user = (await _send('PATCH', '/me', body: {'name': name, 'email': email}))['data'] as Map;
    return _clientUser(user);
  }

  @override
  Future<ClientUser> setFavoriteAlerts(bool on) async =>
      _clientUser((await _send('PATCH', '/me', body: {'notify_favorites': on}))['data'] as Map);

  ClientUser _clientUser(Map user) => ClientUser(
        phone: user['phone'] as String,
        name: user['name'] as String?,
        email: user['email'] as String?,
        notifyFavorites: user['notify_favorites'] as bool? ?? true,
        hasPassword: user['has_password'] as bool? ?? true,
      );

  @override
  Future<void> deleteAccount() async {
    await _send('DELETE', '/me');
    _token = null;
  }

  @override
  String? get sessionToken => _token;

  @override
  void resumeSession(String token) => _token = token;

  @override
  Future<void> logout({String? deviceToken}) async {
    try {
      if (_token != null) await _send('POST', '/auth/logout', body: {'device_token': ?deviceToken});
    } on ApiFailure {
      // le jeton est oublié quand même
    }
    _token = null;
    _addressIds.clear();
  }

  @override
  Future<void> registerDevice(String token) async {
    await _send('POST', '/devices', body: {'token': token, 'app': 'client', 'platform': 'android'});
  }

  @override
  Future<List<PlacedOrder>> orders() async {
    final data = (await _send('GET', '/orders'))['data'] as List;
    return [for (final o in data) orderFromJson(Map<String, dynamic>.from(o as Map))];
  }

  @override
  Future<PlacedOrder> refreshOrder(String reference) async {
    final data = await _send('GET', '/orders/${Uri.encodeComponent(reference)}');
    return orderFromJson(Map<String, dynamic>.from(data['data'] as Map));
  }

  /// Le panier du serveur est recréé à partir du panier du téléphone, puis la commande est passée.
  @override
  Future<PlacedOrder> placeOrder(List<CartLine> lines, DeliveryAddress address, PaymentMethod method, int deliveryFee, {required String idempotencyKey}) async {
    await _send('DELETE', '/cart');
    for (final line in lines) {
      await _send('POST', '/cart/items', body: {'variant_id': line.variant.id, 'quantity': line.quantity});
    }
    final addressId = await _addressId(address);
    final data = await _send(
      'POST',
      '/orders',
      body: {'address_id': addressId, 'payment_method': _method(method)},
      headers: {'Idempotency-Key': idempotencyKey},
    );
    return orderFromJson(Map<String, dynamic>.from(data['data'] as Map), whatsapp: address.hasWhatsapp);
  }

  Future<int> _addressId(DeliveryAddress a) async {
    final key = [a.neighborhood, a.landmark, a.phone, a.latitude, a.longitude, a.hasWhatsapp].join('|');
    final known = _addressIds[key];
    if (known != null) return known;
    final data = await _send('POST', '/addresses', body: {
      'neighborhood': a.neighborhood,
      'landmark': a.landmark,
      'latitude': a.latitude,
      'longitude': a.longitude,
      'phone': a.phone,
      if (a.hasWhatsapp) 'whatsapp': a.phone,
      'is_default': true,
    });
    return _addressIds[key] = (data['data']['id'] as num).toInt();
  }

  static String _method(PaymentMethod m) => switch (m) {
        PaymentMethod.cashOnDelivery => 'cash_on_delivery',
        PaymentMethod.orangeMoney => 'orange_money',
      };
}

/// Attributs d'une variante : objet JSON, ou liste vide quand PHP sérialise un tableau vide.
String attributesLabel(dynamic attributes) => attributes is Map ? attributes.values.where((v) => v != null && '$v'.isNotEmpty).join(' · ') : '';

/// Lecture d'OrderResource.
PlacedOrder orderFromJson(Map<String, dynamic> json, {bool whatsapp = false}) {
  final a = Map<String, dynamic>.from(json['delivery_address'] as Map? ?? const {});
  final payment = json['payment'] is Map ? Map<String, dynamic>.from(json['payment'] as Map) : null;
  final method = json['payment_method'] == 'orange_money' ? PaymentMethod.orangeMoney : PaymentMethod.cashOnDelivery;
  return PlacedOrder(
    paymentState: method == PaymentMethod.orangeMoney
        ? switch (payment?['status']) {
            'paid' => PaymentState.paid,
            'failed' || 'refunded' => PaymentState.failed,
            _ => PaymentState.pending,
          }
        : null,
    paymentUrl: payment?['payment_url'] as String?,
    reference: json['reference'] as String,
    status: json['status'] as String? ?? 'pending',
    cancellationReason: json['cancellation_reason'] as String?,
    etaFrom: switch (json['eta']) { {'from': final String from} => DateTime.tryParse(from)?.toLocal(), _ => null },
    etaTo: switch (json['eta']) { {'to': final String to} => DateTime.tryParse(to)?.toLocal(), _ => null },
    items: [
      for (final shop in (json['shops'] as List? ?? const []))
        for (final i in ((shop as Map)['items'] as List? ?? const []))
          OrderLine(
            id: ((i as Map)['id'] as num).toInt(),
            name: i['product_name'] as String? ?? '',
            label: attributesLabel(i['attributes']),
            quantity: (i['quantity'] as num?)?.toInt() ?? 1,
            reviewRating: (i['review_rating'] as num?)?.toInt(),
            productSlug: i['product_slug'] as String?,
            variantId: (i['variant_id'] as num?)?.toInt(),
          ),
    ],
    deliveryCode: switch (json['delivery']) { {'code': final String code} => code, _ => null },
    courier: switch (json['delivery']) {
      {'courier': {'name': final String name, 'phone': final String phone}} => (name: name, phone: phone),
      _ => null,
    },
    total: (json['total'] as num).toInt(),
    method: method,
    shops: (json['shops'] as List?)?.length ?? 1,
    address: DeliveryAddress(
      neighborhood: a['neighborhood'] as String? ?? '',
      landmark: a['landmark'] as String? ?? '',
      phone: a['phone'] as String? ?? '',
      latitude: (a['latitude'] as num?)?.toDouble() ?? 0,
      longitude: (a['longitude'] as num?)?.toDouble() ?? 0,
      hasWhatsapp: whatsapp,
    ),
  );
}
