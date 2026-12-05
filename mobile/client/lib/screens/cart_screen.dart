import 'package:material_ui/material_ui.dart';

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
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.shopping_cart_outlined, size: 56, color: K.cinza),
              const SizedBox(height: 12),
              Text(s.t('cart_empty'), style: const TextStyle(color: K.cinza)),
              const SizedBox(height: 16),
              FilledButton(onPressed: onBrowse, child: Text(s.t('see_products'))),
            ]),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text('${s.t('cart')} (${app.cartCount})')),
      body: ListView(padding: const EdgeInsets.all(K.screen), children: [
        for (final entry in app.cartByShop.entries) ...[
          KBox(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(entry.key.name, style: const TextStyle(fontWeight: FontWeight.w700))),
                const Icon(Icons.check, color: K.verde, size: 18),
              ]),
              for (final line in entry.value) ...[
                const SizedBox(height: 10),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const SizedBox(width: 64, height: 64, child: PhotoPlaceholder(icon: Icons.image_outlined, radius: 8)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${line.product.name} · ${line.variant.label}', style: const TextStyle(fontSize: 13)),
                      Text(fcfa(line.variant.price), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                      const SizedBox(height: 4),
                      Row(children: [
                        _QtyButton(icon: Icons.remove, onTap: () => app.setQuantity(line, line.quantity - 1)),
                        Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Text('${line.quantity}', style: const TextStyle(fontWeight: FontWeight.w700))),
                        _QtyButton(icon: Icons.add, onTap: line.quantity < line.variant.stock ? () => app.setQuantity(line, line.quantity + 1) : null),
                      ]),
                    ]),
                  ),
                ]),
              ],
            ]),
          ),
          const SizedBox(height: K.gap),
        ],
        if (app.shopCount > 1) ...[
          Text('${app.shopCount} ${s.t('multi_seller_note')}', style: const TextStyle(color: K.cinza, fontSize: 12)),
          const SizedBox(height: K.gap),
        ],
        KBox(
          child: Column(children: [
            LineRow(s.t('products'), fcfa(app.subtotal)),
            const SizedBox(height: 6),
            LineRow(s.t('delivery'), fcfa(app.deliveryFee)),
            const Divider(color: K.linha, height: 16),
            LineRow(s.t('total'), fcfa(app.total), bold: true),
          ]),
        ),
      ]),
      bottomNavigationBar: BottomBar(children: [
        FilledButton(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const DeliveryScreen())),
          child: Text(s.t('choose_place')),
        ),
      ]),
    );
  }
}

class _QtyButton extends StatelessWidget {
  const _QtyButton({required this.icon, required this.onTap});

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
        decoration: BoxDecoration(color: Colors.white, border: Border.all(color: K.linha, width: 2), borderRadius: BorderRadius.circular(8)),
        child: Icon(icon, size: 16, color: onTap == null ? K.linha : K.noite),
      ),
    );
  }
}
