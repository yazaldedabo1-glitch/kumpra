import 'package:flutter_test/flutter_test.dart';
import 'package:kumpra_livreur/models.dart';
import 'package:material_ui/material_ui.dart';

import 'widget_test.dart';

Delivery stop(int id, double lat, double lng, {DeliveryStatus status = DeliveryStatus.assigned}) => Delivery(
  id: id,
  status: status,
  reference: 'KP-$id',
  cashToCollect: 1000,
  customerPhone: '+245955000000',
  neighborhood: 'B$id',
  landmark: '',
  latitude: lat,
  longitude: lng,
  mapsUrl: 'https://maps/$id',
  pickups: const [],
);

void main() {
  test('itinéraire : récupérées d\'abord, puis la plus proche, dernière = destination', () {
    final url = Uri.parse(
      routeUrl([
        stop(1, 11.90, -15.60),
        stop(2, 11.85, -15.58, status: DeliveryStatus.pickedUp),
        stop(3, 11.86, -15.58),
        stop(4, 0, 0), // sans GPS : ignorée
        stop(5, 11.80, -15.50, status: DeliveryStatus.delivered), // terminée : ignorée
      ])!,
    );
    expect(url.host, 'www.google.com');
    expect(url.queryParameters['waypoints'], '11.85,-15.58|11.86,-15.58');
    expect(url.queryParameters['destination'], '11.9,-15.6');
    expect(routeUrl([stop(4, 0, 0)]), isNull);
  });

  test('itinéraire : 10 arrêts au plus (limite de Google Maps)', () {
    final url = Uri.parse(routeUrl([for (var i = 0; i < 14; i++) stop(i, 11.8 + i / 100, -15.6)])!);
    expect(url.queryParameters['waypoints']!.split('|'), hasLength(9));
  });

  test('bilan du jour lu depuis l\'API et mis à jour hors ligne', () {
    final c = CashSummary.fromJson({
      'cash_in_hand': 16000,
      'deliveries': 2,
      'today': {'delivered': 1, 'failed': 1, 'cash_collected': 11000},
    });
    expect([c.cashInHand, c.todayDelivered, c.todayFailed, c.todayCash], [16000, 1, 1, 11000]);
    final after = c.afterOffline(stop(9, 1, 1).copyWith(status: DeliveryStatus.delivered, cashCollected: 5000));
    expect([after.cashInHand, after.deliveries, after.todayDelivered, after.todayCash], [21000, 3, 2, 16000]);
    expect(CashSummary.fromJson(c.toJson()).todayFailed, 1);
    expect(CashSummary.fromJson({'cash_in_hand': 5}).todayDelivered, 0); // ancienne API
  });

  testWidgets('accueil : bilan, itinéraire en un geste et GPS sur chaque course', (tester) async {
    await signIn(tester, demoState());
    expect(find.byKey(const Key('today_report')), findsOneWidget);
    expect(find.byKey(const Key('route_all')), findsOneWidget);
    expect(find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('nav_')), findsWidgets);

    await tester.tap(find.text('Caixa'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('cash_today')), findsOneWidget);
  });
}
