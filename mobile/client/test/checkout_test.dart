import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kumpra_client/data/api_repository.dart';
import 'package:kumpra_client/data/demo_repository.dart';
import 'package:kumpra_client/models.dart';
import 'package:kumpra_client/screens/payment_screen.dart';
import 'package:kumpra_client/state/app_state.dart';
import 'package:kumpra_client/theme.dart';
import 'package:material_ui/material_ui.dart';

const _address = DeliveryAddress(neighborhood: 'Bandim', landmark: 'Perto da mesquita', phone: '955123456', latitude: 11.86, longitude: -15.6, hasWhatsapp: true);

Map<String, dynamic> _orderJson(String ref) => {
      'reference': ref,
      'status': 'pending',
      'payment_method': 'cash_on_delivery',
      'total': 96000,
      'delivery_address': {'neighborhood': 'Bandim', 'landmark': 'Perto da mesquita', 'latitude': 11.86, 'longitude': -15.6, 'phone': '+245955123456'},
      'shops': [
        {'shop': {'id': 1, 'name': 'Loja Djassi'}, 'items': []},
      ],
    };

/// Petit faux serveur : journalise les appels et répond comme l'API.
class _FakeApi {
  final calls = <String>[];
  final bodies = <String, dynamic>{};
  final headers = <String, Map<String, String>>{};
  int failOrders = 0;

  late final client = MockClient((request) async {
    final key = '${request.method} ${request.url.path.replaceFirst('/api/v1', '')}';
    calls.add(key);
    headers[key] = request.headers;
    if (request.body.isNotEmpty) bodies[key] = jsonDecode(request.body);
    http.Response json(Object data, [int status = 200]) =>
        http.Response(jsonEncode(data), status, headers: {'content-type': 'application/json; charset=utf-8'});

    return switch (key) {
      'POST /auth/otp/request' => json({'channel': 'sms'}, 202),
      'POST /auth/otp/verify' => (jsonDecode(request.body)['code'] == '111111')
          ? json({'token': 'tok', 'user': {'phone': '+245955123456', 'name': 'Aissatu', 'role': 'customer'}})
          : json({'message': 'Código inválido.', 'errors': {'code': ['Código inválido.']}}, 422),
      'DELETE /cart' => json({'data': {}}),
      'POST /cart/items' => json({'data': {}}),
      'POST /addresses' => json({'data': {'id': 42}}, 201),
      'POST /orders' => failOrders-- > 0 ? throw http.ClientException('coupé') : json({'data': _orderJson('KMP-ABC123')}, 201),
      'GET /orders' => json({'data': [_orderJson('KMP-OLD001')]}),
      _ => json({'message': 'not found'}, 404),
    };
  });
}

