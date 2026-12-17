import 'package:flutter_test/flutter_test.dart';
import 'package:kumpra_vendeur/data/demo_repository.dart';
import 'package:kumpra_vendeur/data/local_store.dart';
import 'package:kumpra_vendeur/l10n.dart';
import 'package:kumpra_vendeur/state/app_state.dart';
import 'package:kumpra_vendeur/theme.dart';
import 'package:material_ui/material_ui.dart';

import 'widget_test.dart' show signIn;

/// Thèmes au choix, comme l'app client : bouton palette, couleurs appliquées partout, choix gardé.
void main() {
  tearDown(() => K.use(null));

  test("les mêmes thèmes que l'app client, nommés dans les trois langues", () {
    expect(kThemes.map((p) => p.id), ['kumpra', 'oceano', 'por-do-sol', 'hibisco', 'violeta', 'noite']);
    for (final p in kThemes) {
      for (final l in S.locales) {
        expect(S(l).t('theme_${p.id}'), isNot('theme_${p.id}'), reason: '${p.id} $l');
      }
    }
  });

  test('le thème choisi est gardé sur le téléphone', () {
    final store = MemoryStore();
    AppState(DemoRepository(latency: Duration.zero), demo: true, store: store).setTheme('oceano');
    K.use(null);
    AppState(DemoRepository(latency: Duration.zero), demo: true, store: store);
    expect(K.palette.id, 'oceano');
  });

  testWidgets('bouton palette : le thème sombre change tout, sans redémarrer', (tester) async {
    final state = AppState(DemoRepository(latency: Duration.zero, verified: true), demo: true, store: MemoryStore());
    await signIn(tester, state);
    Color background() => Theme.of(tester.element(find.byType(Scaffold).first)).scaffoldBackgroundColor;
    expect(background(), const Color(0xFFFAF6EC));

    await tester.tap(find.byKey(const Key('theme_button')).first);
    await tester.pumpAndSettle();
    expect(find.text('Escolha o tema da app'), findsOneWidget);
    await tester.tap(find.byKey(const Key('theme_noite')));
    await tester.pumpAndSettle();

    expect(state.theme, 'noite');
    expect(background(), const Color(0xFF101614));
    expect(tester.widget<NavigationBar>(find.byType(NavigationBar)).backgroundColor, K.surface);
    expect(state.store.read('theme'), 'noite');
  });
}
