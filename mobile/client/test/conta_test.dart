import 'package:flutter_test/flutter_test.dart';
import 'package:kumpra_client/data/demo_repository.dart';
import 'package:kumpra_client/data/local_store.dart';
import 'package:kumpra_client/screens/account_screen.dart';
import 'package:kumpra_client/state/app_state.dart';
import 'package:kumpra_client/theme.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pump(WidgetTester tester, AppState state) async {
  tester.view.physicalSize = const Size(420, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(AppScope(state: state, child: MaterialApp(theme: kumpraTheme(), home: const AccountScreen())));
  await tester.pumpAndSettle();
}

/// Écran Conta : bienvenue, sections « A minha conta » et « Definições », données du compte, fermeture.
void main() {
  test('vus récemment : derniers d\'abord, sans doublon, gardés sur le téléphone', () async {
    final store = MemoryStore();
    final repo = DemoRepository();
    final state = AppState(repo, store: store);
    final products = await repo.products();
    state.addRecent(products[0]);
    state.addRecent(products[1]);
    state.addRecent(products[0]);
    expect(state.recent.map((p) => p.id), [products[0].id, products[1].id]);

    final again = AppState(repo, store: store);
    expect(again.recent.map((p) => p.id), [products[0].id, products[1].id]);
  });

  testWidgets('client connecté : bienvenue, e-mail modifié, compte fermé', (tester) async {
    final state = AppState(DemoRepository());
    await tester.runAsync(() => state.signIn('955123456', DemoRepository.demoCode, name: 'Aissatu Baldé'));
    await _pump(tester, state);

    expect(find.text('Olá, Aissatu!'), findsOneWidget);
    for (final label in ['Ajuda e assistência', 'As minhas encomendas', 'As minhas avaliações', 'Favoritos', 'Vistos recentemente', 'Morada de entrega', 'Dados da conta', 'Política de privacidade', 'Fechar a conta']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }

    await tester.tap(find.text('Dados da conta'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('profile_email')), 'pas-un-email');
    await tester.tap(find.byKey(const Key('profile_save')));
    await tester.pumpAndSettle();
    expect(find.text('E-mail inválido.'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('profile_email')), 'aissatu@example.com');
    await tester.tap(find.byKey(const Key('profile_save')));
    await tester.pumpAndSettle();
    expect(state.user!.email, 'aissatu@example.com');
    expect(find.text('aissatu@example.com'), findsOneWidget);

    await tester.tap(find.byKey(const Key('close_account')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('close_account_confirm')));
    await tester.pumpAndSettle();
    expect(state.signedIn, isFalse);
    expect(find.text('A sua conta foi fechada.'), findsOneWidget);
    expect(find.text('Fechar a conta'), findsNothing);
  });

  testWidgets('aide : questions fréquentes dépliables', (tester) async {
    await _pump(tester, AppState(DemoRepository()));
    await tester.tap(find.text('Ajuda e assistência'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Como pago?'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Em dinheiro ao estafeta'), findsOneWidget);
  });
}
