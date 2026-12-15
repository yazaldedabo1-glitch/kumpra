import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kumpra_client/data/api_repository.dart';
import 'package:kumpra_client/data/demo_repository.dart';
import 'package:kumpra_client/main.dart';
import 'package:kumpra_client/models.dart';
import 'package:kumpra_client/screens/product_screen.dart';
import 'package:kumpra_client/share.dart';
import 'package:kumpra_client/state/app_state.dart';
import 'package:kumpra_client/widgets/paged_products.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(420, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  test('pages et boutique : paramètres envoyés à l\'API', () async {
    final urls = <Uri>[];
    final repo = ApiRepository('https://api.kumpra.gw', client: MockClient((req) async {
      urls.add(req.url);
      if (req.url.path.endsWith('/shops/loja-djassi')) {
        return http.Response('{"data":{"id":1,"slug":"loja-djassi","name":"Loja Djassi","neighborhood":"Bandim","description":"Telemóveis","whatsapp":"+245955000101","rating":{"average":4.6,"count":38}}}', 200,
            headers: {'content-type': 'application/json; charset=utf-8'});
      }
      return http.Response('{"data":[]}', 200, headers: {'content-type': 'application/json'});
    }));
    await repo.products(shop: 'loja-djassi', page: 2);
    expect(urls.last.queryParameters, {'shop': 'loja-djassi', 'per_page': '20', 'page': '2'});
    final shop = await repo.shop('loja-djassi');
    expect((shop.name, shop.reviews, shop.rating, shop.description), ('Loja Djassi', 38, 4.6, 'Telemóveis'));
    expect(shopShareText(shop, 'pt', site: 'https://kumpra.gw').split('\n').last, 'https://kumpra.gw/pt/s/loja-djassi');
  });

  testWidgets('« Ver mais » charge la page suivante, puis disparaît à la dernière', (tester) async {
    phone(tester);
    final repo = DemoRepository();
    final model = (await repo.products()).first;
    // 45 produits : pages de 20, 20 et 5
    Product numbered(int i) => Product(
        id: 1000 + i, slug: 'p$i', name: 'Produto $i', description: '', categoryId: 1, shop: model.shop, variants: model.variants, photos: 0);
    final asked = <int>[];
    Future<List<Product>> load(ProductFilter filter, int page) async {
      asked.add(page);
      return [for (var i = (page - 1) * 20; i < 45 && i < page * 20; i++) numbered(i)];
    }

    await tester.pumpWidget(KumpraApp(state: AppState(repo)));
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.text('Início'))).push(MaterialPageRoute<void>(
      builder: (_) => Scaffold(body: PagedProductGrid(load: load, categoryKey: 'phone', categoryName: 'Telemóveis')),
    ));
    await tester.pumpAndSettle();
    expect(asked, [1]);

    for (final expected in [2, 3]) {
      await tester.scrollUntilVisible(find.byKey(const Key('load_more')), 400);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('load_more')));
      await tester.pumpAndSettle();
      expect(asked.last, expected);
    }
    expect(find.byKey(const Key('load_more')), findsNothing);
    await tester.scrollUntilVisible(find.text('Produto 44'), 400);
    expect(find.text('Produto 44'), findsOneWidget);
  });

  testWidgets('fiche produit → page boutique : avis, WhatsApp et seulement ses produits', (tester) async {
    phone(tester);
    final repo = DemoRepository();
    final state = AppState(repo);
    await tester.pumpWidget(KumpraApp(state: state));
    await tester.pumpAndSettle();
    final spark = (await repo.products()).firstWhere((p) => p.slug == 'tecno-spark-20');
    Navigator.of(tester.element(find.text('Início'))).push(MaterialPageRoute<void>(builder: (_) => ProductScreen(product: spark, categoryName: 'Telemóveis', categoryKey: 'phone')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('open_shop')));
    await tester.tap(find.byKey(const Key('open_shop')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('shop_header')), findsOneWidget);
    expect(find.textContaining('4,6 (38'), findsOneWidget);
    expect(find.byKey(const Key('shop_whatsapp')), findsOneWidget);
    expect(find.text('Samsung Galaxy A15 · 128 GB'), findsOneWidget);
    expect(find.text('Capa silicone + película'), findsOneWidget);
    expect(find.text('Vestido pano di pinti'), findsNothing, reason: 'produit d\'une autre boutique');
    expect(find.byKey(const Key('load_more')), findsNothing);
  });
}
