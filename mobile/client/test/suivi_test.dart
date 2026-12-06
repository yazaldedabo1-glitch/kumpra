import 'package:flutter_test/flutter_test.dart';
import 'package:kumpra_client/data/api_repository.dart';
import 'package:kumpra_client/data/demo_repository.dart';
import 'package:kumpra_client/models.dart';
import 'package:kumpra_client/screens/account_screen.dart';
import 'package:kumpra_client/screens/order_screen.dart';
import 'package:kumpra_client/state/app_state.dart';
import 'package:kumpra_client/theme.dart';
import 'package:material_ui/material_ui.dart';

const _address = DeliveryAddress(neighborhood: 'Pluba', landmark: 'Perto da escola', phone: '+245955123456', latitude: 11.87, longitude: -15.59, hasWhatsapp: true);

Map<String, dynamic> _json(String status, {Map<String, dynamic>? delivery}) => {
      'reference': 'KMP-T1',
      'status': status,
      'payment_method': 'cash_on_delivery',
      'total': 14000,
      'delivery_address': {'neighborhood': 'Pluba', 'landmark': 'Escola', 'latitude': 11.87, 'longitude': -15.59, 'phone': '+245955123456'},
      'delivery': ?delivery,
    };

Future<void> _pump(WidgetTester tester, AppState state, Widget home) async {
  tester.view.physicalSize = const Size(420, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(AppScope(state: state, child: MaterialApp(theme: kumpraTheme(), home: home)));
  await tester.pumpAndSettle();
}

void main() {
  test('lit le livreur en route renvoyé par l\'API', () {
    final o = orderFromJson(_json('out_for_delivery', delivery: {
      'status': 'picked_up',
      'courier': {'name': 'Braima Djaló', 'phone': '+245955000201'},
    }));
    expect(o.courier?.name, 'Braima Djaló');
    expect(o.courier?.phone, '+245955000201');
    expect(orderFromJson(_json('delivered', delivery: {'status': 'delivered'})).courier, isNull);
    expect(orderFromJson(_json('pending')).courier, isNull);
  });

  test('étapes du suivi', () {
    expect(OrderScreenSteps.of('pending'), 0);
    expect(OrderScreenSteps.of('preparing'), 1);
    expect(OrderScreenSteps.of('out_for_delivery'), 2);
    expect(OrderScreenSteps.of('delivered'), 3);
  });

  testWidgets('en route : étape courante et livreur à appeler', (tester) async {
    final state = AppState(DemoRepository());
    state.orders.add(const PlacedOrder(
      reference: 'KMP-T1',
      total: 14000,
      address: _address,
      method: PaymentMethod.cashOnDelivery,
      shops: 2,
      status: 'out_for_delivery',
      courier: (name: 'Braima Djaló', phone: '+245955000201'),
    ));
    await _pump(tester, state, const AccountScreen());
    await tester.tap(find.byKey(const Key('order_KMP-T1')));
    await tester.pumpAndSettle();

    expect(find.text('Encomenda KMP-T1'), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(const Key('track_current'))).data, 'A caminho');
    expect(find.byKey(const Key('courier_card')), findsOneWidget);
    expect(find.text('Braima Djaló'), findsOneWidget);
    expect(find.text('+245 955 00 02 01'), findsOneWidget);
  });

  testWidgets('annulée : motif affiché, pas d\'étapes', (tester) async {
    final state = AppState(DemoRepository());
    state.orders.add(const PlacedOrder(
      reference: 'KMP-T2',
      total: 14000,
      address: _address,
      method: PaymentMethod.cashOnDelivery,
      shops: 1,
      status: 'cancelled',
      cancellationReason: 'Rutura de stock',
    ));
    await _pump(tester, state, const OrderScreen(reference: 'KMP-T2'));
    expect(find.byKey(const Key('track_cancelled')), findsOneWidget);
    expect(find.text('Rutura de stock'), findsOneWidget);
    expect(find.byKey(const Key('track_current')), findsNothing);
  });
}
