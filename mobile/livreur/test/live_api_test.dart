// Essai contre un VRAI serveur Laravel (DemoSeeder, SMS_DRIVER=log), ignoré sinon :
// LIVE_API=http://127.0.0.1:8000 LARAVEL_LOG=…/storage/logs/laravel.log flutter test test/live_api_test.dart
// Une commande doit déjà être confiée au livreur +245955000201 (voir web/scripts/e2e-real.cjs) ; sinon, seuls connexion et caisse sont vérifiées.
@Tags(['live'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kumpra_livreur/data/api_repository.dart';
import 'package:kumpra_livreur/models.dart';

final _server = Platform.environment['LIVE_API'];
final _log = Platform.environment['LARAVEL_LOG'];

Future<String> _code(String phone) async {
  for (var i = 0; i < 20; i++) {
    final lines = File(_log!).readAsLinesSync().where((l) => l.contains('[SMS] $phone') && RegExp(r'\b\d{6}\b').hasMatch(l));
    if (lines.isNotEmpty) return RegExp(r'\b(\d{6})\b').firstMatch(lines.last)!.group(1)!;
    await Future<void>.delayed(const Duration(milliseconds: 250));
  }
  throw StateError('pas de code');
}

void main() {
  test('connexion livreur, courses, récupération, livraison et caisse sur le vrai serveur', () async {
    final repo = ApiRepository(_server!);

    // un client ne peut pas entrer dans l'app livreur
    File(_log!).writeAsStringSync('');
    await repo.requestCode('+245955123456');
    await expectLater(repo.verifyCode('+245955123456', await _code('+245955123456')), throwsA(isA<ApiFailure>().having((e) => e.message, 'm', 'not_courier')));

    File(_log!).writeAsStringSync('');
    await repo.requestCode('+245955000201');
    final courier = await repo.verifyCode('+245955000201', await _code('+245955000201'));
    expect(courier.name, 'Braima Djaló');

    final active = await repo.deliveries();
    final history = await repo.deliveries(history: true);
    expect([...active, ...history], isNotEmpty, reason: 'lancer web/scripts/e2e-real.cjs avant');
    for (final d in [...active, ...history]) {
      expect(d.reference, startsWith('KP-'));
      expect(d.pickups, isNotEmpty);
      expect(d.mapsUrl, startsWith('https://www.google.com/maps/dir/'));
      expect(d.landmark, isNotEmpty);
    }

    final before = await repo.cash();
    if (active.isNotEmpty) {
      var d = active.first;
      if (d.status == DeliveryStatus.assigned) d = await repo.pickUp(d.id);
      expect(d.status, DeliveryStatus.pickedUp);
      d = await repo.deliver(d.id, d.cashToCollect);
      expect(d.status, DeliveryStatus.delivered);
      expect((await repo.cash()).cashInHand, before.cashInHand + d.cashToCollect);
      // une deuxième livraison de la même course est refusée avec un message lisible
      await expectLater(repo.deliver(d.id, 0), throwsA(isA<ApiFailure>().having((e) => e.status, 'status', 422)));
    }
    await repo.logout();
  }, skip: _server == null || _log == null ? 'LIVE_API et LARAVEL_LOG non définis' : false);
}
