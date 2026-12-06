import 'package:material_ui/material_ui.dart';

import '../l10n.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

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
  late Variant _variant = widget.product.variants.firstWhere((v) => v.stock > 0, orElse: () => widget.product.variants.first);
  int _photo = 0;
  late final Future<List<Review>> _reviews = AppScope.of(context).repository.reviews(widget.product.slug).catchError((_) => <Review>[]);

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    final p = widget.product;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.categoryName),
        actions: [IconButton(onPressed: () {}, icon: const Icon(Icons.share_outlined), tooltip: 'Partilhar')],
      ),
      body: ListView(
        children: [
          SizedBox(
            height: 230,
            child: Stack(
              children: [
                PageView.builder(
                  itemCount: p.photos,
                  onPageChanged: (i) => setState(() => _photo = i),
                  itemBuilder: (_, i) => PhotoPlaceholder(icon: categoryIcon(widget.categoryKey), label: 'foto ${i + 1}/${p.photos}'),
                ),
                Positioned(
                  left: 12,
                  bottom: 12,
                  child: Pill(s.t('real_photo'), icon: Icons.photo_camera_outlined, background: Colors.white),
                ),
                if (p.photos > 1)
                  Positioned(
                    right: 12,
                    bottom: 16,
                    child: Row(
                      children: [
                        for (var i = 0; i < p.photos; i++)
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
                      Text('${ratingText(p.rating!)} · ${p.ratingCount} ${s.t('reviews')}', style: const TextStyle(color: K.cinza, fontSize: 12)),
                    ] else
                      Text(s.t('no_reviews'), style: const TextStyle(color: K.cinza, fontSize: 12)),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(fcfa(_variant.price), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                    if (_variant.compareAtPrice != null) ...[
                      const SizedBox(width: 8),
                      Text(
                        fcfa(_variant.compareAtPrice!),
                        style: const TextStyle(color: K.cinza, decoration: TextDecoration.lineThrough),
                      ),
                    ],
                  ],
                ),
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
                          backgroundColor: Colors.white,
                          selectedColor: Colors.white,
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
                Text(p.description, style: const TextStyle(color: K.cinza)),
                const SizedBox(height: 10),
                KBox(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(p.shop.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                          ),
                          const Icon(Icons.check, size: 16, color: K.verde),
                          Text(
                            ' ${s.t('verified')}',
                            style: const TextStyle(color: K.verde, fontWeight: FontWeight.w700),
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
                              const WidgetSpan(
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
                        style: const TextStyle(color: K.cinza, fontSize: 12),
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
                          const Icon(Icons.two_wheeler_outlined, size: 18, color: K.verde),
                          const SizedBox(width: 6),
                          Expanded(child: Text(s.t('delivery_bissau'))),
                          Text(fcfa(1000), style: const TextStyle(fontWeight: FontWeight.w700)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(s.t('delivery_note'), style: const TextStyle(color: K.cinza, fontSize: 12)),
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
                    if (snap.connectionState != ConnectionState.done) return const LinearProgressIndicator(color: K.verde, minHeight: 2);
                    if (list.isEmpty) return Text(s.t('no_reviews'), style: const TextStyle(color: K.cinza));
                    return Column(
                      children: [for (final r in list.take(5)) _ReviewTile(review: r, s: s)],
                    );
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
                    style: const TextStyle(color: K.cinza, fontSize: 11),
                  ),
              ],
            ),
            if (review.comment != null && review.comment!.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(review.comment!)),
            const SizedBox(height: 2),
            Row(
              children: [
                const Icon(Icons.verified_outlined, size: 12, color: K.verde),
                const SizedBox(width: 3),
                Text(s.t('verified_buyer'), style: const TextStyle(color: K.verde, fontSize: 11)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
