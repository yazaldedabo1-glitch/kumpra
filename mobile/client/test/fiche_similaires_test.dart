import 'package:flutter_test/flutter_test.dart';
import 'package:kumpra_client/data/demo_repository.dart';
import 'package:kumpra_client/main.dart';
import 'package:kumpra_client/screens/product_screen.dart';
import 'package:kumpra_client/state/app_state.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('fiche produit : produits semelhantes (même catégorie, sans lui-même) et mais da loja', (tester) async {
    tester.view.physicalSize = const Size(420, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = DemoRepository();
    final state = AppState(repo);
    await tester.pumpWidget(KumpraApp(state: state));
    await tester.pumpAndSettle();
    final vestido = (await repo.products()).firstWhere((p) => p.slug == 'vestido-pano-di-pinti');
    Navigator.of(tester.element(find.text('Início'))).push(MaterialPageRoute<void>(builder: (_) => ProductScreen(product: vestido, categoryName: 'Moda', categoryKey: 'fashion')));
    await tester.pumpAndSettle();

    final similar = find.byKey(const Key('similar_products'));
    await tester.scrollUntilVisible(similar, 300, scrollable: find.byType(Scrollable).first);
    expect(find.descendant(of: similar, matching: find.text('Camisa wax homem')), findsOneWidget);
    expect(find.descendant(of: similar, matching: find.text('Vestido pano di pinti')), findsNothing);
    expect(find.descendant(of: similar, matching: find.text('Tecno Spark 20')), findsNothing, reason: 'autre catégorie');

    final shop = find.byKey(const Key('same_shop_products'));
    expect(shop, findsOneWidget);
    expect(find.text('Mais de Mindjer Moda'), findsOneWidget);

    // « + » depuis la fiche : ajout direct (une seule variante en stock pour les sandálias)
    await tester.tap(find.descendant(of: shop, matching: find.byKey(const Key('quick_add_6'))));
    await tester.pumpAndSettle();
    expect(state.cart.single.product.id, 6);
  });
}
