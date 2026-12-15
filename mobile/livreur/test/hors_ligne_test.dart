import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kumpra_livreur/data/demo_repository.dart';
import 'package:kumpra_livreur/data/local_store.dart';
import 'package:kumpra_livreur/data/offline_repository.dart';
import 'package:kumpra_livreur/main.dart';
import 'package:kumpra_livreur/models.dart';
import 'package:kumpra_livreur/state/app_state.dart';
import 'package:material_ui/material_ui.dart';

/// Démo qui retient l'heure envoyée avec chaque action.
class RecordingDemo extends DemoRepository {
  RecordingDemo() : super(latency: Duration.zero);

  final List<String> calls = [];

  @override
  Future<Delivery> pickUp(int id, {DateTime? at}) {
    calls.add('pickup $id ${at?.toUtc().toIso8601String()}');
    return super.pickUp(id, at: at);
  }

  @override
  Future<Delivery> deliver(int id, int cashCollected, {DateTime? at, String? code}) {
    calls.add('deliver $id $cashCollected ${at?.toUtc().toIso8601String()}${code == null ? '' : ' code $code'}');
    return super.deliver(id, cashCollected, at: at, code: code);
  }
}

void main() {
  test('sans réseau : courses gardées, actions mises de côté puis envoyées avec leur heure', () async {
    final store = MemoryStore();
    final inner = RecordingDemo();
    var now = DateTime.utc(2026, 12, 6, 10, 0);
    final repo = OfflineRepository(inner, store, clock: () => now);

    final active = await repo.deliveries();
    final cashBefore = await repo.cash();
    final first = active.firstWhere((d) => d.status == DeliveryStatus.assigned);

    repo.simulateOffline = true;
    expect((await repo.deliveries()).map((d) => d.id), active.map((d) => d.id));
    expect(repo.offline.value, isTrue);

    // récupération à 10 h, livraison à 10 h 40, sans réseau
    expect((await repo.pickUp(first.id)).status, DeliveryStatus.pickedUp);
    now = DateTime.utc(2026, 12, 6, 10, 40);
    final delivered = await repo.deliver(first.id, 5000, code: '1234');
    expect(delivered.status, DeliveryStatus.delivered);
    expect(repo.pending.value, 2);
    expect(inner.calls, isEmpty);

    // la course passe dans l'historique et le cash est déjà compté
    expect((await repo.deliveries()).any((d) => d.id == first.id), isFalse);
    expect((await repo.deliveries(history: true)).any((d) => d.id == first.id), isTrue);
    expect((await repo.cash()).cashInHand, cashBefore.cashInHand + 5000);

    // le téléphone redémarre : les actions sont toujours là
    final reopened = OfflineRepository(inner, store);
    expect(reopened.pending.value, 2);

    // retour du réseau : envoi dans l'ordre, avec l'heure réelle
    expect(await reopened.flush(), 2);
    expect(reopened.pending.value, 0);
    expect(inner.calls, ['pickup ${first.id} 2026-12-06T10:00:00.000Z', 'deliver ${first.id} 5000 2026-12-06T10:40:00.000Z code 1234']);
    final sent = (await reopened.deliveries(history: true)).firstWhere((d) => d.id == first.id);
    expect(sent.cashCollected, 5000);
    expect(sent.codeConfirmed, isTrue, reason: 'le code tapé hors ligne est vérifié à l\'envoi');
  });

  test('une action refusée par le serveur est abandonnée et signalée', () async {
    final inner = DemoRepository(latency: Duration.zero);
    final repo = OfflineRepository(inner, MemoryStore());
    final first = (await repo.deliveries()).firstWhere((d) => d.status == DeliveryStatus.assigned);

    repo.simulateOffline = true;
    await repo.pickUp(first.id);
    repo.simulateOffline = false;
    await inner.pickUp(first.id); // faite entre-temps (réponse perdue la première fois)

    expect(await repo.flush(), 0);
    expect(repo.rejected, 1);
    expect(repo.pending.value, 0);
  });

  test('sans réseau ni données gardées : erreur réseau', () async {
    final repo = OfflineRepository(DemoRepository(latency: Duration.zero), MemoryStore())..simulateOffline = true;
    expect(repo.deliveries(), throwsA(isA<ApiFailure>()));
  });

  test('la session est reprise au redémarrage', () {
    final store = MemoryStore({'session': jsonEncode(const Courier(name: 'Braima', phone: '+245955000201', token: 't').toJson())});
    final state = AppState(OfflineRepository(DemoRepository(latency: Duration.zero), store), store: store, demo: true);
    expect(state.signedIn, isTrue);
    expect(state.courier!.name, 'Braima');
  });

  testWidgets('le livreur confirme sans réseau, puis tout part au retour du réseau', (tester) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final store = MemoryStore();
    final state = AppState(OfflineRepository(DemoRepository(latency: Duration.zero), store), store: store, demo: true);
    await tester.pumpWidget(CourierApp(state: state));
    await tester.tap(find.byKey(const Key('toggle_login_mode')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('phone')), DemoRepository.demoPhone);
    await tester.tap(find.text('Receber código'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('code')), DemoRepository.demoCode);
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();
    expect(store.read('session'), isNotNull);

    state.toggleOffline();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('offline_banner')), findsOneWidget);

    await tester.tap(find.text('KMP-24F7Q2'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('pickup')));
    await tester.pumpAndSettle();
    expect(find.textContaining('guardado no telefone'), findsOneWidget);
    expect(state.find(1)!.status, DeliveryStatus.pickedUp);
    expect(state.pendingActions, 1);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('pending_banner')), findsOneWidget);

    // impossible de se déconnecter : l'action serait perdue
    await tester.tap(find.text('Caixa'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('logout')));
    await tester.pump();
    expect(state.signedIn, isTrue);

    // retour du réseau
    state.toggleOffline();
    await tester.pumpAndSettle();
    expect(state.pendingActions, 0);
    expect(state.offline, isFalse);
    expect(state.find(1)!.status, DeliveryStatus.pickedUp);
  });
}
