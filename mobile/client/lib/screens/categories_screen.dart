import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'favorites_screen.dart';
import 'product_screen.dart';

/// Toutes les catégories, puis les produits de la catégorie choisie.
class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(app.s.t('categories'))),
      body: FutureBuilder<List<Category>>(
        future: app.repository.categories(),
        builder: (context, snap) {
          if (snap.hasError) return Center(child: Padding(padding: const EdgeInsets.all(K.screen), child: Text(app.s.t('offline_empty'), textAlign: TextAlign.center)));
          if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: K.verde));
          return ListView(padding: const EdgeInsets.all(K.screen), children: [
            for (final c in snap.data!)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Material(
                  color: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(K.radiusCard), side: const BorderSide(color: K.linha)),
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    leading: CircleAvatar(backgroundColor: K.verdeClaro, child: Icon(categoryIcon(c.icon), color: K.verde)),
                    title: Text(c.name(app.locale), style: const TextStyle(fontWeight: FontWeight.w600)),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => CategoryProductsScreen(category: c))),
                  ),
                ),
              ),
          ]);
        },
      ),
    );
  }
}

class CategoryProductsScreen extends StatelessWidget {
  const CategoryProductsScreen({super.key, required this.category});

  final Category category;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final name = category.name(app.locale);
    return Scaffold(
      appBar: AppBar(title: Text(name)),
      body: FutureBuilder<List<Product>>(
        future: app.repository.products(categoryId: category.id),
        builder: (context, snap) {
          if (snap.hasError) return Center(child: Padding(padding: const EdgeInsets.all(K.screen), child: Text(app.s.t('offline_empty'), textAlign: TextAlign.center)));
          if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: K.verde));
          return GridView(
            padding: const EdgeInsets.all(K.screen),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 10, mainAxisSpacing: 10, mainAxisExtent: ProductCard.height(context)),
            children: [
              for (final p in snap.data!)
                ProductCard(
                  product: p,
                  favorite: app.isFavorite(p),
                  onFavorite: () => toggleFavoriteWithNotice(context, p),
                  outOfStockLabel: app.s.t('out_of_stock'),
                  categoryKey: category.icon,
                  onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ProductScreen(product: p, categoryName: name, categoryKey: category.icon))),
                ),
            ],
          );
        },
      ),
    );
  }
}
