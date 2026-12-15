import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n.dart';
import '../models.dart';
import '../share.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/product_row.dart';
import 'favorites_screen.dart';
import 'shop_screen.dart';

/// Écran 2 « Ficha de produto ».
class ProductScreen extends StatefulWidget {
  const ProductScreen({super.key, required this.product, required this.categoryName, required this.categoryKey});

  final Product product;
  final String categoryName;
  final String categoryKey;

  @override
  State<ProductScreen> createState() => _ProductScreenState();
}

class _ProductScreenState extends State<ProductScreen> {
  /// Produit affiché, relu au serveur à l'ouverture puis toutes les 30 secondes (stock en temps réel).
  late Product _product = widget.product;
  late Variant _variant = _product.variants.firstWhere((v) => v.stock > 0, orElse: () => _product.variants.first);
  int _photo = 0;
  late final Future<List<Review>> _reviews = AppScope.of(context).repository.reviews(widget.product.slug).catchError((_) => <Review>[]);

  /// « Produtos semelhantes » : même catégorie, en stock, du prix le plus proche au plus éloigné.
  late final Future<List<Product>> _similar = AppScope.of(context).repository.products(categoryId: widget.product.categoryId).then((list) {
    final price = widget.product.priceFrom;
    final others = [for (final p in list) if (p.id != widget.product.id && p.inStock) p]..sort((a, b) => (a.priceFrom - price).abs().compareTo((b.priceFrom - price).abs()));
    return others.take(10).toList();
  }).catchError((_) => <Product>[]);

  /// « Mais desta loja » : les autres produits en stock de la même boutique.
  late final Future<List<Product>> _sameShop = widget.product.shop.slug.isEmpty
      ? Future.value(const <Product>[])
      : AppScope.of(context).repository.products(shop: widget.product.shop.slug).then((list) => [for (final p in list) if (p.id != widget.product.id && p.inStock) p].take(10).toList()).catchError((_) => <Product>[]);
  Timer? _timer;
  bool _fresh = false;

