import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/filter_bar.dart';
import 'favorites_screen.dart';
import 'product_screen.dart';

/// Écran « Categorias » : catégories principales à gauche (défilent), à droite « Tout » + sous-catégories
/// et les produits populaires de la catégorie choisie.
class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key, this.refresh = 0});

  /// Change à chaque retour sur l'onglet : le menu est relu au serveur.
  final int refresh;

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  Future<List<Category>>? _categories;
  int _selected = 0;
  int? _selectedId;
  final Map<int, Future<List<Product>>> _products = {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _categories ??= AppScope.of(context).repository.categories();
  }

  @override
  void didUpdateWidget(CategoriesScreen old) {
    super.didUpdateWidget(old);
    if (old.refresh != widget.refresh) _reload();
  }

  /// Relit le menu (et les produits) ; la catégorie choisie reste choisie si elle existe encore.
  Future<void> _reload() {
    final next = AppScope.of(context).repository.categories();
    setState(() {
      _categories = next;
      _products.clear();
    });
    return next.then((_) {}, onError: (_) {});
  }

  void _open(Category c) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => CategoryProductsScreen(category: c)));

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    return Scaffold(
      appBar: AppBar(title: Text(s.t('categories'))),
      body: FutureBuilder<List<Category>>(
        future: _categories,
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(K.screen),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(s.t('offline_empty'), textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  OutlinedButton(onPressed: () => setState(() => _categories = app.repository.categories()), child: Text(s.t('retry'))),
                ]),
              ),
            );
          }
          if (!snap.hasData) return Center(child: CircularProgressIndicator(color: K.verde));
          final list = snap.data!;
          if (list.isEmpty) return const SizedBox.shrink();
          final kept = list.indexWhere((c) => c.id == _selectedId);
          if (kept >= 0) _selected = kept;
          final current = list[_selected.clamp(0, list.length - 1)];
          return Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            // colonne de gauche
            Container(
              width: 112,
              color: K.neutral,
              child: ListView(key: const Key('category_rail'), children: [
                for (var i = 0; i < list.length; i++)
                  _RailItem(
                    category: list[i],
                    label: list[i].name(app.locale),
                    selected: identical(list[i], current),
                    onTap: () => setState(() {
                      _selected = i;
                      _selectedId = list[i].id;
                    }),
                  ),
              ]),
            ),
            // panneau de droite
            Expanded(child: RefreshIndicator(color: K.verde, onRefresh: _reload, child: _panel(context, current))),
          ]);
        },
      ),
    );
  }

  Widget _panel(BuildContext context, Category c) {
    final app = AppScope.of(context);
    final s = app.s;
    final name = c.name(app.locale);
    final products = _products[c.id] ??= app.repository.products(categoryId: c.id);
    return ListView(key: ValueKey('panel_${c.id}'), physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.fromLTRB(12, 12, 12, K.screen), children: [
      Material(
        color: K.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(K.radiusCard), side: BorderSide(color: K.linha)),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          key: const Key('category_all'),
          dense: true,
          title: Text(s.t('all_products'), style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(name, style: TextStyle(color: K.cinza, fontSize: 12)),
          trailing: Text(s.t('see_all'), style: TextStyle(color: K.verde, fontWeight: FontWeight.w600, fontSize: 12)),
          onTap: () => _open(c),
        ),
      ),
      const SizedBox(height: K.gap),
      // 3 vignettes si la place le permet, sinon 2 : un mot long (« Smartphones ») n'est jamais coupé
      LayoutBuilder(builder: (context, box) => GridView(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        // hauteur fixe : vignette + 3 lignes de texte à la taille de police du téléphone (pas de débordement)
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: box.maxWidth >= 330 ? 3 : 2, mainAxisSpacing: 10, crossAxisSpacing: 8, mainAxisExtent: _SubTile.height(context)),
        children: [
          _SubTile(label: s.tf('all_in', {'name': name}), icon: categoryIcon(c.icon), highlight: true, onTap: () => _open(c)),
          for (final child in c.children) _SubTile(label: child.name(app.locale), icon: categoryIcon(c.icon), onTap: () => _open(child)),
        ],
      )),
      const SizedBox(height: K.gap + 4),
      Text(s.tf('popular_in', {'name': name}), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
      const SizedBox(height: 8),
      FutureBuilder<List<Product>>(
        future: products,
        builder: (context, snap) {
          if (snap.hasError) return Text(s.t('offline_empty'), style: TextStyle(color: K.cinza));
          if (!snap.hasData) return Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator(color: K.verde)));
          final items = snap.data!.take(6).toList();
          if (items.isEmpty) return Text(s.t('no_results'), style: TextStyle(color: K.cinza));
          return GridView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            // cartes étroites (colonne de gauche) : un peu plus de hauteur pour le texte replié
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 8, mainAxisSpacing: 8, mainAxisExtent: ProductCard.height(context) + 16),
            children: [
              for (final p in items)
                ProductCard(
                  product: p,
                  favorite: app.isFavorite(p),
                  onFavorite: () => toggleFavoriteWithNotice(context, p),
                  outOfStockLabel: s.t('out_of_stock'),
                  categoryKey: c.icon,
                  onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ProductScreen(product: p, categoryName: name, categoryKey: c.icon))),
                ),
            ],
          );
        },
      ),
    ]);
  }
}

