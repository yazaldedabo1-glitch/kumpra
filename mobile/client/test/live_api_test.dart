// Essai contre un VRAI serveur Laravel (DemoSeeder, SMS_DRIVER=log), ignoré sinon :
// LIVE_API=http://127.0.0.1:8000 LARAVEL_LOG=…/storage/logs/laravel.log flutter test test/live_api_test.dart
@Tags(['live'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kumpra_client/data/api_repository.dart';
import 'package:kumpra_client/models.dart';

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
  test('catalogue, connexion, commande Orange Money et suivi sur le vrai serveur', () async {
    final repo = ApiRepository(_server!);

    final categories = await repo.categories();
    expect(categories, isNotEmpty);
    final products = await repo.products();
    expect(products, isNotEmpty);
    final p = products.firstWhere((p) => p.inStock);
    expect(p.shop.name, isNotEmpty);
    expect(p.variants.first.price, greaterThan(0));
    final search = await repo.products(query: 'karit');
    expect(search.map((p) => p.name), contains(contains('karit')));

    File(_log!).writeAsStringSync('');
    expect(await repo.requestCode('+245955123456'), 'sms');
    final user = await repo.verifyCode('+245955123456', await _code('+245955123456'));
    expect(user.phone, '+245955123456');

    final v = p.variants.firstWhere((v) => v.stock > 0);
    const address = DeliveryAddress(neighborhood: 'Bandim', landmark: 'Mercado de Bandim, banca 14', phone: '955123456', latitude: 11.8634, longitude: -15.6037, hasWhatsapp: true);
    final key = 'live-${DateTime.now().millisecondsSinceEpoch}';
    final order = await repo.placeOrder([CartLine(product: p, variant: v, quantity: 1)], address, PaymentMethod.orangeMoney, 1000, idempotencyKey: key);
    expect(order.reference, startsWith('KP-'));
    expect(order.total, v.price + 1000);
    expect(order.awaitingPayment, isTrue);
    expect(order.paymentUrl, contains('/simulador/orange-money/'));

    // même clé après une « coupure » : même commande
    final again = await repo.placeOrder([CartLine(product: p, variant: v, quantity: 1)], address, PaymentMethod.orangeMoney, 1000, idempotencyKey: key);
    expect(again.reference, order.reference);

    // paiement sur la page simulée, puis relecture comme au retour dans l'app
    final client = HttpClient();
    final req = await client.postUrl(Uri.parse(order.paymentUrl!));
    req.headers.contentType = ContentType('application', 'x-www-form-urlencoded');
    req.headers.set('Sec-Fetch-Site', 'same-origin'); // comme le navigateur du client (contrôle CSRF de Laravel)
    req.write('result=pay');
    await (await req.close()).drain<void>();
    final paid = await repo.refreshOrder(order.reference);
    expect(paid.paymentState, PaymentState.paid);

    expect((await repo.orders()).map((o) => o.reference), contains(order.reference));
    await repo.logout();
  }, skip: _server == null || _log == null ? 'LIVE_API et LARAVEL_LOG non définis' : false);
}
