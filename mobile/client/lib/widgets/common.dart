import 'package:cached_network_image/cached_network_image.dart';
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
            Icon(icon, color: K.placeholderInk, size: 28),
            if (label != null) Text(label!, style: TextStyle(color: K.cinza, fontSize: 11)),
          ]),
        ),
      ),
    );
  }
}

/// Vraie photo d'un produit, gardée en cache sur le téléphone : une photo déjà vue ne recoûte pas de données.
/// L'image est décodée à la taille affichée (mémoire des Android d'entrée de gamme).
/// [preview] : miniature déjà en cache montrée pendant le chargement de la grande photo.
/// Sans adresse, ou si le réseau échoue, on garde les rayures avec l'icône de la catégorie.
class ProductImage extends StatelessWidget {
  const ProductImage({super.key, required this.url, required this.icon, this.preview, this.radius = 0, this.fit = BoxFit.cover});

  final String? url;
  final String? preview;
  final IconData icon;
  final double radius;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final fallback = PhotoPlaceholder(icon: icon, radius: radius);
    if (url == null || url!.isEmpty) return fallback;
    return LayoutBuilder(builder: (context, box) {
      final ratio = MediaQuery.devicePixelRatioOf(context);
      final width = box.maxWidth.isFinite ? (box.maxWidth * ratio).round() : null;
      Widget loading(BuildContext context, String _) => preview == null || preview == url
          ? fallback
          : CachedNetworkImage(imageUrl: preview!, fit: fit, memCacheWidth: width, errorWidget: (_, _, _) => fallback, placeholder: (_, _) => fallback);
      return ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: CachedNetworkImage(
          imageUrl: url!,
          fit: fit,
          memCacheWidth: width,
          fadeInDuration: const Duration(milliseconds: 150),
          placeholder: loading,
          errorWidget: (_, _, _) => fallback,
        ),
      );
    });
  }
}

class _StripesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = K.placeholder);
    final stripe = Paint()
      ..color = K.placeholder2
      ..strokeWidth = 10;
    for (double x = -size.height; x < size.width; x += 28) {
      canvas.drawLine(Offset(x, size.height), Offset(x + size.height, 0), stripe);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true; // couleurs du thème
}

/// Icône d'une catégorie : clé choisie par l'admin, ou slug des catégories de départ.
IconData categoryIcon(String key) => switch (key) {
      'phone' || 'telemoveis' => Icons.smartphone_outlined,
      'moda' => Icons.checkroom_outlined,
      'beleza' || 'cosmeticos' => Icons.spa_outlined,
      'casa' || 'eletrodomesticos' => Icons.blender_outlined,
      'cozinha' => Icons.soup_kitchen_outlined,
      'comida' => Icons.local_grocery_store_outlined,
      'bebe' => Icons.child_friendly_outlined,
      'desporto' => Icons.sports_soccer_outlined,
      'informatica' => Icons.laptop_outlined,
      'ferramentas' => Icons.build_outlined,
      'livros' => Icons.menu_book_outlined,
      'auto' => Icons.directions_car_outlined,
      'saude' => Icons.medical_services_outlined,
      'presentes' => Icons.card_giftcard_outlined,
      _ => Icons.category_outlined,
    };

class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.icon, Color? background, Color? color}) : _background = background, _color = color;

  final String text;
  final IconData? icon;
  final Color? _background;
  final Color? _color;
  Color get background => _background ?? K.verdeClaro;
  Color get color => _color ?? K.verde;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(999)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 14, color: color), const SizedBox(width: 4)],
        Flexible(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600))),
      ]),
    );
  }
}

class KBox extends StatelessWidget {
  const KBox({super.key, required this.child, this.padding = const EdgeInsets.all(12), this.onTap});

  final Widget child;
  final EdgeInsets padding;

