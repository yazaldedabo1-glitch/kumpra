import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kumpra_client/data/api_repository.dart';

/// Réponses du vrai serveur : la liste des produits ne contient pas l'objet catégorie,
/// et un produit peut être rangé dans une sous-catégorie (écran rouge « No element » sur le Pixel).
void main() {
  test('un produit d\'une sous-catégorie est rattaché à sa catégorie principale', () async {
    final client = MockClient((request) async {
      final body = switch (request.url.path) {
        '/api/v1/categories' => {
            'data': [
              {
                'id': 1,
                'slug': 'telemoveis',
                'name': 'Telemóveis',
                'children': [
                  {'id': 5, 'slug': 'capas', 'name': 'Capas', 'children': []},
                ],
              },
            ],
          },
        _ => {
            'data': [
              {
                'id': 9,
                'slug': 'capa-a15',
                'name': 'Capa A15',
                'category_id': 5,
                'images': [],
                'shop': {'id': 1, 'name': 'Loja Djassi'},
                'variants': [
                  {'id': 3, 'attributes': null, 'price': 2500, 'stock': 4},
                ],
              },
            ],
          },
      };
      return http.Response(jsonEncode(body), 200, headers: {'content-type': 'application/json'});
    });
    final repo = ApiRepository('http://test', client: client);

    final categories = await repo.categories();
    final products = await repo.products();
    expect(products.single.categoryId, 1);
    expect(categories.map((c) => c.id), contains(products.single.categoryId));
  });

  test('icône choisie par l\'admin, sinon le slug ; sous-catégories gardées', () async {
    final client = MockClient((request) async => http.Response(
          jsonEncode({
            'data': [
              {'id': 7, 'slug': 'alimentacao', 'name': 'Alimentação', 'icon': 'comida', 'children': [
                {'id': 8, 'slug': 'arroz', 'name': 'Arroz', 'icon': null, 'children': []},
              ]},
              {'id': 1, 'slug': 'telemoveis', 'name': 'Telemóveis', 'icon': '📱', 'children': []},
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        ));
    final categories = await ApiRepository('http://test', client: client).categories();
    expect(categories.map((c) => c.icon), ['comida', 'telemoveis']);
    expect(categories.first.children.single.icon, 'comida');
    expect(categories.first.children.single.parentId, 7);
  });
}
