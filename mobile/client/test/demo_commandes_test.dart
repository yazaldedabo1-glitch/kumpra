// Mode démo : les commandes passées restent visibles après un redémarrage de l'app (essai Pixel, décembre 2026).
import 'package:flutter_test/flutter_test.dart';
import 'package:kumpra_client/data/demo_repository.dart';
import 'package:kumpra_client/data/local_store.dart';
import 'package:kumpra_client/models.dart';

const _address = DeliveryAddress(
  neighborhood: 'Pluba',
  landmark: 'Perto da escola',
  phone: '+245955123456',
  latitude: 11.87,
  longitude: -15.59,
  hasWhatsapp: true,
);

void main() {
  test('commande démo, suivi et avis retrouvés après redémarrage', () async {
    final store = MemoryStore();
    final first = DemoRepository(store: store);
    final cream = (await first.products()).firstWhere((p) => p.slug == 'creme-karite');
    final order = await first.placeOrder(
      [CartLine(product: cream, variant: cream.variants.first, quantity: 2)],
      _address,
      PaymentMethod.cashOnDelivery,
      1000,
      idempotencyKey: 'k1',
    );
    for (var i = 0; i < 3; i++) {
      await first.refreshOrder(order.reference);
    }
    await first.submitReview(order.reference, cream.variants.first.id, 4, null);

    // l'app est fermée puis relancée : nouveau dépôt, même stockage
    final again = await DemoRepository(store: store).orders();
    expect(again, hasLength(1));
    final o = again.single;
    expect(o.reference, order.reference);
    expect(o.status, 'delivered');
    expect(o.total, 3500 * 2 + 1000);
    expect(o.address.landmark, 'Perto da escola');
    expect(o.items.single.quantity, 2);
    expect(o.items.single.reviewRating, 4);
  });

  test('stockage abîmé : aucune commande, pas de plantage', () async {
    expect(await DemoRepository(store: MemoryStore({'demo_orders': '{pas du json'})).orders(), isEmpty);
    expect(await DemoRepository(store: MemoryStore({'demo_orders': '{"k":{"reference":1}}'})).orders(), isEmpty);
  });

  test('Orange Money en attente puis payé : état gardé', () async {
    final store = MemoryStore();
    final repo = DemoRepository(store: store);
    final fan = (await repo.products()).firstWhere((p) => p.slug == 'ventoinha-pe-40');
    final order = await repo.placeOrder(
      [CartLine(product: fan, variant: fan.variants.first, quantity: 1)],
      _address,
      PaymentMethod.orangeMoney,
      1000,
      idempotencyKey: 'k2',
    );
    repo.settlePayment(order.reference, true);
    final o = (await DemoRepository(store: store).orders()).single;
    expect(o.paymentState, PaymentState.paid);
    expect(o.method, PaymentMethod.orangeMoney);
  });
}
