import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../screens/favorites_screen.dart';
import '../screens/product_screen.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'common.dart';
import 'quick_add.dart';

/// Rangée de fiches qui défile à l'horizontale (favoris, vus récemment…), avec « + » et cœur.
class ProductRow extends StatelessWidget {
  const ProductRow({super.key, required this.title, required this.products, this.icon});

  final String title;
  final IconData? icon;
  final List<Product> products;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (icon != null) ...[Icon(icon, size: 18, color: K.verde), const SizedBox(width: 6)],
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: ProductCard.height(context),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: products.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (_, i) {
              final p = products[i];
              return SizedBox(
                width: 156,
                child: ProductCard(
                  product: p,
                  categoryKey: '',
                  favorite: app.isFavorite(p),
                  onFavorite: () => toggleFavoriteWithNotice(context, p),
                  outOfStockLabel: s.t('out_of_stock'),
                  stockLeftLabel: (n) => s.tf('stock_left', {'n': n}),
                  onAdd: () => quickAdd(context, p),
                  cartQuantity: app.cartQuantityOf(p),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ProductScreen(product: p, categoryName: '', categoryKey: ''),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