void main() {
  test("commande via l'API : panier, adresse, commande avec jeton et clé d'idempotence", () async {
    final api = _FakeApi();
    final repo = ApiRepository('https://api.test', client: api.client);
    final products = await DemoRepository().products();
    final line = CartLine(product: products.first, variant: products.first.variants.first, quantity: 1);

    await expectLater(repo.verifyCode('+245955123456', '000000'), throwsA(isA<ApiFailure>().having((e) => e.message, 'message', 'Código inválido.')));
    final user = await repo.verifyCode('+245955123456', '111111', name: 'Aissatu');
    expect(user.name, 'Aissatu');

    final order = await repo.placeOrder([line], _address, PaymentMethod.cashOnDelivery, 1000, idempotencyKey: 'k1');
    expect(order.reference, 'KMP-ABC123');
    expect(api.calls, ['POST /auth/otp/verify', 'POST /auth/otp/verify', 'DELETE /cart', 'POST /cart/items', 'POST /addresses', 'POST /orders']);
    expect(api.bodies['POST /cart/items'], {'variant_id': line.variant.id, 'quantity': 1});
    expect(api.bodies['POST /addresses']['whatsapp'], '955123456');
    expect(api.bodies['POST /orders'], {'address_id': 42, 'payment_method': 'cash_on_delivery'});
    expect(api.headers['POST /orders']!['Authorization'], 'Bearer tok');
    expect(api.headers['POST /orders']!['Idempotency-Key'], 'k1');

    // deuxième commande à la même adresse : pas de nouvelle adresse
    api.calls.clear();
    await repo.placeOrder([line], _address, PaymentMethod.cashOnDelivery, 1000, idempotencyKey: 'k2');
    expect(api.calls.contains('POST /addresses'), isFalse);

    final orders = await repo.orders();
    expect(orders.single.reference, 'KMP-OLD001');
  });

  test('un nouvel essai après une coupure réutilise la même clé (pas de doublon)', () async {
    final api = _FakeApi()..failOrders = 1;
    final repo = ApiRepository('https://api.test', client: api.client);
    final state = AppState(repo);
    final products = await DemoRepository().products();
    state.add(products.first, products.first.variants.first);
    state.setAddress(_address);
    await state.signIn('+245955123456', '111111');

    await expectLater(state.placeOrder(), throwsA(isA<ApiFailure>().having((e) => e.message, 'message', 'network')));
    final firstKey = api.headers['POST /orders']!['Idempotency-Key'];
    expect(state.cart, isNotEmpty);

    final order = await state.placeOrder();
    expect(api.headers['POST /orders']!['Idempotency-Key'], firstKey);
    expect(order.reference, 'KMP-ABC123');
    expect(state.cart, isEmpty);
    expect(state.orders.first.reference, 'KMP-ABC123');
  });

  testWidgets('connexion demandée avant de confirmer la commande (démo)', (tester) async {
    tester.view.physicalSize = const Size(420, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final state = AppState(DemoRepository());
    final products = await state.repository.products();
    state.add(products.first, products.first.variants.first);
    state.setAddress(_address);

    await tester.pumpWidget(AppScope(state: state, child: MaterialApp(theme: kumpraTheme(), home: const PaymentScreen())));
    await tester.tap(find.textContaining('Confirmar encomenda'));
    await tester.pumpAndSettle();

    // le numéro de livraison est prérempli ; ici, connexion par code SMS (secours)
    expect(find.text('955 12 34 56'), findsOneWidget);
    await tester.tap(find.byKey(const Key('login_use_code')));
    await tester.pumpAndSettle();
    expect(find.text('955 12 34 56'), findsOneWidget);
    await tester.tap(find.text('Receber código'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('login_code')), '123456');
    await tester.enterText(find.byKey(const Key('login_name')), 'Aissatu');
    await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
    await tester.pumpAndSettle();

    expect(state.user?.name, 'Aissatu');
    expect(find.text('Encomenda registada!'), findsOneWidget);
    expect(state.orders, hasLength(1));
    expect(state.cart, isEmpty);
  });

  test('lit le statut du paiement Orange Money', () {
    Map<String, dynamic> om(String status, String? url) => {
          ..._orderJson('KMP-OM1'),
          'payment_method': 'orange_money',
          'payment': {'status': status, 'amount': 96000, 'payment_url': url},
        };
    final pending = orderFromJson(om('pending', 'https://pay.example/x'));
    expect(pending.awaitingPayment, isTrue);
    expect(pending.paymentUrl, 'https://pay.example/x');
    expect(orderFromJson(om('paid', null)).paymentState, PaymentState.paid);
    expect(orderFromJson(om('failed', null)).paymentState, PaymentState.failed);
    expect(orderFromJson(_orderJson('KMP-C')).paymentState, isNull);
  });

  testWidgets('Orange Money (démo) : payer sur la page simulée puis voir la commande payée', (tester) async {
    tester.view.physicalSize = const Size(420, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final state = AppState(DemoRepository());
    final products = await state.repository.products();
    state.add(products.first, products.first.variants.first);
    state.setAddress(_address);
    state.setMethod(PaymentMethod.orangeMoney);
    await tester.runAsync(() => state.signIn('955123456', '123456'));

    await tester.pumpWidget(AppScope(state: state, child: MaterialApp(theme: kumpraTheme(), home: const PaymentScreen())));
    await tester.tap(find.textContaining('Confirmar encomenda'));
    await tester.pumpAndSettle();
    expect(find.text('Falta pagar com Orange Money'), findsOneWidget);

    await tester.tap(find.byKey(const Key('pay_orange')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('om_pay')));
    await tester.pumpAndSettle();

    expect(find.text('Encomenda registada!'), findsOneWidget);
    expect(find.text('Pago com Orange Money'), findsOneWidget);
    expect(state.orders.first.paymentState, PaymentState.paid);
  });

  test("attributs vides renvoyés en liste par l'API (PHP)", () {
    expect(attributesLabel([]), '');
    expect(attributesLabel(null), '');
    expect(attributesLabel({'cor': 'Preto', 'memória': '128 GB'}), 'Preto · 128 GB');
  });
}
