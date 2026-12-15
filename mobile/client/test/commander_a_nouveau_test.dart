import 'package:flutter_test/flutter_test.dart';
import 'package:kumpra_client/data/demo_repository.dart';
import 'package:kumpra_client/main.dart';
import 'package:kumpra_client/models.dart';
import 'package:kumpra_client/screens/order_screen.dart';
import 'package:kumpra_client/state/app_state.dart';
import 'package:material_ui/material_ui.dart';

const _address = DeliveryAddress(neighborhood: 'Pluba', landmark: 'Perto da escola', phone: '+245955123456', latitude: 11.87, longitude: -15.59, hasWhatsapp: true);

void main() {
  test('commander à nouveau : articles remis au panier au prix et au stock du jour', () async {
    final repo = DemoRepository();
    final state = AppState(repo);
    final products = await repo.products();
    final spark = products.firstWhere((p) => p.slug == 'tecno-spark-20');
    final creme = products.firstWhere((p) => p.slug == 'creme-karite');
    state
      ..add(spark, spark.variants.first)
      ..add(creme, creme.variants.first)
      ..add(creme, creme.variants.first)
      ..setAddress(_address);
    final order = await state.placeOrder();
    expect(state.cart, isEmpty);

    // un article retiré depuis : compté comme indisponible, le reste est ajouté
    final withRemoved = order.copyWith(items: [...order.items, const OrderLine(id: 999, name: 'Antigo', quantity: 1)]);
    final result = await state.reorder(withRemoved);
    expect(result, (added: 3, missing: 1));
    expect(state.cartCount, 3);
    expect(state.cart.map((l) => l.product.slug), ['tecno-spark-20', 'creme-karite']);
    expect(state.cartByShop.length, 2);

    // garde le lien produit dans « Mes commandes » hors ligne
    final stored = storedOrderFromJson(Map<String, dynamic>.from(storedOrderToJson(order)));
    expect(stored.items.first.productSlug, 'tecno-spark-20');
    expect(stored.items.first.variantId, spark.variants.first.id);
  });

  testWidgets('commande livrée : « Comprar de novo » remplit le panier et ouvre Carrinho', (tester) async {
    tester.view.physicalSize = const Size(420, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = DemoRepository();
    final state = AppState(repo);
    final spark = (await repo.products()).firstWhere((p) => p.slug == 'tecno-spark-20');
    state
      ..add(spark, spark.variants.first)
      ..setAddress(_address);
    final order = await tester.runAsync(() => state.placeOrder());
    await tester.pumpWidget(KumpraApp(state: state));
    await tester.pumpAndSettle();

    Navigator.of(tester.element(find.text('Início'))).push(MaterialPageRoute<void>(builder: (_) => OrderScreen(reference: order!.reference)));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('order_again')), findsNothing, reason: 'pas avant la fin de la commande');
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byKey(const Key('order_refresh')));
      await tester.pumpAndSettle();
    }

    await tester.tap(find.byKey(const Key('order_again')));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
    await tester.pumpAndSettle();

    expect(state.cartCount, 1);
    expect(find.byType(OrderScreen), findsNothing);
    expect(tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex, 2);
    expect(find.byKey(const Key('order_again_notice')), findsOneWidget);
  });
}
