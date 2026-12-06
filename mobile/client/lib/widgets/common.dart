import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../models.dart';
import '../theme.dart';

class KumpraLogo extends StatelessWidget {
  const KumpraLogo({super.key, this.height = 30, this.white = true});

  final double height;
  final bool white;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(white ? 'assets/logo-blanc.svg' : 'assets/logo.svg', height: height, semanticsLabel: 'Kumpra');
}

/// Emplacement de photo (rayures des maquettes) tant que le produit n'a pas de vraie photo.
class PhotoPlaceholder extends StatelessWidget {
  const PhotoPlaceholder({super.key, required this.icon, this.label, this.radius = 0});

  final IconData icon;
  final String? label;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: CustomPaint(
        painter: _StripesPainter(),
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, color: const Color(0xFFB5AC97), size: 28),
            if (label != null) Text(label!, style: const TextStyle(color: Color(0xFF8F8775), fontSize: 11)),
          ]),
        ),
      ),
    );
  }
}

class _StripesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFEEE8DA));
    final stripe = Paint()
      ..color = const Color(0xFFE6DFCE)
      ..strokeWidth = 10;
    for (double x = -size.height; x < size.width; x += 28) {
      canvas.drawLine(Offset(x, size.height), Offset(x + size.height, 0), stripe);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

IconData categoryIcon(String key) => switch (key) {
      'phone' || 'telemoveis' => Icons.smartphone_outlined,
      'moda' => Icons.checkroom_outlined,
      'beleza' || 'cosmeticos' => Icons.spa_outlined,
      _ => Icons.blender_outlined,
    };

class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.icon, this.background = K.verdeClaro, this.color = K.verde});

  final String text;
  final IconData? icon;
  final Color background;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(999)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 14, color: color), const SizedBox(width: 4)],
        Text(text, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

class KBox extends StatelessWidget {
  const KBox({super.key, required this.child, this.padding = const EdgeInsets.all(12)});

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: K.linha), borderRadius: BorderRadius.circular(K.radiusCard)),
      child: child,
    );
  }
}

class LineRow extends StatelessWidget {
  const LineRow(this.left, this.right, {super.key, this.bold = false});

  final String left;
  final String right;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(fontWeight: bold ? FontWeight.w700 : FontWeight.w400, fontSize: 14);
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(left, style: style), Text(right, style: style)]);
  }
}

/// Barre d'actions collée en bas de l'écran (boutons principaux).
class BottomBar extends StatelessWidget {
  const BottomBar({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(K.screen, 12, K.screen, 12),
      decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: K.linha))),
      child: SafeArea(top: false, child: Column(mainAxisSize: MainAxisSize.min, children: [for (final c in children) Padding(padding: const EdgeInsets.only(bottom: 8), child: c)])),
    );
  }
}

class Steps extends StatelessWidget {
  const Steps({super.key, required this.labels, required this.current});

  final List<String> labels;
  final int current;

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      for (var i = 0; i < labels.length; i++)
        Expanded(
          child: Container(
            margin: EdgeInsets.only(right: i < labels.length - 1 ? 6 : 0),
            padding: const EdgeInsets.only(top: 4),
            decoration: BoxDecoration(border: Border(top: BorderSide(color: i <= current ? K.caju : K.linha, width: 4))),
            child: Text(labels[i], style: TextStyle(fontSize: 11, color: i <= current ? K.noite : K.cinza, fontWeight: i <= current ? FontWeight.w700 : FontWeight.w400)),
          ),
        ),
    ]);
  }
}

class ProductCard extends StatelessWidget {
  const ProductCard({super.key, required this.product, required this.categoryKey, required this.onTap});

  final Product product;
  final String categoryKey;
  final VoidCallback onTap;

  /// Hauteur d'une carte : photo + quatre lignes de texte, selon la taille de police du téléphone.
  static double height(BuildContext context) => 104 + 18 + MediaQuery.textScalerOf(context).scale(84);

  @override
  Widget build(BuildContext context) {
    final variant = product.variants.first;
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(K.radiusCard), side: const BorderSide(color: K.linha)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(height: 104, child: PhotoPlaceholder(icon: categoryIcon(categoryKey))),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(product.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
              const SizedBox(height: 2),
              Text(fcfa(product.priceFrom), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              if (variant.compareAtPrice != null)
                Text(fcfa(variant.compareAtPrice!), style: const TextStyle(fontSize: 11, color: K.cinza, decoration: TextDecoration.lineThrough)),
              const SizedBox(height: 2),
              Row(children: [
                const Icon(Icons.check, size: 12, color: K.verde),
                const SizedBox(width: 2),
                Expanded(child: Text('${product.shop.name} · ${product.shop.neighborhood}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: K.cinza))),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}
