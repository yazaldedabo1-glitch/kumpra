import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kumpra_client/data/demo_repository.dart';
import 'package:kumpra_client/data/local_store.dart';
import 'package:kumpra_client/main.dart';
import 'package:kumpra_client/models.dart';
import 'package:kumpra_client/screens/product_screen.dart';
import 'package:kumpra_client/state/app_state.dart';

void main() {
  test('les favoris restent sur le téléphone et suivent le compte une fois connecté', () async {
    final store = MemoryStore();
    final repo = DemoRepository();
    final state = AppState(repo, store: store);
    final products = await repo.products();

    expect(state.toggleFavorite(products[0]), isTrue);
    expect(state.toggleFavorite(products[1]), isTrue);
    expect(state.toggleFavorite(products[0]), isFalse);
    expect(state.favorites.map((p) => p.id), [products[1].id]);

    // relu après redémarrage
    expect(AppState(DemoRepository(), store: store).favorites.map((p) => p.id), [products[1].id]);

    // connexion : les favoris du téléphone sont envoyés au compte
    await state.signIn('955123456', DemoRepository.demoCode);
    await Future<void>.delayed(Duration.zero);
    expect((await repo.favorites()).map((p) => p.id), [products[1].id]);
  });

  test('un produit relu met à jour le stock des favoris et du panier sans casser le regroupement', () async {
    final repo = DemoRepository();
    final state = AppState(repo);
    final p = (await repo.products()).first;
    state.toggleFavorite(p);
    state.add(p, p.variants.first);
    final shop = state.cart.first.product.shop;

    final fresh = Product(id: p.id, slug: p.slug, name: p.name, description: p.description, categoryId: p.categoryId,
        shop: Shop(id: p.shop.id, name: p.shop.name, neighborhood: '', rating: 0, reviews: 0, sales: 0, whatsapp: ''),
        variants: [for (final v in p.variants) Variant(id: v.id, label: v.label, price: v.price, stock: 1)], photos: p.photos);
    state.updateProduct(fresh);

    expect(state.favorites.first.variants.first.stock, 1);
    expect(state.cart.first.variant.stock, 1);
    expect(identical(state.cart.first.product.shop, shop), isTrue);
    expect(state.add(state.cart.first.product, state.cart.first.variant), isFalse); // plus de stock pour un deuxième
  });

  testWidgets('fiche produit : cœur pour garder, stock affiché, écran Favoritos', (tester) async {
    final state = AppState(DemoRepository());
    await tester.pumpWidget(KumpraApp(state: state));
    await tester.pumpAndSettle();
    final p = (await state.repository.products()).first;

    Navigator.of(tester.element(find.text('Início'))).push(MaterialPageRoute<void>(builder: (_) => ProductScreen(product: p, categoryName: 'Telemóveis', categoryKey: 'phone')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('stock')), findsOneWidget);
    expect(find.textContaining('Stock atualizado agora'), findsOneWidget);

    await tester.tap(find.byKey(const Key('favorite')));
    await tester.pump();
    expect(state.isFavorite(p), isTrue);
    expect(find.byIcon(Icons.favorite), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open_favorites')));
    await tester.pumpAndSettle();
    expect(find.text('Favoritos (1)'), findsOneWidget);
    expect(find.text(p.name), findsOneWidget);
  });
}
