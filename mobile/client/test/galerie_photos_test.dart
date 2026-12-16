import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kumpra_client/l10n.dart';
import 'package:kumpra_client/models.dart';
import 'package:kumpra_client/widgets/product_gallery.dart';

void main() {
  const photos = [
    ProductPhoto(url: 'https://cdn.kumpra.gw/p/1.webp', thumbUrl: 'https://cdn.kumpra.gw/p/1_thumb.webp'),
    ProductPhoto(url: 'https://cdn.kumpra.gw/p/2.webp', thumbUrl: 'https://cdn.kumpra.gw/p/2_thumb.webp'),
    ProductPhoto(url: 'https://cdn.kumpra.gw/p/3.webp', thumbUrl: 'https://cdn.kumpra.gw/p/3_thumb.webp'),
  ];

  Widget gallery(List<ProductPhoto> images) => MaterialApp(
        home: Scaffold(
          body: ListView(children: [
            ProductGallery(images: images, placeholderCount: images.length, icon: Icons.smartphone_outlined, s: S('pt')),
          ]),
        ),
      );

  String counter(WidgetTester tester) => tester.widget<Text>(find.descendant(of: find.byKey(const Key('gallery_counter')), matching: find.byType(Text))).data!;

  testWidgets('la photo est affichée en entier, sans recadrage', (tester) async {
    await tester.pumpWidget(gallery([photos.first]));
    final image = tester.widget<CachedNetworkImage>(find.byType(CachedNetworkImage).first);
    expect(image.imageUrl, photos.first.url);
    expect(image.fit, BoxFit.contain);
    // une seule photo : ni compteur ni miniatures
    expect(find.byKey(const Key('gallery_counter')), findsNothing);
    expect(find.byKey(const Key('gallery_thumbs')), findsNothing);
  });

  testWidgets('on fait défiler toutes les photos, du doigt ou par les miniatures', (tester) async {
    await tester.pumpWidget(gallery(photos));
    expect(counter(tester), '1/3');
    expect(find.byKey(const Key('gallery_thumb_2')), findsOneWidget);

    await tester.drag(find.byKey(const Key('gallery_pages')), const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(counter(tester), '2/3');

    await tester.tap(find.byKey(const Key('gallery_thumb_2')));
    await tester.pumpAndSettle();
    expect(counter(tester), '3/3');
  });

  testWidgets('un appui ouvre la photo en plein écran, et le retour garde la photo regardée', (tester) async {
    await tester.pumpWidget(gallery(photos));
    await tester.tap(find.byKey(const Key('gallery_photo_0')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('gallery_fullscreen')), findsOneWidget);
    expect(find.text('1/3'), findsWidgets);

    await tester.drag(find.byType(InteractiveViewer).first, const Offset(-800, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('gallery_close')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('gallery_fullscreen')), findsNothing);
    expect(counter(tester), '2/3');
  });
}
