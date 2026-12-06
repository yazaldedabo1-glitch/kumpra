import 'package:flutter_test/flutter_test.dart';
import 'package:kumpra_client/data/api_repository.dart';
import 'package:kumpra_client/data/demo_repository.dart';
import 'package:kumpra_client/models.dart';
import 'package:kumpra_client/screens/order_screen.dart';
import 'package:kumpra_client/screens/product_screen.dart';
import 'package:kumpra_client/state/app_state.dart';
import 'package:kumpra_client/theme.dart';
import 'package:material_ui/material_ui.dart';

const _address = DeliveryAddress(neighborhood: 'Pluba', landmark: 'Perto da escola', phone: '+245955123456', latitude: 11.87, longitude: -15.59, hasWhatsapp: true);

Future<void> _pump(WidgetTester tester, AppState state, Widget home) async {
  tester.view.physicalSize = const Size(420, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(AppScope(state: state, child: MaterialApp(theme: kumpraTheme(), home: home)));
  await tester.pumpAndSettle();
}

void main() {
  test('lit les articles et la note donnée dans une commande de l\'API', () {
    final o = orderFromJson({
      'reference': 'KP-T1',
      'status': 'delivered',
      'payment_method': 'cash_on_delivery',
      'total': 5500,
      'delivery_address': {'neighborhood': 'Pluba', 'landmark': 'Escola', 'latitude': 11.87, 'longitude': -15.59, 'phone': '+245955123456'},
      'shops': [
        {
          'shop': {'id': 3, 'name': 'Bonita Beleza'},
          'items': [
            {'id': 41, 'product_name': 'Creme corporal karité', 'attributes': {'tamanho': '250 ml'}, 'quantity': 1, 'review_rating': 4},
            {'id': 42, 'product_name': 'Sabão preto', 'attributes': [], 'quantity': 2, 'review_rating': null},
          ],
        },
      ],
    });
    expect(o.items.map((i) => i.id), [41, 42]);
    expect(o.items.first.reviewRating, 4);
    expect(o.items.first.label, '250 ml');
    expect(o.items.last.reviewRating, isNull);
  });

  testWidgets('fiche produit : note moyenne et avis', (tester) async {
    final repo = DemoRepository();
    final product = (await repo.products()).firstWhere((p) => p.slug == 'creme-karite');
    await _pump(tester, AppState(repo), ProductScreen(product: product, categoryName: 'Beleza', categoryKey: 'beauty'));
    expect(find.text('4,5 · 2 avaliações'), findsOneWidget);
    expect(find.text('Fatumata C.'), findsOneWidget);
    expect(find.text('Compra verificada'), findsNWidgets(2));
  });

  testWidgets('produit sans avis', (tester) async {
    final repo = DemoRepository();
    final product = (await repo.products()).firstWhere((p) => p.slug == 'camisa-wax');
    await _pump(tester, AppState(repo), ProductScreen(product: product, categoryName: 'Moda', categoryKey: 'fashion'));
    expect(find.text('Ainda sem avaliações'), findsNWidgets(2));
  });

  testWidgets('démo : la commande avance, puis le client note un article livré', (tester) async {
    final repo = DemoRepository();
    final state = AppState(repo);
    final products = await repo.products();
    final spark = products.firstWhere((p) => p.slug == 'tecno-spark-20');
    state
      ..add(spark, spark.variants.first)
      ..setAddress(_address);
    final order = await tester.runAsync(() => state.placeOrder());

    await _pump(tester, state, OrderScreen(reference: order!.reference));
    // ouverture = 1re actualisation : confirmée ; encore deux pour arriver à « livrée »
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byKey(const Key('order_refresh')));
      await tester.pumpAndSettle();
    }
    expect(state.orders.first.status, 'delivered');
    expect(find.text('Avalie a sua compra'), findsOneWidget);

    final itemId = spark.variants.first.id;
    await tester.tap(find.byKey(Key('rate_$itemId')));
    await tester.pumpAndSettle();
    final send = find.byKey(const Key('rate_send'));
    expect(tester.widget<FilledButton>(send).onPressed, isNull, reason: 'pas d\'envoi sans étoiles');
    await tester.tap(find.byKey(const Key('star_4')));
    await tester.enterText(find.byKey(const Key('rate_comment')), 'Bom telefone');
    await tester.pump();
    await tester.tap(send);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
    await tester.pumpAndSettle();

    expect(state.orders.first.items.single.reviewRating, 4);
    expect(find.byKey(Key('rated_$itemId')), findsOneWidget);
    expect(find.byKey(Key('rate_$itemId')), findsNothing);
  });
}