class _RailItem extends StatelessWidget {
  const _RailItem({required this.category, required this.label, required this.selected, required this.onTap});

  final Category category;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? K.areia : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(border: Border(left: BorderSide(color: selected ? K.verde : Colors.transparent, width: 4))),
          padding: const EdgeInsets.fromLTRB(4, 12, 6, 12),
          child: Column(children: [
            Icon(categoryIcon(category.icon), color: selected ? K.verde : K.cinza),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11.5, height: 1.2, fontWeight: selected ? FontWeight.w700 : FontWeight.w500, color: selected ? K.verde : K.noite),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Vignette de sous-catégorie (icône dessinée : rien à télécharger).
class _SubTile extends StatelessWidget {
  const _SubTile({required this.label, required this.icon, required this.onTap, this.highlight = false});

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool highlight;

  static const _box = 64.0;
  static const _label = TextStyle(fontSize: 12, height: 1.2);

  /// Vignette + espace + trois lignes de libellé, selon la taille de texte choisie sur le téléphone.
  static double height(BuildContext context) => _box + 6 + MediaQuery.textScalerOf(context).scale(12 * 1.2 * 3) + 4;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(K.radiusCard),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          height: _box,
          child: Container(
            decoration: BoxDecoration(
              color: highlight ? K.verde : K.surface,
              borderRadius: BorderRadius.circular(K.radiusCard),
              border: Border.all(color: highlight ? K.verde : K.linha),
            ),
            child: Icon(icon, size: 30, color: highlight ? Colors.white : K.verde),
          ),
        ),
        const SizedBox(height: 6),
        Text(label, textAlign: TextAlign.center, maxLines: 3, overflow: TextOverflow.ellipsis, style: _label),
      ]),
    );
  }
}

class CategoryProductsScreen extends StatefulWidget {
  const CategoryProductsScreen({super.key, required this.category});

  final Category category;

  @override
  State<CategoryProductsScreen> createState() => _CategoryProductsScreenState();
}

class _CategoryProductsScreenState extends State<CategoryProductsScreen> {
  ProductFilter _filter = const ProductFilter();
  Future<List<Product>>? _products;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _products ??= AppScope.of(context).repository.products(categoryId: widget.category.id, filter: _filter);
  }

  void _setFilter(ProductFilter filter) => setState(() {
        _filter = filter;
        _products = AppScope.of(context).repository.products(categoryId: widget.category.id, filter: filter);
      });

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final category = widget.category;
    final name = category.name(app.locale);
    return Scaffold(
      appBar: AppBar(title: Text(name)),
      body: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(K.screen, 10, K.screen, 0), child: FilterBar(filter: _filter, onChanged: _setFilter)),
        Expanded(
          child: FutureBuilder<List<Product>>(
            future: _products,
            builder: (context, snap) {
              if (snap.hasError) return Center(child: Padding(padding: const EdgeInsets.all(K.screen), child: Text(app.s.t('offline_empty'), textAlign: TextAlign.center)));
              if (snap.connectionState != ConnectionState.done) return Center(child: CircularProgressIndicator(color: K.verde));
              final products = snap.data ?? const <Product>[];
              if (products.isEmpty) return Center(child: Text(app.s.t('no_results'), key: const Key('no_results'), style: TextStyle(color: K.cinza)));
              return GridView(
                padding: const EdgeInsets.all(K.screen),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 10, mainAxisSpacing: 10, mainAxisExtent: ProductCard.height(context)),
                children: [
                  for (final p in products)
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
        ),
      ]),
    );
  }
}