  /// Boîte touchable (ex. boutique sur la fiche produit) : effet d'encre et flèche à droite.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    if (onTap == null) {
      return Container(
        padding: padding,
        decoration: BoxDecoration(color: K.surface, border: Border.all(color: K.linha), borderRadius: BorderRadius.circular(K.radiusCard)),
        child: child,
      );
    }
    return Material(
      color: K.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(K.radiusCard), side: BorderSide(color: K.linha)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: padding,
          child: Row(children: [Expanded(child: child), Icon(Icons.chevron_right, color: K.cinza)]),
        ),
      ),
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
      decoration: BoxDecoration(color: K.surface, border: Border(top: BorderSide(color: K.linha))),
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
  const ProductCard({
    super.key,
    required this.product,
    required this.categoryKey,
    required this.onTap,
    this.favorite,
    this.onFavorite,
    this.outOfStockLabel,
    this.onAdd,
    this.cartQuantity = 0,
    this.stockLeftLabel,
  });

  final Product product;
  final String categoryKey;
  final VoidCallback onTap;

  /// Cœur « pour plus tard » sur la photo (absent si null).
  final bool? favorite;
  final VoidCallback? onFavorite;

  /// Libellé « Esgotado » posé sur la photo quand plus rien n'est en stock.
  final String? outOfStockLabel;

  /// Bouton rond « + » sur la photo : ajoute au panier sans ouvrir la fiche (absent si null).
  /// Si le produit est déjà au panier, le bouton montre la quantité.
  final VoidCallback? onAdd;
  final int cartQuantity;

  /// « Restam {n} » quand il en reste peu (3 ou moins) ; absent si null.
  final String Function(int left)? stockLeftLabel;

  /// Plus forte réduction parmi les variantes, en % (null : pas de prix barré).
  static int? discountPercent(Product p) {
    int? best;
    for (final v in p.variants) {
      final before = v.compareAtPrice;
      if (before == null || before <= v.price) continue;
      final pct = ((before - v.price) * 100 / before).round();
      if (pct > 0 && (best == null || pct > best)) best = pct;
    }
    return best;
  }

  /// Hauteur d'une carte : photo + quatre lignes de texte, selon la taille de police du téléphone.
  static double height(BuildContext context) => 104 + 18 + MediaQuery.textScalerOf(context).scale(84);

  @override
  Widget build(BuildContext context) {
    final variant = product.variants.first;
    final discount = discountPercent(product);
    final left = product.variants.fold(0, (sum, v) => sum + (v.stock > 0 ? v.stock : 0));
    return Material(
      color: K.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(K.radiusCard), side: BorderSide(color: K.linha)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(
            height: 104,
            child: Stack(fit: StackFit.expand, children: [
              ProductImage(url: product.thumbUrl, icon: categoryIcon(categoryKey)),
              if (discount != null)
                Positioned(left: 6, top: 6, child: _StockTag(key: Key('discount_${product.id}'), text: '-$discount %', color: K.caju)),
              if (!product.inStock)
                Positioned(left: 6, bottom: 6, child: _StockTag(text: outOfStockLabel ?? '', color: K.terra))
              else if (stockLeftLabel != null && left <= 3)
                Positioned(left: 6, bottom: 6, child: _StockTag(key: Key('stock_left_${product.id}'), text: stockLeftLabel!(left), color: K.terra)),
              if (onAdd != null && product.inStock)
                Positioned(
                  right: 6,
                  bottom: 6,
                  child: Material(
                    color: cartQuantity > 0 ? K.verdeEscuro : K.verde,
                    shape: const CircleBorder(side: BorderSide(color: Colors.white, width: 2)),
                    child: InkWell(
                      key: Key('quick_add_${product.id}'),
                      customBorder: const CircleBorder(),
                      onTap: onAdd,
                      child: SizedBox(
                        width: 34,
                        height: 34,
                        child: Center(
                          child: cartQuantity > 0
                              ? Text('$cartQuantity', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14))
                              : const Icon(Icons.add, color: Colors.white, size: 20),
                        ),
                      ),
                    ),
                  ),
                ),
              if (favorite != null)
                Positioned(
                  right: 2,
                  top: 2,
                  child: IconButton(
                    key: Key('fav_${product.id}'),
                    onPressed: onFavorite,
                    icon: Icon(favorite! ? Icons.favorite : Icons.favorite_border, color: favorite! ? K.terra : K.cinza),
                    style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: 0.85), minimumSize: const Size(36, 36), padding: EdgeInsets.zero),
                  ),
                ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(product.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
              const SizedBox(height: 2),
              // une seule ligne même sur une carte étroite ou avec une grande police : le prix rétrécit au besoin
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(fcfa(product.priceFrom), maxLines: 1, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              ),
              if (variant.compareAtPrice != null)
                Text(fcfa(variant.compareAtPrice!), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, color: K.cinza, decoration: TextDecoration.lineThrough)),
              const SizedBox(height: 2),
              Row(children: [
                Icon(Icons.check, size: 12, color: K.verde),
                const SizedBox(width: 2),
                Expanded(child: Text('${product.shop.name} · ${product.shop.neighborhood}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, color: K.cinza))),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _StockTag extends StatelessWidget {
  const _StockTag({super.key, required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => text.isEmpty
      ? const SizedBox.shrink()
      : Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(999)),
          child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
        );
}

/// Étoiles de note (1 à 5) ; avec [onTap], les étoiles se touchent pour noter.
class Stars extends StatelessWidget {
  const Stars({super.key, required this.value, this.size = 16, this.onTap});

  final double value;
  final double size;
  final ValueChanged<int>? onTap;

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      for (var i = 1; i <= 5; i++)
        GestureDetector(
          key: onTap == null ? null : Key('star_$i'),
          onTap: onTap == null ? null : () => onTap!(i),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: onTap == null ? 0 : 4),
            child: Icon(
              value >= i ? Icons.star_rounded : (value >= i - 0.5 ? Icons.star_half_rounded : Icons.star_outline_rounded),
              size: size,
              color: K.caju,
            ),
          ),
        ),
    ]);
  }
}

/// « 4,5 » avec virgule décimale.
String ratingText(double value) => value.toStringAsFixed(1).replaceAll('.', ',');
