// Défauts relevés pendant l'essai sur le Pixel (décembre 2026).
import 'package:flutter_test/flutter_test.dart';
import 'package:kumpra_client/data/demo_repository.dart';
import 'package:kumpra_client/data/local_store.dart';
import 'package:kumpra_client/main.dart';
import 'package:kumpra_client/models.dart';
import 'package:kumpra_client/screens/account_screen.dart';
import 'package:kumpra_client/screens/confirmation_screen.dart';
import 'package:kumpra_client/screens/delivery_screen.dart';
import 'package:kumpra_client/state/app_state.dart';
import 'package:kumpra_client/theme.dart';
import 'package:kumpra_client/widgets/common.dart';
import 'package:material_ui/material_ui.dart';

const _address = DeliveryAddress(neighborhood: 'Pluba', landmark: 'Perto da escola', phone: '+245955123456', latitude: 11.87, longitude: -15.59, hasWhatsapp: true);

void main() {
  test('numéro : partie locale et affichage sans « +245 » en double', () {
    expect(localPhone('+245955123456'), '955 12 34 56');
    expect(localPhone('+245 955 123 456'), '955 12 34 56');
    expect(localPhone('00245955123456'), '955 12 34 56');
    expect(displayPhone('+245 +245 955123456'), '+245 +245 955123456'); // invalide : laissé tel quel
    expect(displayPhone('955123456'), '+245 955 12 34 56');
  });

  test('recherche sans tenir compte des accents', () async {
    final repo = DemoRepository();
    expect((await repo.products(query: 'karite')).map((p) => p.slug), contains('creme-karite'));
    expect((await repo.products(query: 'SANDALIAS')).map((p) => p.slug), contains('sandalias-couro'));
    expect(foldText('Sandálias Ç'), 'sandalias c');
  });

  test('panier, adresse, langue et session gardés quand l\'app est fermée', () async {
    final store = MemoryStore();
    final repo = DemoRepository();
    final first = AppState(repo, store: store);
    final products = await repo.products();
    final phone = products.firstWhere((p) => p.id == 1);
    final cover = products.firstWhere((p) => p.id == 3); // même boutique
    final dress = products.firstWhere((p) => p.id == 4);
    first
      ..add(phone, phone.variants.first)
      ..add(cover, cover.variants.first)
      ..add(cover, cover.variants.first)
      ..add(dress, dress.variants.first)
      ..setAddress(_address)
      ..setLocale('kea');
    await first.signIn('955123456', DemoRepository.demoCode, name: 'Aissatu');

    // Android a fermé l'app : nouvelle instance, même stockage.
    final second = AppState(DemoRepository(), store: store);
    expect(second.locale, 'kea');
    expect(second.cartCount, 4);
    expect(second.cartByShop.length, 2, reason: 'les produits d\'une même boutique restent groupés');
    expect(second.total, first.total);
    expect(second.address?.landmark, 'Perto da escola');
    expect(second.address?.latitude, 11.87);
    expect(second.user?.name, 'Aissatu');
    expect(second.repository.sessionToken, isNotNull);

    await second.signOut();
    expect(AppState(DemoRepository(), store: store).user, isNull);
  });

  test('stockage illisible : l\'app démarre avec un panier vide', () {
    final state = AppState(DemoRepository(), store: MemoryStore({'cart': '{pas du json', 'address': '[]'}));
    expect(state.cart, isEmpty);
    expect(state.address, isNull);
  });

  testWidgets('point GPS et téléphone repris pour la commande suivante', (tester) async {
    tester.view.physicalSize = const Size(420, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = AppState(DemoRepository())..setAddress(_address);
    await tester.pumpWidget(AppScope(state: state, child: MaterialApp(theme: kumpraTheme(), home: const DeliveryScreen())));
    await tester.pumpAndSettle();

    expect(find.text('955 12 34 56'), findsOneWidget);
    expect(find.textContaining('+245 +245'), findsNothing);
    await tester.tap(find.text('Confirmar local'));
    await tester.pumpAndSettle();
    expect(state.address!.phone, '+245955123456');
    expect(state.address!.latitude, closeTo(11.87, 0.001));
    expect(state.address!.longitude, closeTo(-15.59, 0.001));
  });

  testWidgets('confirmation en cash : le montant à payer est affiché', (tester) async {
    tester.view.physicalSize = const Size(420, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = AppState(DemoRepository());
    const order = PlacedOrder(reference: 'KMP-1', total: 96000, address: _address, method: PaymentMethod.cashOnDelivery, shops: 1);
    await tester.pumpWidget(AppScope(state: state, child: MaterialApp(theme: kumpraTheme(), home: const ConfirmationScreen(order: order))));
    await tester.pumpAndSettle();
    expect(find.textContaining('Paga ${fcfa(96000)} na entrega'), findsOneWidget);
  });

  testWidgets('mes commandes : statut affiché', (tester) async {
    tester.view.physicalSize = const Size(420, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = AppState(DemoRepository());
    state.orders.addAll(const [
      PlacedOrder(reference: 'KMP-A', total: 1000, address: _address, method: PaymentMethod.cashOnDelivery, shops: 1, status: 'out_for_delivery'),
      PlacedOrder(reference: 'KMP-B', total: 2000, address: _address, method: PaymentMethod.orangeMoney, shops: 1, paymentState: PaymentState.pending),
    ]);
    await tester.pumpWidget(AppScope(state: state, child: MaterialApp(theme: kumpraTheme(), home: const AccountScreen())));
    await tester.pumpAndSettle();
    expect(find.text('A caminho'), findsOneWidget);
    expect(find.text('A aguardar pagamento'), findsOneWidget);
  });

  testWidgets('recherche : le titre devient « Resultados para »', (tester) async {
    tester.view.physicalSize = const Size(420, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(KumpraApp(state: AppState(DemoRepository())));
    await tester.pumpAndSettle();
    expect(find.text('Mais vendidos em Bissau'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('search')), 'karite');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.text('Resultados para «karite»'), findsOneWidget);
    expect(find.text('Creme corporal karité'), findsOneWidget);
    await tester.tap(find.byKey(const Key('search_clear')));
    await tester.pumpAndSettle();
    expect(find.text('Mais vendidos em Bissau'), findsOneWidget);
  });

  testWidgets('accueil : pas de vide entre le titre et les produits (barre d\'état du téléphone)', (tester) async {
    tester.view.physicalSize = const Size(412, 1600);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 52, bottom: 24);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(KumpraApp(state: AppState(DemoRepository())));
    await tester.pumpAndSettle();
    // les puces de filtre sont entre le titre et la grille
    final titleBottom = tester.getBottomLeft(find.byKey(const Key('best_chips'))).dy;
    final firstCard = tester.getTopLeft(find.byType(ProductCard).first).dy;
    expect(firstCard - titleBottom, lessThan(24));
  });
}
