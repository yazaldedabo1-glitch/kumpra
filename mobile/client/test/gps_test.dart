import 'package:flutter_test/flutter_test.dart';
import 'package:kumpra_client/data/demo_repository.dart';
import 'package:kumpra_client/data/local_store.dart';
import 'package:kumpra_client/data/locator.dart';
import 'package:kumpra_client/screens/delivery_screen.dart';
import 'package:kumpra_client/state/app_state.dart';
import 'package:kumpra_client/theme.dart';
import 'package:material_ui/material_ui.dart';

class _FakeLocator implements Locator {
  _FakeLocator(this.result);

  final Object result; // GpsFix ou LocatorFailure
  int calls = 0;

  @override
  Future<GpsFix> current() async {
    calls++;
    if (result is GpsFix) return result as GpsFix;
    throw result;
  }
}

Future<void> _open(WidgetTester tester, AppState state) async {
  tester.view.physicalSize = const Size(420, 1500);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(AppScope(state: state, child: MaterialApp(theme: kumpraTheme(), home: const DeliveryScreen())));
  await tester.pumpAndSettle();
}

Future<void> _fill(WidgetTester tester) async {
  await tester.enterText(find.byType(TextField).at(0), 'Ao lado da farmácia Bandim');
  await tester.pump();
}

void main() {
  test('zone de livraison : Bissau seulement', () {
    expect(inBissau(11.8636, -15.5977), isTrue);
    expect(inBissau(12.27, -16.0), isFalse); // Bafatá / hors ville
    expect(inBissau(48.85, 2.35), isFalse);
  });

  testWidgets('la position GPS du téléphone devient le point de livraison', (tester) async {
    final locator = _FakeLocator(const GpsFix(11.86512, -15.60871, 12));
    final state = AppState(DemoRepository(), locator: locator);
    await _open(tester, state);

    await tester.tap(find.byKey(const Key('use_location')));
    await tester.pumpAndSettle();
    expect(locator.calls, 1);
    expect(find.byKey(const Key('gps_card')), findsOneWidget);
    expect(find.textContaining('±12 m'), findsOneWidget);

    await _fill(tester);
    await tester.tap(find.text('Confirmar local'));
    await tester.pumpAndSettle();
    expect(state.address!.latitude, 11.86512);
    expect(state.address!.longitude, -15.60871);
    expect(state.address!.accuracy, 12);
  });

  testWidgets('position hors de Bissau : refusée, on peut poser l\'épingle à la main', (tester) async {
    final state = AppState(DemoRepository(), locator: _FakeLocator(const GpsFix(38.72, -9.14, 8)));
    await _open(tester, state);
    await tester.tap(find.byKey(const Key('use_location')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('gps_outside')), findsOneWidget);

    await _fill(tester);
    await tester.tap(find.text('Confirmar local'));
    await tester.pumpAndSettle();
    expect(state.address, isNull, reason: 'pas de commande vers un point hors zone');

    await tester.tap(find.byKey(const Key('pin_by_hand')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('gps_card')), findsNothing);
    await tester.tap(find.text('Confirmar local'));
    await tester.pumpAndSettle();
    expect(state.address, isNotNull);
    expect(state.address!.accuracy, isNull);
  });

  testWidgets('localisation refusée : message clair, l\'épingle reste disponible', (tester) async {
    final state = AppState(DemoRepository(), locator: _FakeLocator(const LocatorFailure('gps_denied')));
    await _open(tester, state);
    await tester.tap(find.byKey(const Key('use_location')));
    await tester.pumpAndSettle();
    expect(find.text('Sem autorização para a localização. Pode pôr o pino à mão.'), findsOneWidget);
    expect(find.byKey(const Key('gps_card')), findsNothing);
  });

  testWidgets('la position GPS est gardée pour la commande suivante', (tester) async {
    final store = MemoryStore();
    final first = AppState(DemoRepository(), store: store, locator: _FakeLocator(const GpsFix(11.86512, -15.60871, 12)));
    await _open(tester, first);
    await tester.tap(find.byKey(const Key('use_location')));
    await tester.pumpAndSettle();
    await _fill(tester);
    await tester.tap(find.text('Confirmar local'));
    await tester.pumpAndSettle();

    final locator = _FakeLocator(const LocatorFailure('gps_off'));
    final second = AppState(DemoRepository(), store: store, locator: locator);
    await tester.pumpWidget(const SizedBox());
    await _open(tester, second);
    expect(find.byKey(const Key('gps_card')), findsOneWidget);
    expect(locator.calls, 0);
  });
}
