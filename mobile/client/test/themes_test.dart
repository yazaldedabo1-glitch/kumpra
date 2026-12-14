import 'package:flutter_test/flutter_test.dart';
import 'package:kumpra_client/data/demo_repository.dart';
import 'package:kumpra_client/data/local_store.dart';
import 'package:kumpra_client/main.dart';
import 'package:kumpra_client/l10n.dart';
import 'package:kumpra_client/state/app_state.dart';
import 'package:kumpra_client/theme.dart';
import 'package:material_ui/material_ui.dart';

/// Thèmes au choix : bouton palette en haut à droite, couleurs appliquées partout, choix gardé.
void main() {
  tearDown(() => K.use(null));

  test('chaque thème a un nom dans les trois langues, le même identifiant que le site', () {
    expect(kThemes.map((p) => p.id), ['kumpra', 'oceano', 'por-do-sol', 'hibisco', 'violeta', 'noite']);
    for (final p in kThemes) {
      for (final l in S.locales) {
        expect(S(l).t('theme_${p.id}'), isNot('theme_${p.id}'), reason: '${p.id} $l');
      }
    }
    expect(paletteById('inconnu').id, 'kumpra');
  });

  test('le thème choisi est gardé sur le téléphone', () {
    final store = MemoryStore();
    AppState(DemoRepository(), store: store).setTheme('oceano');
    K.use(null);
    AppState(DemoRepository(), store: store);
    expect(K.palette.id, 'oceano');
    expect(K.verde, const Color(0xFF0B5A7A));
  });

  testWidgets('bouton palette : le thème sombre change tout l\'écran, sans redémarrer', (tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = AppState(DemoRepository(), store: MemoryStore());
    await tester.pumpWidget(KumpraApp(state: state));
    await tester.pumpAndSettle();

    Color background() => tester.widget<Scaffold>(find.byType(Scaffold).first).backgroundColor ?? Theme.of(tester.element(find.byType(Scaffold).first)).scaffoldBackgroundColor;
    expect(background(), const Color(0xFFFAF6EC));

    await tester.tap(find.byKey(const Key('theme_button')));
    await tester.pumpAndSettle();
    expect(find.text('Escolha o tema da app'), findsOneWidget);
    for (final name in ['Clássico', 'Oceano', 'Pôr do sol', 'Hibisco', 'Violeta', 'Noite (escuro)']) {
      expect(find.text(name), findsOneWidget, reason: name);
    }

    await tester.tap(find.byKey(const Key('theme_noite')));
    await tester.pumpAndSettle();
    expect(state.theme, 'noite');
    expect(find.text('Escolha o tema da app'), findsNothing);
    expect(background(), const Color(0xFF101614));
    // les widgets const lisent aussi la nouvelle palette : en-tête de l'accueil
    final header = tester.widgetList<Container>(find.byType(Container)).firstWhere((c) => c.color == K.verde, orElse: () => Container());
    expect(header.color, K.verde);
    expect(state.store.read('theme'), 'noite');
  });
}
