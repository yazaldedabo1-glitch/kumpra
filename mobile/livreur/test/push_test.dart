// Notifications push du livreur : téléphone enregistré, liste rechargée à chaque nouvelle course.
import 'package:flutter_test/flutter_test.dart';
import 'package:kumpra_livreur/data/demo_repository.dart';
import 'package:kumpra_livreur/push/push_service.dart';
import 'package:kumpra_livreur/state/app_state.dart';

void main() {
  test('enregistré à la connexion, oublié à la déconnexion, liste rechargée à la notification', () async {
    final repo = DemoRepository();
    final push = FakePush('fcm-livreur');
    final state = AppState(repo, demo: true, push: push);

    await state.signIn(DemoRepository.demoPhone, DemoRepository.demoCode);
    await Future<void>.delayed(Duration.zero);
    expect(repo.devices, ['fcm-livreur']);

    var reloads = 0;
    state.addListener(() => reloads++);
    push.receive(const PushMessage(body: 'Nova entrega'));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(reloads, greaterThan(0));

    await state.signOut();
    expect(repo.devices, isEmpty);
  });
}
