import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n.dart';
import '../models.dart';
import '../share.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/paged_products.dart';

/// Page boutique : qui est le vendeur (quartier, avis, description) et tous ses produits.
/// [shop] : ce qu'on sait déjà (depuis la fiche produit) ; le reste est relu au serveur.
class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key, required this.shop});

  final Shop shop;

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  late Shop _shop = widget.shop;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _refresh();
  }

  bool _asked = false;

  Future<void> _refresh() async {
    if (_asked) return;
    _asked = true;
    try {
      final fresh = await AppScope.of(context).repository.shop(widget.shop.slug);
      if (mounted) setState(() => _shop = fresh);
    } catch (_) {
      // hors ligne ou boutique retirée : on garde ce qu'on sait
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    final shop = _shop;
    final digits = shop.whatsapp.replaceAll(RegExp(r'\D'), '');
    return Scaffold(
      appBar: AppBar(
        title: Text(shop.name),
        actions: [
          IconButton(
            key: const Key('shop_share'),
            tooltip: s.t('shop_share'),
            icon: const Icon(Icons.share_outlined),
            onPressed: () => launchUrl(whatsappShareUri(shopShareText(shop, app.locale)), mode: LaunchMode.externalApplication),
          ),
        ],
      ),
      body: PagedProductGrid(
        categoryKey: '',
        categoryName: shop.name,
        load: (filter, page) => app.repository.products(shop: shop.slug, filter: filter, page: page),
        header: Padding(
          padding: const EdgeInsets.fromLTRB(K.screen, K.screen, K.screen, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _header(s, shop, digits),
              const SizedBox(height: 12),
              Text(s.t('shop_products'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(S s, Shop shop, String digits) => KBox(
    key: const Key('shop_header'),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(shop.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            ),
            Icon(Icons.check, size: 16, color: K.verde),
            Text(
              ' ${s.t('verified')}',
              style: TextStyle(color: K.verde, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Icon(Icons.place_outlined, size: 14, color: K.cinza),
            const SizedBox(width: 2),
            Flexible(
              child: Text(shop.neighborhood, style: TextStyle(color: K.cinza, fontSize: 13)),
            ),
            const SizedBox(width: 10),
            Icon(Icons.star_rounded, size: 15, color: K.caju),
            const SizedBox(width: 2),
            Text(
              shop.reviews > 0 ? '${ratingText(shop.rating)} (${shop.reviews} ${s.t('reviews')})' : s.t('no_reviews'),
              key: const Key('shop_rating'),
              style: TextStyle(color: K.cinza, fontSize: 13),
            ),
          ],
        ),
        if (shop.description.isNotEmpty) ...[const SizedBox(height: 8), Text(shop.description)],
        if (digits.isNotEmpty) ...[
          const SizedBox(height: 10),
          OutlinedButton.icon(
            key: const Key('shop_whatsapp'),
            onPressed: () => launchUrl(Uri.parse('https://wa.me/$digits'), mode: LaunchMode.externalApplication),
            icon: Icon(Icons.chat_outlined, color: K.whatsapp),
            label: const Text('WhatsApp'),
            style: OutlinedButton.styleFrom(
              foregroundColor: K.whatsapp,
              side: BorderSide(color: K.whatsapp, width: 2),
            ),
          ),
        ],
      ],
    ),
  );
}
