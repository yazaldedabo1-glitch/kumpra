import 'package:flutter_test/flutter_test.dart';
import 'package:kumpra_client/data/demo_repository.dart';
import 'package:kumpra_client/main.dart';
import 'package:kumpra_client/models.dart';
import 'package:kumpra_client/screens/categories_screen.dart';
import 'package:kumpra_client/state/app_state.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test("tri et filtres : paramètres de l'API et même règle sur le téléphone", () async {
    expect(const ProductFilter().queryParams, isEmpty);
    expect(const ProductFilter(sort: ProductSort.priceAsc, minPrice: 1000, maxPrice: 50000, inStockOnly: true).queryParams,
        ['sort=price_asc', 'min_price=1000', 'max_price=50000', 'in_stock=1']);

    final repo = DemoRepository();
    final phones = await repo.products(categoryId: 1, filter: const ProductFilter(sort: ProductSort.priceAsc));
    expect(phones.map((p) => p.slug), ['capa-silicone', 'tecno-spark-20', 'samsung-galaxy-a15']);

    final cheap = await repo.products(categoryId: 1, filter: const ProductFilter(maxPrice: 80000));
    expect(cheap.map((p) => p.slug), unorderedEquals(['capa-silicone', 'tecno-spark-20']));

    // sandálias : pointure 42 épuisée, 40 en stock → gardées ; prix d'une variante dans la fourchette suffit
    final inStock = await repo.products(categoryId: 2, filter: const ProductFilter(inStockOnly: true, minPrice: 7500, maxPrice: 7500));
    expect(inStock.map((p) => p.slug), ['sandalias-couro']);
  });

  testWidgets('catégorie : trier par prix puis filtrer par prix maximum', (tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = AppState(DemoRepository());
    await tester.pumpWidget(KumpraApp(state: state));
    await tester.pumpAndSettle();
    final phones = (await state.repository.categories()).firstWhere((c) => c.id == 1);
    Navigator.of(tester.element(find.text('Início'))).push(MaterialPageRoute<void>(builder: (_) => CategoryProductsScreen(category: phones)));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('sort')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sort_price_asc')));
    await tester.pumpAndSettle();
    final capa = tester.getTopLeft(find.text('Capa silicone + película'));
    final samsung = tester.getTopLeft(find.text('Samsung Galaxy A15 · 128 GB'));
    expect(capa.dy < samsung.dy || (capa.dy == samsung.dy && capa.dx < samsung.dx), isTrue);
    expect(find.text('Preço mais baixo'), findsOneWidget);

    await tester.tap(find.byKey(const Key('filters')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('price_max')), '10000');
    await tester.tap(find.byKey(const Key('filters_apply')));
    await tester.pumpAndSettle();
    expect(find.text('Capa silicone + película'), findsOneWidget);
    expect(find.text('Samsung Galaxy A15 · 128 GB'), findsNothing);

    // prix minimum trop haut : message « aucun produit »
    await tester.tap(find.byKey(const Key('filters')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('price_min')), '500000');
    await tester.enterText(find.byKey(const Key('price_max')), '');
    await tester.tap(find.byKey(const Key('filters_apply')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('no_results')), findsOneWidget);

    await tester.tap(find.byKey(const Key('filters')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('filters_clear')));
    await tester.pumpAndSettle();
    expect(find.text('Samsung Galaxy A15 · 128 GB'), findsOneWidget);
  });
}
