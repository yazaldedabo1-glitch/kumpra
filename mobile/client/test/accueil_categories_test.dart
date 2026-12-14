import 'package:flutter_test/flutter_test.dart';
import 'package:kumpra_client/data/demo_repository.dart';
import 'package:kumpra_client/main.dart';
import 'package:kumpra_client/state/app_state.dart';
import 'package:kumpra_client/widgets/common.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('accueil : plus vendus filtrables par catégorie, puis une rangée par catégorie', (tester) async {
    tester.view.physicalSize = const Size(400, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(KumpraApp(state: AppState(DemoRepository())));
    await tester.pumpAndSettle();

    final best = find.byKey(const Key('best_sellers'));
    expect(find.descendant(of: best, matching: find.byType(ProductCard)), findsNWidgets(4));
    expect(find.descendant(of: best, matching: find.text('Todos')), findsOneWidget);

    // une puce de catégorie ne garde que ses plus vendus
    final chips = find.descendant(of: find.byKey(const Key('best_chips')), matching: find.byType(ChoiceChip));
    expect(chips, findsAtLeastNWidgets(2));
    await tester.tap(chips.at(1));
    await tester.pumpAndSettle();
    final filtered = find.descendant(of: best, matching: find.byType(ProductCard)).evaluate().length;
    expect(filtered, inInclusiveRange(1, 4));

    // rangées par catégorie avec « Ver tudo »
    expect(find.textContaining('Telemóveis para ti'), findsOneWidget);
    expect(find.text('Ver tudo'), findsAtLeastNWidgets(2));

    // « Ver tudo » des plus vendus : liste complète
    await tester.tap(find.descendant(of: best, matching: find.text('Ver tudo')));
    await tester.pumpAndSettle();
    expect(find.byType(ProductCard), findsAtLeastNWidgets(5));
  });

  testWidgets('accueil sans débordement sur un petit écran avec gros texte', (tester) async {
    tester.view.physicalSize = const Size(360, 1800);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(KumpraApp(state: AppState(DemoRepository())));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('best_sellers')), findsOneWidget);
  });
}
