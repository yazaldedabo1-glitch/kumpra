import 'package:material_ui/material_ui.dart';

import '../data/repository.dart';
import '../models.dart';
import '../screens/favorites_screen.dart';
import '../screens/product_screen.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'common.dart';
import 'filter_bar.dart';

/// Liste de produits paginée (catégorie, boutique) : tri et filtres en haut, « Ver mais » en bas.
/// Chaque page coûte un appel léger ; la suivante n'est chargée que si le client la demande.
class PagedProductGrid extends StatefulWidget {
  const PagedProductGrid({super.key, required this.load, required this.categoryKey, required this.categoryName, this.header});

  /// Page [page] (à partir de 1) avec le tri et les filtres choisis.
  final Future<List<Product>> Function(ProductFilter filter, int page) load;
  final String categoryKey;
  final String categoryName;

  /// Contenu au-dessus des filtres (en-tête de la boutique…), qui défile avec la liste.
  final Widget? header;

  @override
  State<PagedProductGrid> createState() => _PagedProductGridState();
}

class _PagedProductGridState extends State<PagedProductGrid> {
  ProductFilter _filter = const ProductFilter();
  final List<Product> _products = [];
  int _page = 0;
  bool _loading = true;
  bool _hasMore = false;
  bool _failed = false;

  /// Numéro de chargement : une réponse arrivée après un changement de filtre est ignorée.
  int _request = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_page == 0 && _request == 0) _loadPage(reset: true);
  }

  Future<void> _loadPage({bool reset = false}) async {
    final request = ++_request;
    final page = reset ? 1 : _page + 1;
    setState(() {
      _loading = true;
      _failed = false;
      if (reset) _products.clear();
    });
    try {
      final items = await widget.load(_filter, page);
      if (!mounted || request != _request) return;
      setState(() {
        final known = _products.map((p) => p.id).toSet();
        _products.addAll(items.where((p) => known.add(p.id))); // un produit ajouté entre deux pages n'apparaît pas deux fois
        _page = page;
        _hasMore = items.length >= Repository.pageSize;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || request != _request) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  void _setFilter(ProductFilter filter) {
    _filter = filter;
    _loadPage(reset: true);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    return CustomScrollView(slivers: [
      if (widget.header != null) SliverToBoxAdapter(child: widget.header),
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(K.screen, 10, K.screen, 0),
        sliver: SliverToBoxAdapter(child: FilterBar(filter: _filter, onChanged: _setFilter)),
      ),
      if (_products.isEmpty && !_loading)
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(K.screen),
              child: Text(s.t(_failed ? 'offline_empty' : 'no_results'), key: const Key('no_results'), textAlign: TextAlign.center, style: TextStyle(color: K.cinza)),
            ),
          ),
        )
      else
        SliverPadding(
          padding: const EdgeInsets.all(K.screen),
          sliver: SliverGrid(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 10, mainAxisSpacing: 10, mainAxisExtent: ProductCard.height(context)),
            delegate: SliverChildBuilderDelegate(
              childCount: _products.length,
              (context, i) {
                final p = _products[i];
                return ProductCard(
                  product: p,
                  favorite: app.isFavorite(p),
                  onFavorite: () => toggleFavoriteWithNotice(context, p),
                  outOfStockLabel: s.t('out_of_stock'),
                  categoryKey: widget.categoryKey,
                  onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => ProductScreen(product: p, categoryName: widget.categoryName, categoryKey: widget.categoryKey),
                  )),
                );
              },
            ),
          ),
        ),
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(K.screen, 0, K.screen, 24),
        sliver: SliverToBoxAdapter(
          child: _loading
              ? Center(child: Padding(padding: const EdgeInsets.all(12), child: CircularProgressIndicator(color: K.verde)))
              : _hasMore || (_failed && _products.isNotEmpty)
                  ? OutlinedButton.icon(
                      key: const Key('load_more'),
                      onPressed: _loadPage,
                      icon: Icon(_failed ? Icons.refresh : Icons.expand_more),
                      label: Text(s.t(_failed ? 'retry' : 'load_more')),
                    )
                  : const SizedBox.shrink(),
        ),
      ),
    ]);
  }
}
