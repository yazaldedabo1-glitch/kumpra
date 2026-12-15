import 'package:flutter_test/flutter_test.dart';
import 'package:kumpra_client/data/demo_repository.dart';
import 'package:kumpra_client/main.dart';
import 'package:kumpra_client/models.dart';
import 'package:kumpra_client/screens/cart_screen.dart';
import 'package:kumpra_client/state/app_state.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late AppState state;
  late Product a;
  late Product b;

  Future<void> openCart(WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = DemoRepository();
    state = AppState(repo);
    await tester.pumpWidget(KumpraApp(state: state));
    await tester.pumpAndSettle();
    final products = await repo.products();
    a = products[0];
    b = products[1];
    state.add(a, a.variants.first);
    state.add(b, b.variants.first);
    Navigator.of(tester.element(find.text('Início'))).push(MaterialPageRoute<void>(builder: (_) => CartScreen(onBrowse: () {})));
    await tester.pumpAndSettle();
  }

  testWidgets('corbeille → « Só retirar » : l\'article part, « Anular » le remet', (tester) async {
    await openCart(tester);
    await tester.tap(find.byKey(Key('remove_${a.variants.first.id}')));
    await tester.pumpAndSettle();
    expect(find.text('Retirar este artigo?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('remove_only')));
    await tester.pumpAndSettle();

    expect(state.cart.map((l) => l.product.id), [b.id]);
    expect(state.isFavorite(a), isFalse);
    expect(find.text('Artigo retirado do carrinho'), findsOneWidget);

    await tester.tap(find.text('Anular'));
    await tester.pumpAndSettle();
    expect(state.cart.map((l) => l.product.id), [a.id, b.id]);
  });

  testWidgets('retirer en gardant dans les favoris', (tester) async {
    await openCart(tester);
    await tester.tap(find.byKey(Key('remove_${b.variants.first.id}')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('remove_save_favorite')));
    await tester.pumpAndSettle();

    expect(state.cart.map((l) => l.product.id), [a.id]);
    expect(state.isFavorite(b), isTrue);
    expect(find.text('Retirado do carrinho e guardado nos favoritos'), findsOneWidget);
  });

  testWidgets('fermer la fenêtre ne retire rien ; glisser l\'article le retire', (tester) async {
    await openCart(tester);
    await tester.tap(find.byKey(Key('minus_remove_${a.variants.first.id}')));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(200, 50)); // hors de la fenêtre
    await tester.pumpAndSettle();
    expect(state.cart, hasLength(2));

    await tester.drag(find.byKey(ValueKey('line_${a.variants.first.id}')), const Offset(-500, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('remove_only')));
    await tester.pumpAndSettle();
    expect(state.cart.map((l) => l.product.id), [b.id]);
  });
}
