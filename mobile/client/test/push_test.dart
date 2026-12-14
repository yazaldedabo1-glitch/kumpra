// Notifications push : enregistrement du téléphone, notification reçue ou touchée.
import 'package:flutter_test/flutter_test.dart';
import 'package:kumpra_client/data/demo_repository.dart';
import 'package:kumpra_client/main.dart';
import 'package:kumpra_client/models.dart';
import 'package:kumpra_client/push/push_service.dart';
import 'package:kumpra_client/screens/order_screen.dart';
import 'package:kumpra_client/screens/product_screen.dart';
import 'package:kumpra_client/state/app_state.dart';
import 'package:material_ui/material_ui.dart';

const _address = DeliveryAddress(neighborhood: 'Pluba', landmark: 'Perto da escola', phone: '+245955123456', latitude: 11.87, longitude: -15.59, hasWhatsapp: true);

void main() {
  test('le téléphone est enregistré à la connexion et oublié à la déconnexion', () async {
    final repo = DemoRepository();
    final push = FakePush('fcm-1');
    final state = AppState(repo, push: push);

    await state.registerDevice();
    expect(repo.devices, isEmpty, reason: 'pas connecté : rien à enregistrer');

    await state.signIn('955123456', DemoRepository.demoCode, name: 'Aissatu');
    await Future<void>.delayed(Duration.zero);
    expect(repo.devices, ['fcm-1']);

    push.refresh('fcm-2');
    await Future<void>.delayed(Duration.zero);
    expect(repo.devices, ['fcm-1', 'fcm-2']);

    await state.signOut();
    expect(repo.devices, ['fcm-1'], reason: 'le dernier jeton est envoyé avec la déconnexion');
  });

  test('sans Firebase : aucune erreur, aucun enregistrement', () async {
    final repo = DemoRepository();
    final state = AppState(repo);
    await state.signIn('955123456', DemoRepository.demoCode, name: 'Aissatu');
    await state.registerDevice();
    expect(repo.devices, isEmpty);
  });

  testWidgets('notification touchée : la commande s\'ouvre ; reçue : bandeau', (tester) async {
    tester.view.physicalSize = const Size(420, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = DemoRepository();
    final push = FakePush();
    final state = AppState(repo, push: push);
    late PlacedOrder order;
    await tester.runAsync(() async {
      await state.signIn('955123456', DemoRepository.demoCode, name: 'Aissatu');
      final cream = (await repo.products()).firstWhere((p) => p.slug == 'creme-karite');
      order = await repo.placeOrder([CartLine(product: cream, variant: cream.variants.first, quantity: 1)], _address, PaymentMethod.cashOnDelivery, 1000,
          idempotencyKey: 'k');
    });
    await tester.pumpWidget(KumpraApp(state: state));
    await tester.pumpAndSettle();

    push.receive(const PushMessage(reference: 'KP-X', body: 'A sua encomenda foi confirmada.'));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('A sua encomenda foi confirmada.'), findsOneWidget);

    push.open(PushMessage(reference: order.reference));
    await tester.pumpAndSettle();
    expect(find.byType(OrderScreen), findsOneWidget);
    expect(find.textContaining(order.reference), findsWidgets);
  });

  testWidgets('baisse de prix d\'un favori : la notification ouvre la fiche, alertes coupables dans Conta', (tester) async {
    tester.view.physicalSize = const Size(420, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = DemoRepository();
    final push = FakePush();
    final state = AppState(repo, push: push);
    await tester.runAsync(() => state.signIn('955123456', DemoRepository.demoCode, name: 'Aissatu'));
    await tester.pumpWidget(KumpraApp(state: state));
    await tester.pumpAndSettle();

    push.open(const PushMessage(product: 'creme-karite', body: 'Baixou de preço'));
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 600)));
    await tester.pumpAndSettle();
    expect(find.byType(ProductScreen), findsOneWidget);
    expect(find.text('Creme corporal karité'), findsWidgets);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Conta : interrupteur des alertes, activé par défaut
    await tester.tap(find.text('Conta').last);
    await tester.pumpAndSettle();
    final toggle = find.byKey(const Key('favorite_alerts'));
    await tester.scrollUntilVisible(toggle, 200, scrollable: find.byType(Scrollable).last);
    expect(tester.widget<SwitchListTile>(toggle).value, isTrue);
    await tester.runAsync(() async {
      await tester.tap(toggle);
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pumpAndSettle();
    expect(state.user!.notifyFavorites, isFalse);
    expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
  });
}
