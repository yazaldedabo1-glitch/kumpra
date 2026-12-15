import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models.dart';
import 'repository.dart';

/// Appels à /api/v1 (authentification Sanctum par jeton Bearer).
class ApiRepository implements CourierRepository {
  ApiRepository(this.baseUrl, {http.Client? client}) : _client = client ?? http.Client();

  final String baseUrl;
  final http.Client _client;
  String locale = 'pt';
  String? _token;

  Future<dynamic> _send(String method, String path, [Map<String, dynamic>? body]) async {
    final request = http.Request(method, Uri.parse('$baseUrl/api/v1$path'))
      ..headers.addAll({
        'Accept': 'application/json',
        'Accept-Language': locale,
        if (body != null) 'Content-Type': 'application/json',
        if (_token != null) 'Authorization': 'Bearer $_token',
      });
    if (body != null) request.body = jsonEncode(body);

    final http.Response response;
    try {
      response = await http.Response.fromStream(await _client.send(request).timeout(const Duration(seconds: 20)));
    } catch (_) {
      throw ApiFailure('network');
    }

    final text = utf8.decode(response.bodyBytes);
    final data = text.isEmpty ? null : jsonDecode(text);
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

  @override
  Future<String> requestCode(String phone) async {
    final data = await _send('POST', '/auth/otp/request', {'phone': phone});
    return data['channel'] as String? ?? 'sms';
  }

  @override
  Future<Courier> verifyCode(String phone, String code) async {
    return _signedIn(await _send('POST', '/auth/otp/verify', {'phone': phone, 'code': code, 'device_name': 'app-livreur'}));
  }

  @override
  Future<Courier> login(String login, String password) async =>
      _signedIn(await _send('POST', '/auth/login', {'login': login.trim(), 'password': password, 'device_name': 'app-livreur'}));

  @override
  Future<void> setPassword({String? current, required String password}) async {
    await _send('PUT', '/me/password', {
      if (current != null && current.isNotEmpty) 'current_password': current,
      'password': password,
      'password_confirmation': password,
    });
  }

  Future<Courier> _signedIn(dynamic data) async {
    final user = Map<String, dynamic>.from(data['user'] as Map);
    if (user['role'] != 'courier') {
      _token = data['token'] as String;
      await logout();
      throw ApiFailure('not_courier');
    }
    final courier = Courier(name: user['name'] as String? ?? '', phone: user['phone'] as String, token: data['token'] as String);
    _token = courier.token;
    return courier;
  }

  @override
  void resume(Courier courier) => _token = courier.token;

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
    await _send('POST', '/devices', {'token': token, 'app': 'courier', 'platform': 'android'});
  }

  @override
  Future<List<Delivery>> deliveries({bool history = false}) async {
    final data = await _send('GET', '/courier/deliveries${history ? '?history=1' : ''}');
    return [for (final d in data['data'] as List) Delivery.fromJson(Map<String, dynamic>.from(d as Map))];
  }

  Future<Delivery> _one(String path, [Map<String, dynamic>? body]) async {
    final data = await _send('POST', path, body);
    return Delivery.fromJson(Map<String, dynamic>.from(data['data'] as Map));
  }

  @override
  Future<Delivery> pickUp(int id, {DateTime? at}) => _one('/courier/deliveries/$id/pickup', {'occurred_at': ?at?.toUtc().toIso8601String()});

  @override
  Future<Delivery> deliver(int id, int cashCollected, {DateTime? at, String? code}) => _one(
      '/courier/deliveries/$id/deliver', {'cash_collected': cashCollected, 'delivery_code': ?code, 'occurred_at': ?at?.toUtc().toIso8601String()});

  @override
  Future<Delivery> fail(int id, String reason) => _one('/courier/deliveries/$id/fail', {'reason': reason});

  @override
  Future<CashSummary> cash() async => CashSummary.fromJson(Map<String, dynamic>.from(await _send('GET', '/courier/cash') as Map));
}
