import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'delivery_screen.dart';

/// Écran 3 « Carrinho » : regroupé par vendeur, un seul livreur.
class CartScreen extends StatelessWidget {
  const CartScreen({super.key, required this.onBrowse});

  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;

    if (app.cart.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(s.t('cart'))),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.shopping_cart_outlined, size: 56, color: K.cinza),
                const SizedBox(height: 12),
                Text(s.t('cart_empty'), style: TextStyle(color: K.cinza)),
                const SizedBox(height: 16),
                FilledButton(onPressed: onBrowse, child: Text(s.t('see_products'))),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text('${s.t('cart')} (${app.cartCount})')),
      body: ListView(
        padding: const EdgeInsets.all(K.screen),
        children: [
          for (final entry in app.cartByShop.entries) ...[
            KBox(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(entry.key.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                      ),
                      Icon(Icons.check, color: K.verde, size: 18),
                    ],
                  ),
                  for (final line in entry.value) ...[
                    const SizedBox(height: 10),
                    Dismissible(
                      key: ValueKey('line_${line.variant.id}'),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 16),
                        decoration: BoxDecoration(color: Theme.of(context).colorScheme.error, borderRadius: BorderRadius.circular(8)),
                        child: const Icon(Icons.delete_outline, color: Colors.white),
                      ),
                      confirmDismiss: (_) => _askRemove(context, line),
                      onDismissed: (_) => _remove(context, line),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 64,
                            height: 64,
                            child: ProductImage(url: line.product.thumbUrl, icon: Icons.image_outlined, radius: 8),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${line.product.name} · ${line.variant.label}', style: const TextStyle(fontSize: 13)),
                                Text(fcfa(line.variant.price), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    // à 1, le « − » devient une corbeille : il retire l'article
                                    line.quantity > 1
                                        ? _QtyButton(icon: Icons.remove, onTap: () => app.setQuantity(line, line.quantity - 1))
                                        : _QtyButton(key: Key('minus_remove_${line.variant.id}'), icon: Icons.delete_outline, onTap: () => _removeAsked(context, line)),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 12),
                                      child: Text('${line.quantity}', style: const TextStyle(fontWeight: FontWeight.w700)),
                                    ),
                                    _QtyButton(icon: Icons.add, onTap: line.quantity < line.variant.stock ? () => app.setQuantity(line, line.quantity + 1) : null),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            key: Key('remove_${line.variant.id}'),
                            tooltip: s.t('cart_remove'),
                            icon: Icon(Icons.delete_outline, color: K.cinza),
                            onPressed: () => _removeAsked(context, line),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: K.gap),
          ],
          if (app.shopCount > 1) ...[Text('${app.shopCount} ${s.t('multi_seller_note')}', style: TextStyle(color: K.cinza, fontSize: 12)), const SizedBox(height: K.gap)],
          KBox(
            child: Column(
              children: [
                LineRow(s.t('products'), fcfa(app.subtotal)),
                const SizedBox(height: 6),
                LineRow(s.t('delivery'), fcfa(app.deliveryFee)),
                Divider(color: K.linha, height: 16),
                LineRow(s.t('total'), fcfa(app.total), bold: true),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomBar(
        children: [
          FilledButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const DeliveryScreen())),
            child: Text(s.t('choose_place')),
          ),
        ],
      ),
    );
  }
}

/// Avant de retirer : propose de garder le produit dans les favoris (sauf s'il y est déjà).
/// Renvoie false si le client a fermé la fenêtre sans choisir.
Future<bool> _askRemove(BuildContext context, CartLine line) async {
  final app = AppScope.of(context);
  final s = app.s;
  if (app.isFavorite(line.product)) return true;
  final choice = await showModalBottomSheet<String>(
    context: context,
    builder: (sheet) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(K.screen),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(s.t('cart_remove_title'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            const SizedBox(height: 4),
            Text('${line.product.name} · ${line.variant.label}', style: TextStyle(color: K.cinza, fontSize: 13)),
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const Key('remove_save_favorite'),
              icon: const Icon(Icons.favorite_border),
              label: Text(s.t('cart_remove_to_favorites')),
              onPressed: () => Navigator.pop(sheet, 'favorite'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(key: const Key('remove_only'), icon: const Icon(Icons.delete_outline), label: Text(s.t('cart_remove_only')), onPressed: () => Navigator.pop(sheet, 'remove')),
          ],
        ),
      ),
    ),
  );
  if (choice == 'favorite' && !app.isFavorite(line.product)) app.toggleFavorite(line.product);
  return choice != null;
}

Future<void> _removeAsked(BuildContext context, CartLine line) async {
  if (await _askRemove(context, line) && context.mounted) _remove(context, line);
}

/// Retire la ligne et propose « Anular » quelques secondes.
void _remove(BuildContext context, CartLine line) {
  final app = AppScope.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final index = app.removeLine(line);
  if (index < 0) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(app.s.t(app.isFavorite(line.product) ? 'cart_removed_favorite' : 'cart_removed')),
        action: SnackBarAction(label: app.s.t('undo'), onPressed: () => app.restoreLine(line, index)),
      ),
    );
}

class _QtyButton extends StatelessWidget {
  const _QtyButton({super.key, required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: K.surface,
          border: Border.all(color: K.linha, width: 2),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 16, color: onTap == null ? K.linha : K.noite),
      ),
    );
  }
}
