import 'package:flutter_test/flutter_test.dart';
import 'package:kumpra_client/data/demo_repository.dart';
import 'package:kumpra_client/main.dart';
import 'package:kumpra_client/models.dart';
import 'package:kumpra_client/state/app_state.dart';
import 'package:material_ui/material_ui.dart';

/// Bannières de promotion sur l'accueil, écran Categorias à deux colonnes, barre du bas à 5 onglets.
void main() {
  testWidgets('accueil : carrousel de promotions, une bannière ouvre sa catégorie', (tester) async {
    await tester.pumpWidget(KumpraApp(state: AppState(DemoRepository())));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('promo_carousel')), findsOneWidget);
    expect(find.text('Telemóveis em promoção'), findsOneWidget);

    // défile seul après 5 s
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Moda feita em Bissau'), findsOneWidget);

    await tester.tap(find.text('Moda feita em Bissau'));
    await tester.pumpAndSettle();
    expect(find.text('Vestido pano di pinti'), findsOneWidget);
    expect(find.text('Samsung Galaxy A15 · 128 GB'), findsNothing);
  });

  testWidgets('barre du bas : cinq onglets, Categorias avec sous-catégories', (tester) async {
    await tester.pumpWidget(KumpraApp(state: AppState(DemoRepository())));
    await tester.pumpAndSettle();

    final bar = find.byType(NavigationBar);
    for (final label in ['Início', 'Categorias', 'Carrinho', 'Favoritos', 'Conta']) {
      expect(find.descendant(of: bar, matching: find.text(label)), findsOneWidget);
    }

    await tester.tap(find.descendant(of: bar, matching: find.text('Categorias')));
    await tester.pumpAndSettle();
    final rail = find.byKey(const Key('category_rail'));
    expect(find.descendant(of: rail, matching: find.text('Moda')), findsOneWidget);
    expect(find.text('Smartphones'), findsOneWidget); // première catégorie choisie d'office
    expect(find.text('Tudo em Telemóveis'), findsOneWidget);

    await tester.tap(find.descendant(of: rail, matching: find.text('Moda')));
    await tester.pumpAndSettle();
    expect(find.text('Mulher'), findsOneWidget);
    expect(find.text('Calçado'), findsOneWidget);

    await tester.ensureVisible(find.text('Calçado'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Calçado'));
    await tester.pumpAndSettle();
    expect(find.text('Sandálias de couro'), findsOneWidget);
    expect(find.text('Camisa wax homem'), findsNothing);

    await tester.pageBack();
    await tester.pumpAndSettle();
    final panel = find.descendant(of: find.byKey(const ValueKey('panel_2')), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(find.text('Populares em Moda'), 200, scrollable: panel);
    expect(find.text('Populares em Moda'), findsOneWidget);
  });

  test('copie hors ligne : sous-catégories et bannières gardées', () {
    const c = Category(id: 1, slug: 'moda', icon: 'moda', names: {'pt': 'Moda'}, children: [
      Category(id: 21, slug: 'moda-mulher', icon: 'moda', parentId: 1, names: {'pt': 'Mulher'}),
    ]);
    final back = categoryFromJson(Map<String, dynamic>.from(categoryToJson(c)));
    expect(back.children.single.slug, 'moda-mulher');
    expect(back.children.single.parentId, 1);

    const b = PromoBanner(id: 3, title: 'Promo', color: '#E85D04', linkType: 'search', linkValue: 'samsung');
    final b2 = bannerFromJson(Map<String, dynamic>.from(bannerToJson(b)));
    expect([b2.title, b2.color, b2.linkType, b2.linkValue], ['Promo', '#E85D04', 'search', 'samsung']);
  });
}
