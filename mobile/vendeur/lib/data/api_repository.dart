import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models.dart';
import 'repository.dart';

/// Appels à /api/v1 (authentification Sanctum par jeton Bearer).
class ApiRepository implements SellerRepository {
  ApiRepository(this.baseUrl, {http.Client? client}) : _client = client ?? http.Client();

  final String baseUrl;
  final http.Client _client;
  String locale = 'pt';
  String? _token;

  Map<String, String> get _headers => {'Accept': 'application/json', 'Accept-Language': locale, if (_token != null) 'Authorization': 'Bearer $_token'};

  Future<dynamic> _send(String method, String path, [Map<String, dynamic>? body]) async {
    final request = http.Request(method, Uri.parse('$baseUrl/api/v1$path'))..headers.addAll(_headers);
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    return _run(request, const Duration(seconds: 20));
  }

  /// Envoi de fichier : délai plus long (vidéo sur réseau lent).
  Future<dynamic> _upload(String path, Map<String, String> fields, Map<String, PickedFile> files) {
    final request = http.MultipartRequest('POST', Uri.parse('$baseUrl/api/v1$path'))
      ..headers.addAll(_headers)
      ..fields.addAll(fields);
    files.forEach((field, f) => request.files.add(http.MultipartFile.fromBytes(field, f.bytes, filename: f.name)));
    return _run(request, const Duration(minutes: 3));
  }

