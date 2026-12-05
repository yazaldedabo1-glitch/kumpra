import 'package:flutter_test/flutter_test.dart';
import 'package:kumpra_client/data/demo_repository.dart';
import 'package:kumpra_client/data/repository.dart';
import 'package:kumpra_client/main.dart';
import 'package:kumpra_client/state/app_state.dart';
import 'package:kumpra_client/theme.dart';

void main() {
  test('frais de livraison : 1000 FCFA + 500 par boutique en plus', () {
    expect(deliveryFeeFor(0), 0);
    expect(deliveryFeeFor(1), 1000);
    expect(deliveryFeeFor(3), 2000);
  });

  test('montants en FCFA avec séparateur de milliers', () {
    expect(fcfa(95000), '95 000 FCFA');
  });

  test('le panier respecte le stock et regroupe par boutique', () async {
    final state = AppState(DemoRepository());
    final products = await state.repository.products();
    final p = products.first;
    final v = p.variants.first;
    for (var i = 0; i < v.stock; i++) {
      expect(state.add(p, v), isTrue);
    }
    expect(state.add(p, v), isFalse);
    expect(state.cartCount, v.stock);
    expect(state.cartByShop.length, 1);
  });

  testWidgets("l'accueil affiche les meilleures ventes", (tester) async {
    await tester.pumpWidget(KumpraApp(state: AppState(DemoRepository())));
    await tester.pumpAndSettle();
    expect(find.text('Mais vendidos em Bissau'), findsOneWidget);
    expect(find.text('Início'), findsOneWidget);
  });
}
