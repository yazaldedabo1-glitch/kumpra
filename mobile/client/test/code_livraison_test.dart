import 'package:flutter_test/flutter_test.dart';
import 'package:kumpra_client/data/api_repository.dart';
import 'package:kumpra_client/data/demo_repository.dart';
import 'package:kumpra_client/models.dart';
import 'package:kumpra_client/screens/order_screen.dart';
import 'package:kumpra_client/state/app_state.dart';
import 'package:kumpra_client/theme.dart';
import 'package:material_ui/material_ui.dart';

const _address = DeliveryAddress(neighborhood: 'Pluba', landmark: 'Perto da escola', phone: '+245955123456', latitude: 11.87, longitude: -15.59, hasWhatsapp: true);

void main() {
  testWidgets('code de remise affiché pendant la course, plus après la livraison', (tester) async {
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
    await tester.pumpWidget(AppScope(state: state, child: MaterialApp(theme: kumpraTheme(), home: OrderScreen(reference: order!.reference))));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('delivery_code')), findsNothing, reason: 'confirmée, pas encore en route');

    await tester.tap(find.byKey(const Key('order_refresh')));
    await tester.pumpAndSettle();
    expect(state.orders.first.status, 'out_for_delivery');
    expect(find.descendant(of: find.byKey(const Key('delivery_code')), matching: find.text(DemoRepository.demoDeliveryCode)), findsOneWidget);
    expect(storedOrderFromJson(Map<String, dynamic>.from(storedOrderToJson(state.orders.first))).deliveryCode, DemoRepository.demoDeliveryCode);

    await tester.tap(find.byKey(const Key('order_refresh')));
    await tester.pumpAndSettle();
    expect(state.orders.first.status, 'delivered');
    expect(find.byKey(const Key('delivery_code')), findsNothing);
  });

  test("lit le code dans la réponse de l'API (OrderResource)", () {
    Map<String, dynamic> json(Map<String, dynamic> delivery) => {
          'reference': 'KP-ABC234',
          'status': 'out_for_delivery',
          'payment_method': 'cash_on_delivery',
          'total': 14000,
          'delivery_address': {'neighborhood': 'Pluba', 'landmark': 'Escola', 'latitude': 11.8, 'longitude': -15.6, 'phone': '+245955123456'},
          'shops': [],
          'delivery': delivery,
        };
    expect(orderFromJson(json({'status': 'picked_up', 'code': '0427'})).deliveryCode, '0427');
    expect(orderFromJson(json({'status': 'delivered', 'code_confirmed': true})).deliveryCode, isNull);
  });
}