  static const refreshEvery = Duration(seconds: 30);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) AppScope.of(context).addRecent(widget.product);
      _refresh();
    });
    _timer = Timer.periodic(refreshEvery, (_) => _refresh());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    final app = AppScope.of(context);
    try {
      final fresh = await app.repository.product(widget.product.slug);
      if (!mounted || fresh.variants.isEmpty) return;
      app.updateProduct(fresh);
      setState(() {
        _product = fresh;
        _fresh = true;
        final same = fresh.variants.where((v) => v.id == _variant.id).firstOrNull;
        _variant = same != null && same.stock > 0 ? same : fresh.variants.firstWhere((v) => v.stock > 0, orElse: () => same ?? fresh.variants.first);
      });
    } catch (_) {
      // hors ligne : on garde le dernier stock connu
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    final p = _product;
    final favorite = app.isFavorite(p);
    // vraies photos du vendeur ; en mode démo, des emplacements rayés (au moins un)
    final photoCount = p.images.isNotEmpty ? p.images.length : (p.photos > 0 ? p.photos : 1);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.categoryName),
        actions: [
          IconButton(
            key: const Key('favorite'),
            onPressed: () => toggleFavoriteWithNotice(context, p),
            icon: Icon(favorite ? Icons.favorite : Icons.favorite_border, color: favorite ? K.terra : null),
            tooltip: s.t(favorite ? 'favorite_remove' : 'favorite_add'),
          ),
          IconButton(
            key: const Key('share'),
            onPressed: () => launchUrl(whatsappShareUri(productShareText(p, app.locale)), mode: LaunchMode.externalApplication),
            icon: const Icon(Icons.share_outlined),
            tooltip: s.t('share_whatsapp'),
          ),
        ],
      ),
      body: ListView(
        children: [
          SizedBox(
            height: 230,
            child: Stack(
              children: [
                PageView.builder(
                  itemCount: photoCount,
                  onPageChanged: (i) => setState(() => _photo = i),
                  itemBuilder: (_, i) => p.images.isEmpty
                      ? PhotoPlaceholder(icon: categoryIcon(widget.categoryKey), label: 'foto ${i + 1}/$photoCount')
                      // grande photo ; la miniature déjà vue dans la liste s'affiche en attendant
                      : ProductImage(url: p.images[i].url, preview: p.images[i].thumbUrl, icon: categoryIcon(widget.categoryKey)),
                ),
                Positioned(
                  left: 12,
                  bottom: 12,
                  child: Pill(s.t('real_photo'), icon: Icons.photo_camera_outlined, background: Colors.white),
                ),
                if (photoCount > 1)
                  Positioned(
                    right: 12,
                    bottom: 16,
                    child: Row(
                      children: [
                        for (var i = 0; i < photoCount; i++)
                          Container(
                            width: 7,
                            height: 7,
                            margin: const EdgeInsets.only(left: 4),
                            decoration: BoxDecoration(shape: BoxShape.circle, color: i == _photo ? K.verde : Colors.white),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(K.screen, 12, K.screen, K.screen),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Row(
                  key: const Key('product_rating'),
                  children: [
                    if (p.rating != null) ...[
                      Stars(value: p.rating!),
                      const SizedBox(width: 4),
                      Text('${ratingText(p.rating!)} · ${p.ratingCount} ${s.t('reviews')}', style: TextStyle(color: K.cinza, fontSize: 12)),
                    ] else
                      Text(s.t('no_reviews'), style: TextStyle(color: K.cinza, fontSize: 12)),
                  ],
                ),
                const SizedBox(height: 4),
                // à la ligne sur un petit écran ou avec une grande police, plutôt que de déborder
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.end,
                  spacing: 8,
                  children: [
                    Text(fcfa(_variant.price), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                    if (_variant.compareAtPrice != null)
                      Text(
                        fcfa(_variant.compareAtPrice!),
                        style: TextStyle(color: K.cinza, decoration: TextDecoration.lineThrough),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                _StockLine(stock: _variant.stock, fresh: _fresh, s: s),
                const SizedBox(height: 10),
                if (p.variants.length > 1)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final v in p.variants)
                        ChoiceChip(
                          label: Text(v.stock > 0 ? v.label : '${v.label} · ${s.t('out_of_stock')}'),
                          selected: v.id == _variant.id,
                          onSelected: v.stock > 0 ? (_) => setState(() => _variant = v) : null,
                          showCheckmark: false,
                          backgroundColor: K.surface,
                          selectedColor: K.surface,
                          labelStyle: TextStyle(
                            color: v.id == _variant.id ? K.verde : K.noite,
                            fontWeight: v.id == _variant.id ? FontWeight.w700 : FontWeight.w400,
                          ),
                          side: BorderSide(color: v.id == _variant.id ? K.verde : K.linha, width: 2),
                          shape: const StadiumBorder(),
                        ),
                    ],
                  ),
                const SizedBox(height: 10),
                Text(p.description, style: TextStyle(color: K.cinza)),
                const SizedBox(height: 10),
                // touchée : page de la boutique (tous ses produits, avis, WhatsApp)
                KBox(
                  key: const Key('open_shop'),
                  onTap: p.shop.slug.isEmpty ? null : () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ShopScreen(shop: p.shop))),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(p.shop.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                          ),
                          Icon(Icons.check, size: 16, color: K.verde),
                          Text(
                            ' ${s.t('verified')}',
                            style: TextStyle(color: K.verde, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(text: p.shop.neighborhood),
                            // note de la boutique seulement si elle est connue (la liste de l'API ne la donne pas)
                            if (p.shop.reviews > 0) ...[
                              const TextSpan(text: ' · '),
                              WidgetSpan(
                                alignment: PlaceholderAlignment.middle,
                                child: Icon(Icons.star_rounded, size: 14, color: K.caju),
                              ),
                              TextSpan(
                                text:
                                    ' ${ratingText(p.shop.rating)} (${p.shop.reviews} ${s.t('reviews')})${p.shop.sales > 0 ? ' · ${p.shop.sales} ${s.t('sales')}' : ''}',
                              ),
                            ],
                          ],
                        ),
                        style: TextStyle(color: K.cinza, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                KBox(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.two_wheeler_outlined, size: 18, color: K.verde),
                          const SizedBox(width: 6),
                          Expanded(child: Text(s.t('delivery_bissau'))),
                          Text(fcfa(1000), style: const TextStyle(fontWeight: FontWeight.w700)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Builder(builder: (context) {
                        final app = AppScope.of(context);
                        final eta = app.deliveryEstimate;
                        final range = durationRange(eta.min, eta.max);
                        final place = app.address?.neighborhood;
                        return Text(
                          place == null ? s.tf('delivery_note', {'range': range}) : s.tf('delivery_note_at', {'place': place, 'range': range}),
                          key: const Key('delivery_eta'),
                          style: TextStyle(color: K.cinza, fontSize: 12),
                        );
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: K.gap),
                Text(s.t('reviews_title'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                FutureBuilder<List<Review>>(
                  future: _reviews,
                  builder: (context, snap) {
                    final list = snap.data ?? const <Review>[];
                    if (snap.connectionState != ConnectionState.done) return LinearProgressIndicator(color: K.verde, minHeight: 2);
                    if (list.isEmpty) return Text(s.t('no_reviews'), style: TextStyle(color: K.cinza));
                    return Column(
                      children: [for (final r in list.take(5)) _ReviewTile(review: r, s: s)],
                    );
                  },
                ),
                for (final (key, title, icon, future) in [
                  ('similar_products', s.t('similar_products'), Icons.auto_awesome_outlined, _similar),
                  ('same_shop_products', s.tf('more_from_shop', {'shop': _product.shop.name}), Icons.storefront_outlined, _sameShop),
                ])
                  FutureBuilder<List<Product>>(
                    future: future,
                    builder: (context, snap) {
                      final list = snap.data ?? const <Product>[];
                      if (list.isEmpty) return const SizedBox.shrink();
                      return Padding(padding: const EdgeInsets.only(top: 20), child: ProductRow(key: Key(key), title: title, icon: icon, products: list));
                    },
                  ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomBar(
        children: [
          FilledButton(
            onPressed: _variant.stock > 0
                ? () {
                    final ok = app.add(p, _variant);
                    ScaffoldMessenger.of(context)
                      ..clearSnackBars()
                      ..showSnackBar(
                        SnackBar(
                          content: Text(ok ? s.t('added') : s.t('out_of_stock')),
                          duration: const Duration(seconds: 4),
                          behavior: SnackBarBehavior.floating,
                          backgroundColor: ok ? K.verdeEscuro : K.terra,
                        ),
                      );
                  }
                : null,
            child: Text(_variant.stock > 0 ? s.t('add_to_cart') : s.t('out_of_stock')),
          ),
          OutlinedButton.icon(
            onPressed: () {},
            style: OutlinedButton.styleFrom(
              foregroundColor: K.whatsapp,
              side: const BorderSide(color: K.whatsapp, width: 2),
            ),
            icon: const Icon(Icons.chat_outlined),
            label: Text(s.t('ask_whatsapp')),
          ),
        ],
      ),
    );
  }
}

/// Stock de la variante choisie : épuisé, presque épuisé (5 ou moins) ou quantité disponible.
class _StockLine extends StatelessWidget {
  const _StockLine({required this.stock, required this.fresh, required this.s});

  final int stock;
  final bool fresh;
  final S s;

  @override
  Widget build(BuildContext context) {
    final (text, color, icon) = stock <= 0
        ? (s.t('out_of_stock'), K.terra, Icons.block)
        : stock <= 5
            ? (s.tf('stock_left', {'n': stock}), K.terra, Icons.local_fire_department_outlined)
            : (s.tf('stock_in', {'n': stock}), K.verde, Icons.inventory_2_outlined);
    return Row(key: const Key('stock'), children: [
      Icon(icon, size: 16, color: color),
      const SizedBox(width: 4),
      Text(text, style: TextStyle(color: color, fontWeight: FontWeight.w700)),
      if (fresh) ...[
        const SizedBox(width: 8),
        Flexible(child: Text('· ${s.t('stock_live')}', overflow: TextOverflow.ellipsis, style: TextStyle(color: K.cinza, fontSize: 11))),
      ],
    ]);
  }
}

class _ReviewTile extends StatelessWidget {
  const _ReviewTile({required this.review, required this.s});

  final Review review;
  final S s;

  @override
  Widget build(BuildContext context) {
    final d = review.date;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: KBox(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Stars(value: review.rating.toDouble(), size: 14),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(review.author, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                ),
                if (d != null)
                  Text(
                    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}',
                    style: TextStyle(color: K.cinza, fontSize: 11),
                  ),
              ],
            ),
            if (review.comment != null && review.comment!.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(review.comment!)),
            const SizedBox(height: 2),
            Row(
              children: [
                Icon(Icons.verified_outlined, size: 12, color: K.verde),
                const SizedBox(width: 3),
                Text(s.t('verified_buyer'), style: TextStyle(color: K.verde, fontSize: 11)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
