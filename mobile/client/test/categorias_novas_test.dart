import 'package:flutter_test/flutter_test.dart';
import 'package:kumpra_client/data/demo_repository.dart';
import 'package:kumpra_client/main.dart';
import 'package:kumpra_client/models.dart';
import 'package:kumpra_client/state/app_state.dart';
import 'package:material_ui/material_ui.dart';

/// Catalogue dont l'admin change le menu pendant que l'app est ouverte.
class _ChangingMenu extends DemoRepository {
  final extra = <Category>[];

  @override
  Future<List<Category>> categories() async => [...await super.categories(), ...extra];
}

void main() {
  testWidgets('catégorie ajoutée par l\'admin : visible en revenant sur Categorias et sur Início', (tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = _ChangingMenu();
    await tester.pumpWidget(KumpraApp(state: AppState(repo)));
    await tester.pumpAndSettle();
    final bar = find.byType(NavigationBar);

    await tester.tap(find.descendant(of: bar, matching: find.text('Categorias')));
    await tester.pumpAndSettle();
    expect(find.text('Alimentação'), findsNothing);

    repo.extra
      ..add(const Category(id: 50, slug: 'alimentacao', icon: 'comida', names: {'pt': 'Alimentação'}))
      ..add(const Category(id: 51, slug: 'bebe', icon: 'bebe', names: {'pt': 'Bebé'}));

    await tester.tap(find.descendant(of: bar, matching: find.text('Início')));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: bar, matching: find.text('Categorias')));
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byKey(const Key('category_rail')), matching: find.text('Alimentação')), findsOneWidget);

    // accueil : six catégories, la rangée défile sans déborder
    await tester.tap(find.descendant(of: bar, matching: find.text('Início')));
    await tester.pumpAndSettle();
    final row = find.byKey(const Key('home_categories'));
    await tester.drag(row, const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(find.descendant(of: row, matching: find.text('Bebé')), findsOneWidget);
  });

  testWidgets('Categorias : longs libellés sans débordement, téléphone étroit et grande police', (tester) async {
    tester.view.physicalSize = const Size(1008, 2244);
    tester.view.devicePixelRatio = 2.8; // ~360 dp de large, comme un Android d'entrée de gamme
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final repo = _ChangingMenu();
    repo.extra.add(const Category(id: 60, slug: 'eletro', icon: 'casa', names: {'pt': 'Eletrodomésticos'}, children: [
      Category(id: 61, slug: 'ventoinhas', icon: 'casa', parentId: 60, names: {'pt': 'Ventoinhas e climatização'}),
      Category(id: 62, slug: 'cozinha', icon: 'casa', parentId: 60, names: {'pt': 'Cozinha'}),
      Category(id: 63, slug: 'tv', icon: 'casa', parentId: 60, names: {'pt': 'TV e som'}),
    ]));
    await tester.pumpWidget(KumpraApp(state: AppState(repo)));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Categorias')));
    await tester.pumpAndSettle();
    final rail = find.byKey(const Key('category_rail'));
    await tester.scrollUntilVisible(find.descendant(of: rail, matching: find.text('Eletrodomésticos')), 100, scrollable: find.descendant(of: rail, matching: find.byType(Scrollable)));
    await tester.tap(find.descendant(of: rail, matching: find.text('Eletrodomésticos')));
    await tester.pumpAndSettle();
    expect(find.text('Ventoinhas e climatização'), findsOneWidget);
    // un débordement (« overflowed ») ferait échouer le test
  });
}
