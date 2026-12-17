import 'package:flutter_test/flutter_test.dart';
import 'package:kumpra_client/data/demo_repository.dart';
import 'package:kumpra_client/data/local_store.dart';
import 'package:kumpra_client/state/app_state.dart';

void main() {
  test('les gestes sont gardés puis envoyés par lot avec l’identifiant du téléphone', () async {
    final repo = DemoRepository();
    final store = MemoryStore();
    final state = AppState(repo, store: store);
    expect(state.visitorId.length, greaterThanOrEqualTo(16));
    final products = await repo.products();

    state.addRecent(products.first);
    state.rememberSearch('capa');
    expect(repo.events, isEmpty, reason: 'envoyés plus tard, par lot');
    expect(store.read('events_queue'), contains('capa'));

    // l'identifiant et les gestes en attente survivent au redémarrage de l'app
    final again = AppState(repo, store: store);
    expect(again.visitorId, state.visitorId);
    await again.flushEvents();
    expect(repo.events.map((e) => e['type']), ['view', 'search']);
    expect(repo.events.first['product_id'], products.first.id);
    expect(store.read('events_queue'), '[]');
  });

  test('« Para si » met d’abord le rayon regardé', () async {
    final repo = DemoRepository();
    final state = AppState(repo);
    final products = await repo.products();
    final viewed = products.first;
    state.addRecent(viewed);
    await state.flushEvents();

    final suggested = await repo.recommendations(visitorId: state.visitorId);
    expect(suggested.first.categoryId, viewed.categoryId);
    expect(suggested.first.id, isNot(viewed.id));
  });

  test('couper les suggestions efface l’historique et change d’identifiant', () async {
    final repo = DemoRepository();
    final state = AppState(repo);
    final before = state.visitorId;
    state.addRecent((await repo.products()).first);
    await state.flushEvents();
    expect(repo.events, isNotEmpty);

    await state.setPersonalized(false);
    expect(repo.events, isEmpty);
    expect(state.visitorId, isNot(before));

    state.rememberSearch('telefone');
    await state.flushEvents();
    expect(repo.events, isEmpty, reason: 'plus rien n’est envoyé');
  });
}
