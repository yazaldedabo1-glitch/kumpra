import 'package:flutter_test/flutter_test.dart';
import 'package:kumpra_client/data/api_repository.dart';
import 'package:kumpra_client/data/demo_repository.dart';
import 'package:kumpra_client/data/local_store.dart';
import 'package:kumpra_client/data/offline_repository.dart';
import 'package:kumpra_client/l10n.dart';
import 'package:kumpra_client/models.dart';
import 'package:kumpra_client/theme.dart';

PlacedOrder _order(String status, DateTime from, DateTime to) => PlacedOrder(
      reference: 'KP-TEST01',
      total: 10000,
      address: const DeliveryAddress(neighborhood: 'Bandim', landmark: 'Mercado', phone: '+245955000000', latitude: 0, longitude: 0, hasWhatsapp: false),
      method: PaymentMethod.cashOnDelivery,
      shops: 1,
      status: status,
      etaFrom: from,
      etaTo: to,
    );

void main() {
  test('délai lisible', () {
    expect(durationRange(60, 120), '1–2 h');
    expect(durationRange(45, 120), '45 min – 2 h');
    expect(durationRange(90, 180), '1 h 30 – 3 h');
    expect(durationRange(25, 25), '25 min');
  });

  test('délai selon le quartier, et quartier inconnu', () {
    const zones = DeliveryZones.initial;
    expect(zones.forNeighborhood('bandim').max, 120);
    expect(zones.forNeighborhood('Bafatá').max, 180);
    expect(zones.overall.min, 45);
    expect(DeliveryZones.fromJson(zones.toJson() as Map<String, dynamic>).zones.length, 10);
  });

  test('arrivée prévue : heure avant le départ, « le livreur arrive d\'ici » en route', () {
    final now = DateTime(2026, 12, 14, 10, 0);
    final s = S('pt');
    expect(s.eta(_order('confirmed', DateTime(2026, 12, 14, 11, 0), DateTime(2026, 12, 14, 12, 0)), now), 'Chegada prevista hoje entre 11:00 e 12:00');
    expect(s.eta(_order('pending', DateTime(2026, 12, 15, 9, 0), DateTime(2026, 12, 15, 10, 30)), now), 'Chegada prevista amanhã entre 09:00 e 10:30');
    expect(S('fr').eta(_order('out_for_delivery', DateTime(2026, 12, 14, 10, 10), DateTime(2026, 12, 14, 10, 35)), now), 'Le livreur arrive d\'ici 10–35 min');
    expect(s.eta(_order('out_for_delivery', DateTime(2026, 12, 14, 9, 55), DateTime(2026, 12, 14, 10, 22)), now), 'O estafeta chega dentro de 25 min');
    expect(s.eta(_order('out_for_delivery', DateTime(2026, 12, 14, 9, 30), DateTime(2026, 12, 14, 10, 3)), now), 'O estafeta está quase a chegar');
    expect(s.eta(_order('preparing', DateTime(2026, 12, 14, 8, 0), DateTime(2026, 12, 14, 9, 0)), now), contains('atrasada'));
    expect(s.eta(_order('delivered', DateTime(2026, 12, 14, 11, 0), DateTime(2026, 12, 14, 12, 0)), now), isNull);
  });

  test('l\'API donne l\'arrivée prévue de la commande', () {
    final o = orderFromJson({
      'reference': 'KP-ABC123', 'status': 'confirmed', 'total': 5000, 'payment_method': 'cash_on_delivery',
      'delivery_address': {'neighborhood': 'Bandim', 'landmark': 'x', 'phone': '+245955000000'},
      'eta': {'from': '2026-12-14T10:40:00.000000Z', 'to': '2026-12-14T11:30:00.000000Z'},
    });
    expect(o.etaTo!.toUtc(), DateTime.utc(2026, 12, 14, 11, 30));
    expect(storedOrderFromJson(storedOrderToJson(o)).etaFrom!.toUtc(), DateTime.utc(2026, 12, 14, 10, 40));
  });

  test('les délais restent connus sans réseau', () async {
    final store = MemoryStore();
    final repo = OfflineRepository(DemoRepository(store: store), store);
    expect((await repo.deliveryZones()).zones, hasLength(10));
    repo.simulateOffline = true;
    expect((await repo.deliveryZones()).forNeighborhood('Antula').ride, 35);
    expect(repo.offline.value, isTrue);
  });

  test('commande de démo : estimation du quartier, puis trajet du livreur', () async {
    final repo = DemoRepository();
    final before = DateTime.now();
    final expected = deliveryWindow(DeliveryZones.initial.forNeighborhood('Antula'), before);
    final placed = await repo.placeOrder(const [], const DeliveryAddress(neighborhood: 'Antula', landmark: 'x', phone: '+245955000000', latitude: 0, longitude: 0, hasWhatsapp: false),
        PaymentMethod.cashOnDelivery, 1000, idempotencyKey: 'k1');
    expect(placed.etaTo!.difference(expected.to).inMinutes, closeTo(0, 1));
    await repo.refreshOrder(placed.reference); // confirmée
    final onTheWay = await repo.refreshOrder(placed.reference); // en route
    expect(onTheWay.status, 'out_for_delivery');
    expect(onTheWay.etaTo!.difference(DateTime.now()).inMinutes, closeTo(50, 1));
  });

  test('après 16 h, livraison le lendemain dès 8 h ; avant 8 h, le matin même', () {
    const e = DeliveryEstimate(min: 40, max: 90);
    final avant = deliveryWindow(e, DateTime(2026, 12, 16, 15, 59));
    expect(avant.from, DateTime(2026, 12, 16, 16, 39));
    expect(avant.to, DateTime(2026, 12, 16, 17, 29));
    for (final soir in [DateTime(2026, 12, 16, 16), DateTime(2026, 12, 16, 19, 55), DateTime(2026, 12, 31, 23, 59)]) {
      final w = deliveryWindow(e, soir);
      expect(w.from, DateTime(soir.year, soir.month, soir.day + 1, 8));
      expect(w.to, DateTime(soir.year, soir.month, soir.day + 1, 9, 30));
    }
    final nuit = deliveryWindow(e, DateTime(2026, 12, 17, 3));
    expect(nuit.from, DateTime(2026, 12, 17, 8));
    expect(nuit.to, DateTime(2026, 12, 17, 9, 30));
  });
}
