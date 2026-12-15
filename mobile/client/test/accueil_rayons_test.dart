import 'package:flutter_test/flutter_test.dart';
import 'package:kumpra_client/data/demo_repository.dart';
import 'package:kumpra_client/main.dart';
import 'package:kumpra_client/models.dart';
import 'package:kumpra_client/state/app_state.dart';
import 'package:kumpra_client/widgets/common.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<void> scrollTo(WidgetTester tester, Finder f) async {
    for (var i = 0; i < 40 && f.hitTestable().evaluate().isEmpty; i++) {
      await tester.drag(find.byKey(const Key('home_list')), const Offset(0, -250));
      await tester.pumpAndSettle();
    }
    expect(f.hitTestable(), findsWidgets);
  }

  testWidgets('rayon Promoções avec badge de réduction ; « + » ajoute sans ouvrir la fiche', (tester) async {
    phone(tester);
    final state = AppState(DemoRepository());
    await tester.pumpWidget(KumpraApp(state: state));
    await tester.pumpAndSettle();

    await scrollTo(tester, find.byKey(const Key('row_promos')));
    expect(find.byKey(const Key('discount_2')), findsWidgets); // Tecno Spark 20 : 72 000 au lieu de 80 000
    expect(find.text('-10 %'), findsWidgets);

    // une seule variante : ajout direct, le « + » montre la quantité
    await tester.tap(find.byKey(const Key('quick_add_2')).first);
    await tester.pumpAndSettle();
    expect(state.cart.single.variant.id, 21);
    expect(find.text('Adicionado ao carrinho'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('quick_add_2')).first, matching: find.text('1')), findsOneWidget);
  });

  testWidgets('« + » sur un produit à plusieurs modèles : choix du modèle', (tester) async {
    phone(tester);
    final state = AppState(DemoRepository());
    await tester.pumpWidget(KumpraApp(state: state));
    await tester.pumpAndSettle();

    await scrollTo(tester, find.byKey(const Key('quick_add_4'))); // vestido : S, M, L
    await tester.tap(find.byKey(const Key('quick_add_4')).hitTestable().first);
    await tester.pumpAndSettle();
    expect(find.text('Escolha o modelo'), findsOneWidget);
    expect(find.text('Só restam 2'), findsOneWidget); // taille L
    await tester.tap(find.byKey(const Key('quick_variant_42')));
    await tester.pumpAndSettle();
    expect(state.cart.single.variant.label, 'M');
  });

  testWidgets('dernière recherche et produits vus reviennent sur l\'accueil', (tester) async {
    phone(tester);
    final repo = DemoRepository();
    final state = AppState(repo);
    state.addRecent((await repo.products()).firstWhere((p) => p.id == 9));
    await tester.pumpWidget(KumpraApp(state: state));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('search')), 'creme');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(state.lastSearch, 'creme');
    await tester.tap(find.byKey(const Key('search_clear')));
    await tester.pumpAndSettle();

    await scrollTo(tester, find.byKey(const Key('row_recent')));
    expect(find.byKey(const Key('row_recent')), findsOneWidget);
    await scrollTo(tester, find.byKey(const Key('row_last_search')));
    expect(find.text('« creme »'), findsOneWidget);
  });

  testWidgets('grille « Para si » chargée en défilant, puis bouton ↑', (tester) async {
    phone(tester);
    final repo = DemoRepository()..pageSize = 4;
    await tester.pumpWidget(KumpraApp(state: AppState(repo)));
    await tester.pumpAndSettle();

    await scrollTo(tester, find.byKey(const Key('row_for_you')));
    // les 10 produits de démo finissent par être tous dans la grille (pages de 4)
    for (var i = 0; i < 6; i++) {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -1500));
      await tester.pumpAndSettle();
    }
    expect(find.byKey(const Key('back_to_top')), findsOneWidget);
    await tester.tap(find.byKey(const Key('back_to_top')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('back_to_top')), findsNothing);
    expect(find.byKey(const Key('search')), findsOneWidget);
  });

  test('réduction : la plus forte parmi les variantes, arrondie', () async {
    final shop = (await DemoRepository().products()).first.shop;
    Product p(List<Variant> v) => Product(id: 1, slug: 'x', name: 'x', description: '', categoryId: 1, shop: shop, variants: v, photos: 0);
    expect(ProductCard.discountPercent(p(const [Variant(id: 1, label: 'a', price: 72000, compareAtPrice: 80000, stock: 1)])), 10);
    expect(ProductCard.discountPercent(p(const [Variant(id: 1, label: 'a', price: 5000, stock: 1), Variant(id: 2, label: 'b', price: 6000, compareAtPrice: 10000, stock: 1)])), 40);
    expect(ProductCard.discountPercent(p(const [Variant(id: 1, label: 'a', price: 5000, stock: 1)])), isNull);
    expect(ProductCard.discountPercent(p(const [Variant(id: 1, label: 'a', price: 5000, compareAtPrice: 4000, stock: 1)])), isNull);
  });
}
