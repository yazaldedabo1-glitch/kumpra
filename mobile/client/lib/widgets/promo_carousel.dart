import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../theme.dart';

/// Couleur « #RRGGBB » de l'admin ; vert Kumpra si elle est illisible.
Color bannerColor(String hex) {
  final value = int.tryParse(hex.replaceFirst('#', ''), radix: 16);
  return value == null || hex.length != 7 ? K.verde : Color(0xFF000000 | value);
}

/// Carrousel des promotions en haut de l'accueil : défile seul toutes les 5 s, points en dessous.
class PromoCarousel extends StatefulWidget {
  const PromoCarousel({super.key, required this.banners, required this.onTap});

  final List<PromoBanner> banners;
  final ValueChanged<PromoBanner> onTap;

  static const height = 160.0;

  @override
  State<PromoCarousel> createState() => _PromoCarouselState();
}

class _PromoCarouselState extends State<PromoCarousel> {
  final _controller = PageController();
  Timer? _timer;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _restart();
  }

  @override
  void didUpdateWidget(PromoCarousel old) {
    super.didUpdateWidget(old);
    if (old.banners.length != widget.banners.length) _restart();
  }

  void _restart() {
    _timer?.cancel();
    if (widget.banners.length < 2) return;
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_controller.hasClients) return;
      final next = (_page + 1) % widget.banners.length;
      _controller.animateToPage(next, duration: const Duration(milliseconds: 450), curve: Curves.easeOut);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final banners = widget.banners;
    return Column(key: const Key('promo_carousel'), children: [
      SizedBox(
        height: PromoCarousel.height,
        child: PageView.builder(
          controller: _controller,
          itemCount: banners.length,
          onPageChanged: (i) => setState(() => _page = i),
          itemBuilder: (context, i) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: _BannerCard(banner: banners[i], onTap: () => widget.onTap(banners[i])),
          ),
        ),
      ),
      if (banners.length > 1) ...[
        const SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (var i = 0; i < banners.length; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: i == _page ? 18 : 7,
              height: 7,
              decoration: BoxDecoration(color: i == _page ? K.verde : K.linha, borderRadius: BorderRadius.circular(999)),
            ),
        ]),
      ],
    ]);
  }
}

class _BannerCard extends StatelessWidget {
  const _BannerCard({required this.banner, required this.onTap});

  final PromoBanner banner;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final image = banner.imageUrl;
    return Material(
      color: bannerColor(banner.color),
      borderRadius: BorderRadius.circular(K.radiusCard + 2),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: banner.linkType == 'none' ? null : onTap,
        child: Stack(fit: StackFit.expand, children: [
          if (image != null) ...[
            Image.network(image, fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox.shrink()),
            const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(colors: [Color(0x99000000), Color(0x0D000000)]))),
          ] else ...[
            // motif léger dessiné (aucune image à télécharger)
            Positioned(right: -30, top: -30, child: _Circle(size: 140, opacity: .12)),
            Positioned(right: 40, bottom: -50, child: _Circle(size: 110, opacity: .08)),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
              Flexible(child: Text(banner.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800, height: 1.15))),
              if (banner.subtitle != null) ...[
                const SizedBox(height: 4),
                Flexible(child: Text(banner.subtitle!, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 13))),
              ],
              if (banner.cta != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(999)),
                  child: Text(banner.cta!, style: const TextStyle(color: K.noite, fontSize: 12, fontWeight: FontWeight.w700)),
                ),
              ],
            ]),
          ),
        ]),
      ),
    );
  }
}

class _Circle extends StatelessWidget {
  const _Circle({required this.size, required this.opacity});

  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) => Container(width: size, height: size, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: opacity)));
}
