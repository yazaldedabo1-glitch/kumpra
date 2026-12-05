import 'package:flutter_test/flutter_test.dart';
import 'package:kumpra_livreur/data/demo_repository.dart';
import 'package:kumpra_livreur/main.dart';
import 'package:kumpra_livreur/models.dart';
import 'package:kumpra_livreur/state/app_state.dart';
import 'package:material_ui/material_ui.dart';

AppState demoState() => AppState(DemoRepository(latency: Duration.zero), demo: true);

/// Écran de téléphone haut pour que toute la fiche tienne sans défiler.
void tallPhone(WidgetTester tester) {
  tester.view.physicalSize = const Size(400, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> signIn(WidgetTester tester, AppState state) async {
  tallPhone(tester);
  await tester.pumpWidget(CourierApp(state: state));
  await tester.enterText(find.byKey(const Key('phone')), DemoRepository.demoPhone);
  await tester.tap(find.text('Receber código'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const Key('code')), DemoRepository.demoCode);
  await tester.tap(find.text('Entrar'));
  await tester.pumpAndSettle();
}

void main() {
  test('normalise les numéros comme le backend', () {
    expect(normalizePhone('955 12 34 56'), '+245955123456');
    expect(normalizePhone('00245 955-123-456'), '+245955123456');
    expect(normalizePhone('+245955123456'), '+245955123456');
    expect(normalizePhone('12345'), isNull);
    expect(normalizePhone('245855123456'), isNull);
  });

  test('lit le JSON de DeliveryResource', () {
    final d = Delivery.fromJson({
      'id': 7,
      'status': 'picked_up',
      'order_reference': 'KMP-ABC',
      'cash_to_collect': 12500,
      'cash_collected': null,
      'cash_reconciled_at': null,
      'customer': {'name': null, 'phone': '+245955000000'},
      'destination': {'neighborhood': 'Bandim', 'landmark': 'Mercado', 'latitude': 11.86, 'longitude': -15.6, 'maps_url': 'https://maps'},
      'pickups': [
        {
          'shop': 'Loja',
          'phone': null,
          'neighborhood': null,
          'items': [
            {'product_name': 'Telemóvel', 'variant_attributes': {'cor': 'Preto'}, 'quantity': 2, 'status': 'ready'},
            {'product_name': 'Capa', 'variant_attributes': null, 'quantity': 1, 'status': 'ready'},
          ],
        },
      ],
      'notes': null,
      'failure_reason': null,
      'assigned_at': '2026-12-05T08:30:00.000000Z',
    });
    expect(d.status, DeliveryStatus.pickedUp);
    expect(d.status.active, isTrue);
    expect(d.itemCount, 3);
    expect(d.pickups.single.items.first.attributes, 'Preto');
    expect(d.customerName, isNull);
    expect(d.assignedAt, isNotNull);
  });

  testWidgets('refuse un mauvais code', (tester) async {
    await tester.pumpWidget(CourierApp(state: demoState()));
    await tester.enterText(find.byKey(const Key('phone')), '955000201');
    await tester.tap(find.text('Receber código'));
    await tester.pumpAndSettle();
    expect(find.textContaining('enviado por WhatsApp'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('code')), '000000');
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();
    expect(find.text('Código errado.'), findsOneWidget);
  });

  testWidgets('connexion puis liste des courses du jour', (tester) async {
    final state = demoState();
    await signIn(tester, state);
    expect(state.signedIn, isTrue);
    expect(find.text('KMP-24F7Q2'), findsOneWidget);
    expect(find.text('Bairro de Ajuda'), findsOneWidget);
    expect(state.active.length, 3);
    expect(state.cashToCollectToday, 142500);
  });

  testWidgets('récupère, livre avec le cash et le retrouve en caisse', (tester) async {
    final state = demoState();
    await signIn(tester, state);

    await tester.tap(find.text('KMP-24F7Q2'));
    await tester.pumpAndSettle();
    expect(find.text('Perto da mesquita, portão azul'), findsOneWidget);
    expect(find.text('Loja Djassi'), findsOneWidget);

    await tester.tap(find.byKey(const Key('pickup')));
    await tester.pumpAndSettle();
    expect(state.find(1)!.status, DeliveryStatus.pickedUp);

    await tester.tap(find.byKey(const Key('deliver')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('cash')), '95000');
    await tester.pump();
    expect(find.textContaining('diferente'), findsOneWidget);
    await tester.tap(find.byKey(const Key('confirm_deliver')));
    await tester.pumpAndSettle();

    final d = state.find(1)!;
    expect(d.status, DeliveryStatus.delivered);
    expect(d.cashCollected, 95000);
    expect(state.active.any((x) => x.id == 1), isFalse);
    // 18 000 déjà encaissés hier + 95 000
    expect(state.cash.cashInHand, 113000);
  });

  testWidgets('échec avec motif libre', (tester) async {
    final state = demoState();
    await signIn(tester, state);

    await tester.tap(find.text('KMP-7LM8R5'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('fail')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('r_other')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('other_reason')), 'Mercado fechado');
    await tester.pump();
    await tester.tap(find.byKey(const Key('confirm_fail')));
    await tester.pumpAndSettle();

    expect(state.find(3)!.status, DeliveryStatus.failed);
    expect(state.find(3)!.failureReason, 'Mercado fechado');
  });
}
