import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kumpra_client/models.dart';
import 'package:kumpra_client/widgets/common.dart';

void main() {
  const shop = Shop(id: 1, name: 'Loja', neighborhood: 'Bairro', rating: 0, reviews: 0, sales: 0, whatsapp: '');
  const variant = Variant(id: 1, label: 'Única', price: 5000, stock: 3);

  test("les photos de l'API sont lues et gardées dans le cache hors ligne", () {
    final photos = productPhotosFromJson([
      {'id': 1, 'url': 'https://cdn.kumpra.gw/p/1.webp', 'thumb_url': 'https://cdn.kumpra.gw/p/1_thumb.webp'},
      {'id': 2, 'url': 'https://cdn.kumpra.gw/p/2.webp'}, // sans miniature : la grande sert aussi de miniature
      {'id': 3, 'url': ''}, // ignorée
    ]);
    expect(photos.map((p) => p.thumbUrl), ['https://cdn.kumpra.gw/p/1_thumb.webp', 'https://cdn.kumpra.gw/p/2.webp']);
    expect(productPhotosFromJson(null), isEmpty);

    final product = Product(id: 1, slug: 's', name: 'n', description: '', categoryId: 1, shop: shop, variants: const [variant], photos: 2, images: photos);
    final back = productFromJson(Map<String, dynamic>.from(productToJson(product)), {});
    expect(back.images.map((p) => p.url), ['https://cdn.kumpra.gw/p/1.webp', 'https://cdn.kumpra.gw/p/2.webp']);
    expect(back.thumbUrl, 'https://cdn.kumpra.gw/p/1_thumb.webp');
  });

  testWidgets('carte produit : vraie miniature si le vendeur a mis une photo, rayures sinon', (tester) async {
    Widget card(List<ProductPhoto> images) => MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 160,
              child: ProductCard(
                product: Product(id: 1, slug: 's', name: 'Produto', description: '', categoryId: 1, shop: shop, variants: const [variant], photos: images.length, images: images),
                categoryKey: 'phone',
                onTap: () {},
              ),
            ),
          ),
        );

    await tester.pumpWidget(card(const [ProductPhoto(url: 'https://cdn.kumpra.gw/p/1.webp', thumbUrl: 'https://cdn.kumpra.gw/p/1_thumb.webp')]));
    final image = tester.widget<CachedNetworkImage>(find.byType(CachedNetworkImage));
    expect(image.imageUrl, 'https://cdn.kumpra.gw/p/1_thumb.webp');

    await tester.pumpWidget(card(const []));
    expect(find.byType(CachedNetworkImage), findsNothing);
    expect(find.byType(PhotoPlaceholder), findsOneWidget);
  });
}
