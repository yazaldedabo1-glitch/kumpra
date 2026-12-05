import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models.dart';
import 'repository.dart';

/// Lecture du catalogue depuis l'API Laravel (/api/v1).
/// La commande via l'API demande la connexion par téléphone : elle arrive avec l'écran de connexion.
class ApiRepository implements Repository {
  ApiRepository(this.baseUrl, {this.locale = 'pt'});

  final String baseUrl;
  String locale;

  Future<dynamic> _get(String path) async {
    final response = await http.get(Uri.parse('$baseUrl/api/v1$path'), headers: {'Accept': 'application/json', 'Accept-Language': locale});
    if (response.statusCode != 200) throw Exception('API ${response.statusCode}');
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  @override
  Future<List<Category>> categories() async {
    final data = (await _get('/categories'))['data'] as List;
    return [
      for (final c in data)
        Category(id: c['id'], slug: c['slug'], icon: c['slug'], names: {locale: c['name'] as String}),
    ];
  }

  @override
  Future<List<Product>> products({int? categoryId, String? query}) async {
    final params = <String>[
      if (categoryId != null) 'category=$categoryId',
      if (query != null && query.isNotEmpty) 'q=${Uri.encodeQueryComponent(query)}',
    ];
    final data = (await _get('/products${params.isEmpty ? '' : '?${params.join('&')}'}'))['data'] as List;

    return [
      for (final p in data)
        Product(
          id: p['id'],
          slug: p['slug'],
          name: p['name'],
          description: p['description'] ?? '',
          categoryId: p['category']?['id'] ?? 0,
          photos: (p['images'] as List?)?.length ?? 0,
          shop: Shop(id: p['shop']['id'], name: p['shop']['name'], neighborhood: p['shop']['neighborhood'] ?? '', rating: 0, reviews: 0, sales: 0, whatsapp: ''),
          variants: [
            for (final v in p['variants'] as List)
              Variant(id: v['id'], label: (v['attributes'] as Map?)?.values.join(' · ') ?? '', price: v['price'], compareAtPrice: v['compare_at_price'], stock: v['stock']),
          ],
        ),
    ];
  }

  @override
  Future<PlacedOrder> placeOrder(List<CartLine> lines, DeliveryAddress address, PaymentMethod method, int deliveryFee) {
    throw UnimplementedError('Connexion par téléphone requise (écran à venir).');
  }
}
