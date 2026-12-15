import 'package:flutter_test/flutter_test.dart';
import 'package:kumpra_client/data/demo_repository.dart';
import 'package:kumpra_client/main.dart';
import 'package:kumpra_client/models.dart';
import 'package:kumpra_client/screens/cart_screen.dart';
import 'package:kumpra_client/theme.dart';
import 'package:kumpra_client/state/app_state.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late AppState state;
  late List<Product> products;

  Future<void> openCart(WidgetTester tester, void Function() fill) async {
    tester.view.physicalSize = const Size(420, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = DemoRepository();
    state = AppState(repo);
    await tester.pumpWidget(KumpraApp(state: state));
    await tester.pumpAndSettle();
    products = await repo.products();
    fill();
    Navigator.of(tester.element(find.text('Início'))).push(MaterialPageRoute<void>(builder: (_) => CartScreen(onBrowse: () {})));
    await tester.pumpAndSettle();
  }

  Product byId(int id) => products.firstWhere((p) => p.id == id);

  testWidgets('ligne : prix barré, réduction, stock bas ; résumé : économie ; total dans le bouton', (tester) async {
    await openCart(tester, () {
      final spark = byId(2); // 72 000 au lieu de 80 000
      state.add(spark, spark.variants.first);
      state.add(spark, spark.variants.first);
      final galaxy = byId(1); // Azul : 2 en stock
      state.add(galaxy, galaxy.variants[1]);
    });

    expect(find.text('-10 %'), findsOneWidget);
    expect(find.text(fcfaTest(80000)), findsOneWidget);
    expect(find.byKey(const Key('line_stock_12')), findsOneWidget);
    expect(find.text('Só restam 2'), findsOneWidget);
    expect(find.byKey(const Key('line_stock_21')), findsNothing, reason: '6 en stock : pas d\'alerte');
    expect(find.descendant(of: find.byKey(const Key('cart_savings')), matching: find.text('- ${fcfaTest(16000)}')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('cart_continue')), matching: find.textContaining(fcfaTest(state.total))), findsOneWidget);
  });

  testWidgets('favoris et vus récemment sous le panier, sans les articles déjà dedans ; « + » ajoute', (tester) async {
    await openCart(tester, () {
      state.toggleFavorite(byId(7));
      state.toggleFavorite(byId(2));
      state.addRecent(byId(9));
      state.add(byId(2), byId(2).variants.first);
    });

    expect(find.byKey(const Key('cart_favorites')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('cart_favorites')), matching: find.text('Creme corporal karité')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('cart_favorites')), matching: find.text('Tecno Spark 20')), findsNothing);
    expect(find.byKey(const Key('cart_recent')), findsOneWidget);

    await tester.tap(find.byKey(const Key('quick_add_7')));
    await tester.pumpAndSettle();
    expect(state.cart.map((l) => l.product.id), containsAll([2, 7]));
  });

  testWidgets('panier vide : les favoris restent proposés', (tester) async {
    await openCart(tester, () => state.toggleFavorite(byId(8)));
    expect(find.text('O seu carrinho está vazio.'), findsOneWidget);
    expect(find.byKey(const Key('cart_favorites')), findsOneWidget);
  });
}

String fcfaTest(int v) => fcfa(v);