  Future<dynamic> _run(http.BaseRequest request, Duration timeout) async {
    final http.Response response;
    try {
      response = await http.Response.fromStream(await _client.send(request).timeout(timeout));
    } catch (_) {
      throw ApiFailure('network');
    }
    final text = utf8.decode(response.bodyBytes, allowMalformed: true);
    dynamic data;
    try {
      data = text.isEmpty ? null : jsonDecode(text);
    } catch (_) {
      data = null;
    }
    if (response.statusCode == 413) throw ApiFailure('file_too_big', status: 413);
    if (response.statusCode >= 400) {
      throw ApiFailure(_firstMessage(data) ?? 'HTTP ${response.statusCode}', status: response.statusCode);
    }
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

  static Map<String, dynamic> _data(dynamic json) => Map<String, dynamic>.from(json['data'] as Map);

  @override
  Future<String> requestCode(String phone) async {
    final data = await _send('POST', '/auth/otp/request', {'phone': phone});
    return data['channel'] as String? ?? 'sms';
  }

  @override
  Future<Seller> verifyCode(String phone, String code) async =>
      _signedIn(await _send('POST', '/auth/otp/verify', {'phone': phone, 'code': code, 'device_name': 'app-vendeur'}));

  @override
  Future<Seller> login(String login, String password) async =>
      _signedIn(await _send('POST', '/auth/login', {'login': login.trim(), 'password': password, 'device_name': 'app-vendeur'}));

  @override
  Future<Seller> register({required String name, required String phone, String? email, required String password}) async => _signedIn(await _send('POST', '/auth/register', {
        'name': name.trim(),
        'phone': phone,
        'email': (email ?? '').trim().isEmpty ? null : email!.trim(),
        'password': password,
        'password_confirmation': password,
        'device_name': 'app-vendeur',
      }));

  @override
  Future<ContractInfo> publicContract() async => ContractInfo.fromJson(_data(await _send('GET', '/seller-contract')));

  Seller _signedIn(dynamic data) {
    final user = Map<String, dynamic>.from(data['user'] as Map);
    final seller = Seller(name: user['name'] as String? ?? '', phone: user['phone'] as String, token: data['token'] as String);
    _token = seller.token;
    return seller;
  }

  @override
  void resume(Seller seller) => _token = seller.token;

  @override
  Future<void> logout({String? deviceToken}) async {
    try {
      if (_token != null) await _send('POST', '/auth/logout', {'device_token': ?deviceToken});
    } on ApiFailure {
      // le jeton est oublié quand même
    }
    _token = null;
  }

  @override
  Future<void> registerDevice(String token) async {
    await _send('POST', '/devices', {'token': token, 'app': 'seller', 'platform': 'android'});
  }

  @override
  Future<Shop?> shop() async {
    try {
      return Shop.fromJson(_data(await _send('GET', '/seller/shop')));
    } on ApiFailure catch (e) {
      if (e.status == 404) return null;
      rethrow;
    }
  }

  Map<String, dynamic> _shopBody(String name, String neighborhood, String? whatsapp, String? description) => {
    'name': name.trim(),
    'neighborhood': neighborhood.trim(),
    'whatsapp': (whatsapp ?? '').trim().isEmpty ? null : whatsapp!.trim(),
    'description': (description ?? '').trim().isEmpty ? null : description!.trim(),
  };

  @override
  Future<Shop> createShop({required String name, required String neighborhood, String? whatsapp, String? description}) async =>
      Shop.fromJson(_data(await _send('POST', '/seller/shop', _shopBody(name, neighborhood, whatsapp, description))));

  @override
  Future<Shop> updateShop({required String name, required String neighborhood, String? whatsapp, String? description}) async =>
      Shop.fromJson(_data(await _send('PATCH', '/seller/shop', _shopBody(name, neighborhood, whatsapp, description))));

  @override
  Future<Identity> sendIdentity({String? documentType, String? documentNumber, PickedFile? front, PickedFile? back, PickedFile? selfie}) async {
    final data = await _upload(
      '/seller/shop/identity',
      {'document_type': ?documentType, 'document_number': ?documentNumber},
      {'front': ?front, 'back': ?back, 'selfie': ?selfie},
    );
    return Identity.fromJson(_data(data));
  }

  @override
  Future<ContractInfo> contract() async => ContractInfo.fromJson(_data(await _send('GET', '/seller/contract')));

  @override
  Future<Agreement> acceptContract({required String version, required String locale, required String signerName}) async {
    final data = await _send('POST', '/seller/contract', {
      'version': version,
      'locale': locale,
      'signer_name': signerName,
      'accepted': true,
      'channel': 'app-vendeur',
    });
    return Agreement.fromJson(_data(data));
  }

  @override
  Future<String?> contractCopyLink() async => (await _send('GET', '/seller/contract/copy-link'))['url'] as String?;

  @override
  Future<List<SellerOrder>> orders({bool toHandle = false}) async {
    final data = await _send('GET', '/seller/orders${toHandle ? '?to_handle=1' : ''}');
    return [for (final o in data['data'] as List) SellerOrder.fromJson(Map<String, dynamic>.from(o as Map))];
  }

  @override
  Future<void> confirmOrder(String reference) => _send('POST', '/seller/orders/$reference/confirm');

  @override
  Future<void> markReady(String reference) => _send('POST', '/seller/orders/$reference/ready');

  @override
  Future<List<Product>> products() async {
    final data = await _send('GET', '/seller/products?per_page=100');
    return [for (final p in data['data'] as List) Product.fromJson(Map<String, dynamic>.from(p as Map))];
  }

  @override
  Future<List<Category>> categories() async {
    final data = await _send('GET', '/categories');
    return [for (final c in data['data'] as List) Category.fromJson(Map<String, dynamic>.from(c as Map))];
  }

  @override
  Future<Product> saveProduct({int? id, required String name, required int categoryId, String? description, required List<Variant> variants}) async {
    final body = {
      'name': name.trim(),
      'category_id': categoryId,
      'description': (description ?? '').trim().isEmpty ? null : description!.trim(),
      'variants': [for (final v in variants) v.toJson()],
    };
    final data = id == null ? await _send('POST', '/seller/products', body) : await _send('PUT', '/seller/products/$id', body);
    return Product.fromJson(_data(data));
  }

  @override
  Future<Product> addImage(int productId, PickedFile image) async =>
      Product.fromJson(_data(await _upload('/seller/products/$productId/images', const {}, {'image': image})));

  @override
  Future<Product> deleteImage(int productId, int imageId) async =>
      Product.fromJson(_data(await _send('DELETE', '/seller/products/$productId/images/$imageId')));

  @override
  Future<Earnings> earnings() async => Earnings.fromJson(_data(await _send('GET', '/seller/payouts')));
}
