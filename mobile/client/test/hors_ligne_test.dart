// Réseau coupé : l'app relit le catalogue, les avis et les commandes gardés sur le téléphone.
import 'package:flutter_test/flutter_test.dart';
import 'package:kumpra_client/data/demo_repository.dart';
import 'package:kumpra_client/data/local_store.dart';
import 'package:kumpra_client/data/offline_repository.dart';
import 'package:kumpra_client/main.dart';
import 'package:kumpra_client/models.dart';
import 'package:kumpra_client/state/app_state.dart';
import 'package:kumpra_client/widgets/common.dart';
import 'package:material_ui/material_ui.dart';

/// Serveur de démo qu'on peut « débrancher ».
class _Flaky extends DemoRepository {
  bool down = false;

  Future<T> _net<T>(Future<T> Function() f) => down ? Future.error(ApiFailure('network')) : f();

  @override
  Future<List<Category>> categories() => _net(super.categories);

  @override
  Future<List<Product>> products({int? categoryId, String? query, String? shop, ProductFilter filter = const ProductFilter(), int page = 1}) =>
      _net(() => super.products(categoryId: categoryId, query: query, shop: shop, filter: filter, page: page));

  @override
  Future<List<Product>> bestSellers() => _net(super.bestSellers);

  @override
  Future<List<Review>> reviews(String productSlug) => _net(() => super.reviews(productSlug));

  @override
  Future<List<PlacedOrder>> orders() => _net(super.orders);
}

const _address = DeliveryAddress(neighborhood: 'Pluba', landmark: 'Perto da escola', phone: '+245955123456', latitude: 11.87, longitude: -15.59, hasWhatsapp: true);

void main() {
  test('catalogue, recherche, avis et commandes relus sans réseau, après redémarrage', () async {
    final store = MemoryStore();
    final server = _Flaky();
    final first = OfflineRepository(server, store);
    final all = await first.products();
    await first.categories();
    await first.products(categoryId: 3);
    await first.reviews('creme-karite');
    final cream = all.firstWhere((p) => p.slug == 'creme-karite');
    await server.placeOrder([CartLine(product: cream, variant: cream.variants.first, quantity: 1)], _address, PaymentMethod.cashOnDelivery, 1000, idempotencyKey: 'k');
    await first.orders();
    expect(first.offline.value, isFalse);

    // l'app est relancée sans réseau
    server.down = true;
    final again = OfflineRepository(server, store);
    expect((await again.products()).length, all.length);
    expect(again.offline.value, isTrue);
    expect((await again.categories()).length, 4);
    expect((await again.products(categoryId: 3)).map((p) => p.slug), contains('creme-karite'));
    expect((await again.products(query: 'KARITE')).map((p) => p.slug), ['creme-karite']);
    expect((await again.products(categoryId: 2)).every((p) => p.categoryId == 2), isTrue, reason: 'catégorie jamais ouverte : filtrée dans les produits connus');
    expect((await again.reviews('creme-karite')).first.author, 'Fatumata C.');
    expect((await again.orders()).single.items.single.name, 'Creme corporal karité');

    // les produits d'une même boutique partagent la même boutique (panier regroupé par vendeur)
    final djassi = (await again.products()).where((p) => p.shop.id == 1).map((p) => p.shop).toSet();
    expect(djassi, hasLength(1));

    // le réseau revient
    server.down = false;
    await again.products();
    expect(again.offline.value, isFalse);

    // déconnexion : les commandes (personnelles) sont effacées du téléphone
    await again.logout();
    server.down = true;
    expect(() => again.orders(), throwsA(isA<ApiFailure>()));
  });


  testWidgets('accueil : bandeau hors ligne, ou message au tout premier lancement', (tester) async {
    tester.view.physicalSize = const Size(420, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final server = _Flaky()..down = true;
    final repo = OfflineRepository(server, MemoryStore());
    final state = AppState(repo);

    await tester.pumpWidget(KumpraApp(state: state));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home_failed')), findsOneWidget);
    expect(find.textContaining('primeira vez'), findsOneWidget);

    server.down = false;
    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();
    expect(find.byType(ProductCard), findsWidgets);
    expect(state.offline, isFalse);

    // « Simular sem rede » : bandeau, produits toujours là (copie du téléphone)
    state.toggleOffline();
    await tester.pumpAndSettle();
    expect(find.textContaining('Estamos a mostrar os produtos guardados'), findsOneWidget);
  });
}
