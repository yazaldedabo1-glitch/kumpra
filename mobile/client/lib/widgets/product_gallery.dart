import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../l10n.dart';
import '../models.dart';
import '../theme.dart';
import 'common.dart';

/// Galerie de la fiche produit : toutes les photos du vendeur, en entier (jamais recadrées),
/// qu'on fait défiler du doigt. Compteur « 2/5 », points, et une rangée de miniatures pour sauter
/// directement à une photo. Un appui ouvre la photo en plein écran, avec zoom.
/// Sans photo (mode démo), des emplacements rayés numérotés.
class ProductGallery extends StatefulWidget {
  const ProductGallery({super.key, required this.images, required this.placeholderCount, required this.icon, required this.s});

  final List<ProductPhoto> images;

  /// nombre d'emplacements rayés quand le produit n'a pas encore de vraie photo
  final int placeholderCount;
  final IconData icon;
  final S s;

  @override
  State<ProductGallery> createState() => _ProductGalleryState();
}

class _ProductGalleryState extends State<ProductGallery> {
  final _controller = PageController();
  int _index = 0;

  int get _count => widget.images.isNotEmpty ? widget.images.length : math.max(1, widget.placeholderCount);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _goTo(int i) {
    if (!_controller.hasClients) return;
    _controller.animateToPage(i, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
  }

  Future<void> _openFullscreen(int i) async {
    final back = await Navigator.of(context).push<int>(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => FullscreenGallery(images: widget.images, initial: i, icon: widget.icon, s: widget.s),
    ));
    if (back != null && back != _index && mounted) _controller.jumpToPage(back);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final count = _count;
    return Column(
      key: const Key('gallery'),
      children: [
        LayoutBuilder(builder: (context, box) {
          // carré, sans dépasser 360 px de haut pour laisser voir le prix sur un petit écran
          final height = math.min(box.maxWidth, 360.0);
          return SizedBox(
            height: height,
            child: Stack(
              children: [
                Positioned.fill(
                  child: ColoredBox(
                    // fond blanc : les photos de produits sont presque toujours sur fond clair
                    color: Colors.white,
                    child: PageView.builder(
                      key: const Key('gallery_pages'),
                      controller: _controller,
                      itemCount: count,
                      onPageChanged: (i) => setState(() => _index = i),
                      itemBuilder: (_, i) => widget.images.isEmpty
                          ? PhotoPlaceholder(icon: widget.icon, label: 'foto ${i + 1}/$count')
                          : Semantics(
                              button: true,
                              label: s.t('photo_zoom'),
                              child: GestureDetector(
                                key: Key('gallery_photo_$i'),
                                onTap: () => _openFullscreen(i),
                                child: ProductImage(
                                  url: widget.images[i].url,
                                  preview: widget.images[i].thumbUrl,
                                  icon: widget.icon,
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                    ),
                  ),
                ),
                Positioned(
                  left: 12,
                  bottom: 12,
                  child: Pill(s.t('real_photo'), icon: Icons.photo_camera_outlined, background: Colors.white),
                ),
                if (count > 1) ...[
                  Positioned(
                    right: 12,
                    top: 12,
                    child: Container(
                      key: const Key('gallery_counter'),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(12)),
                      child: Text('${_index + 1}/$count', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                    ),
                  ),
                  Positioned(
                    right: 12,
                    bottom: 18,
                    child: Row(
                      children: [
                        for (var i = 0; i < count; i++)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: i == _index ? 16 : 7,
                            height: 7,
                            margin: const EdgeInsets.only(left: 4),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(4),
                              color: i == _index ? K.verde : Colors.black26,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          );
        }),
        if (widget.images.length > 1)
          SizedBox(
            height: 64,
            child: ListView.separated(
              key: const Key('gallery_thumbs'),
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(K.screen, 8, K.screen, 0),
              itemCount: widget.images.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) => Semantics(
                button: true,
                selected: i == _index,
                label: s.tf('photo_n', {'n': i + 1}),
                child: GestureDetector(
                  key: Key('gallery_thumb_$i'),
                  onTap: () => _goTo(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 56,
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: i == _index ? K.verde : K.linha, width: i == _index ? 2 : 1),
                    ),
                    child: ProductImage(url: widget.images[i].thumbUrl, icon: widget.icon, radius: 6, fit: BoxFit.contain),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Photos en plein écran sur fond noir : on fait défiler, on pince pour zoomer.
/// Renvoie la photo regardée en dernier, pour que la fiche s'y place au retour.
class FullscreenGallery extends StatefulWidget {
  const FullscreenGallery({super.key, required this.images, required this.initial, required this.icon, required this.s});

  final List<ProductPhoto> images;
  final int initial;
  final IconData icon;
  final S s;

  @override
  State<FullscreenGallery> createState() => _FullscreenGalleryState();
}

class _FullscreenGalleryState extends State<FullscreenGallery> {
  late final _controller = PageController(initialPage: widget.initial);
  late int _index = widget.initial;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.images.length;
    return PopScope<int>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(_index);
      },
      child: Scaffold(
        key: const Key('gallery_fullscreen'),
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          leading: IconButton(
            key: const Key('gallery_close'),
            icon: const Icon(Icons.close),
            tooltip: widget.s.t('photo_close'),
            onPressed: () => Navigator.of(context).pop(_index),
          ),
          title: count > 1 ? Text('${_index + 1}/$count', style: const TextStyle(color: Colors.white)) : null,
        ),
        body: PageView.builder(
          controller: _controller,
          itemCount: count,
          onPageChanged: (i) => setState(() => _index = i),
          itemBuilder: (_, i) => InteractiveViewer(
            minScale: 1,
            maxScale: 4,
            child: Center(
              child: ProductImage(url: widget.images[i].url, preview: widget.images[i].thumbUrl, icon: widget.icon, fit: BoxFit.contain),
            ),
          ),
        ),
      ),
    );
  }
}
