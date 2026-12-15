import 'package:material_ui/material_ui.dart';

import '../data/repository.dart';
import '../l10n.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/theme_button.dart';
import '../widgets/common.dart';
import '../widgets/filter_bar.dart';
import '../widgets/promo_carousel.dart';
import 'categories_screen.dart';
import 'favorites_screen.dart';
import 'product_screen.dart';

/// Écran 1 « Início » : recherche, confiance, catégories, meilleures ventes.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onOpenCategories, this.refresh = 0});

  final VoidCallback onOpenCategories;

  /// Change à chaque retour sur l'onglet : catégories, bannières et produits relus.
  final int refresh;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Category> _categories = [];
  List<Product> _products = [];
  List<PromoBanner> _banners = [];
  String _query = '';

  /// Tri et filtres des résultats de recherche (remis à zéro à chaque nouvelle recherche).
  ProductFilter _filter = const ProductFilter();

  /// Filtre du bloc « Mais vendidos » (null : Todos).
  int? _bestCategory;
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }
  bool _loading = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loading) _load();
  }

  /// Sans réseau ni copie sur le téléphone (tout premier lancement hors ligne) : message et bouton « réessayer ».
  bool _failed = false;

  /// Recherche : dernière page chargée et s'il en reste (bouton « Ver mais »).
  int _searchPage = 1;
  bool _searchHasMore = false;
  bool _loadingMore = false;

  Future<void> _loadMoreResults() async {
    final query = _query;
    final filter = _filter;
    setState(() => _loadingMore = true);
    try {
      final more = await AppScope.of(context).repository.products(query: query, filter: filter, page: _searchPage + 1);
      if (!mounted || query != _query || filter != _filter) return;
      setState(() {
        final known = _products.map((p) => p.id).toSet();
        _products = [..._products, ...more.where((p) => known.add(p.id))];
        _searchPage++;
        _searchHasMore = more.length >= Repository.pageSize;
      });
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppScope.of(context).s.t('offline_empty'))));
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  Future<void> _load() async {
    final repo = AppScope.of(context).repository;
    _loadBanners(repo);
    try {
      // accueil : un seul appel pour les plus vendus, regroupés ensuite par catégorie ; recherche : résultats
      final results = await Future.wait([repo.categories(), _query.isEmpty ? repo.bestSellers() : repo.products(query: _query, filter: _filter)]);
      if (!mounted) return;
      setState(() {
        _categories = results[0] as List<Category>;
        _products = results[1] as List<Product>;
        _searchPage = 1;
        _searchHasMore = _query.isNotEmpty && _products.length >= Repository.pageSize;
        _loading = false;
        _failed = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  @override
  void didUpdateWidget(HomeScreen old) {
    super.didUpdateWidget(old);
    if (old.refresh != widget.refresh) _load();
  }

  /// Les bannières ne bloquent jamais l'accueil : sans réseau ni copie, pas de carrousel.
  Future<void> _loadBanners(Repository repo) async {
    try {
      final banners = await repo.banners();
      if (mounted) setState(() => _banners = banners);
    } catch (_) {}
  }

  /// Bannière touchée : catégorie, produit ou recherche choisis par l'admin.
  Future<void> _openBanner(PromoBanner b) async {
    final app = AppScope.of(context);
    final value = b.linkValue ?? '';
    switch (b.linkType) {
      case 'search':
        _search.text = value;
        _query = value;
        _filter = const ProductFilter();
        _load();
      case 'category':
        final all = [for (final c in _categories) ...[c, ...c.children]];
        final category = all.where((c) => c.slug == value).firstOrNull;
        if (category == null) return _unavailable();
        Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => CategoryProductsScreen(category: category)));
      case 'product':
        try {
          final p = await app.repository.product(value);
          if (!mounted) return;
          Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => ProductScreen(product: p, categoryName: _categories.where((c) => c.id == p.categoryId).firstOrNull?.name(app.locale) ?? '', categoryKey: _categoryKey(p.categoryId)),
          ));
        } catch (_) {
          _unavailable();
        }
    }
  }

  void _unavailable() {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(AppScope.of(context).s.t('promo_unavailable')), behavior: SnackBarBehavior.floating));
  }

  /// Catégorie principale d'un produit (un produit peut être rangé dans une sous-catégorie).
  Category? _topOf(int id) => _categories.where((c) => c.id == id || c.children.any((x) => x.id == id)).firstOrNull;

  void _openProduct(Product p) {
    final top = _topOf(p.categoryId);
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => ProductScreen(product: p, categoryName: top?.name(AppScope.of(context).locale) ?? '', categoryKey: top?.icon ?? ''),
    ));
  }

  Widget _card(Product p, {double? width}) {
    final app = AppScope.of(context);
    final card = ProductCard(
      product: p,
      favorite: app.isFavorite(p),
      onFavorite: () => toggleFavoriteWithNotice(context, p),
      outOfStockLabel: app.s.t('out_of_stock'),
      categoryKey: _topOf(p.categoryId)?.icon ?? '',
      onTap: () => _openProduct(p),
    );
    return width == null ? card : SizedBox(width: width, child: card);
  }

  Widget _grid(BuildContext context, List<Product> products) => GridView(
        shrinkWrap: true,
        padding: EdgeInsets.zero, // sinon la grille ajoute la hauteur de la barre d'état (vide sous le titre)
        physics: const NeverScrollableScrollPhysics(),
        // Hauteur fixe ajustée au contenu de la carte (au lieu d'un ratio qui laisse du vide).
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 10, mainAxisSpacing: 10, mainAxisExtent: ProductCard.height(context)),
        children: [for (final p in products) _card(p)],
      );

  /// Accueil : bloc « Mais vendidos » filtrable, puis une rangée qui défile par catégorie.
  List<Widget> _sections(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    final byCategory = <int, List<Product>>{};
    for (final p in _products) {
      final top = _topOf(p.categoryId);
      if (top != null) byCategory.putIfAbsent(top.id, () => []).add(p);
    }
    final withProducts = _categories.where((c) => byCategory.containsKey(c.id)).toList();
    final best = (_bestCategory == null ? _products : byCategory[_bestCategory] ?? const <Product>[]).take(4).toList();

    return [
      Container(
        key: const Key('best_sellers'),
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        decoration: BoxDecoration(color: K.surface, borderRadius: BorderRadius.circular(K.radiusCard + 4), border: Border.all(color: K.verde, width: 1.5)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(
              child: Text(s.t('best_sellers'), key: const Key('list_title'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            ),
            _SeeAll(onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => _BestSellersScreen(products: _products, card: (p) => _card(p))))),
          ]),
          const SizedBox(height: 8),
          SizedBox(
            height: 36,
            child: ListView(key: const Key('best_chips'), scrollDirection: Axis.horizontal, children: [
              for (final c in <Category?>[null, ...withProducts])
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(c == null ? s.t('all') : c.name(app.locale)),
                    selected: _bestCategory == c?.id,
                    onSelected: (_) => setState(() => _bestCategory = c?.id),
                    showCheckmark: false,
                    selectedColor: K.verde,
                    labelStyle: TextStyle(color: _bestCategory == c?.id ? Colors.white : K.noite, fontWeight: FontWeight.w600, fontSize: 13),
                    side: BorderSide(color: _bestCategory == c?.id ? K.verde : K.linha),
                    shape: const StadiumBorder(),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 10),
          if (best.isEmpty) Padding(padding: const EdgeInsets.all(24), child: Center(child: Text(s.t('no_results'), style: TextStyle(color: K.cinza)))),
          _grid(context, best),
        ]),
      ),
      for (final c in withProducts) ...[
        const SizedBox(height: 18),
        Row(children: [
          Expanded(
            child: Text(_rowTitle(s, c, app.locale), key: Key('row_${c.slug}'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          ),
          _SeeAll(onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => CategoryProductsScreen(category: c)))),
        ]),
        const SizedBox(height: 8),
        SizedBox(
          height: ProductCard.height(context),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: byCategory[c.id]!.take(10).length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (_, i) => _card(byCategory[c.id]![i], width: 156),
          ),
        ),
      ],
    ];
  }

  /// Titre d'une rangée selon l'icône de la catégorie ; sinon « {nome} em destaque ».
  String _rowTitle(S s, Category c, String locale) {
    final key = 'row_${c.icon}';
    final title = s.t(key);
    return title == key ? s.tf('row_default', {'name': c.name(locale)}) : title;
  }

  String _categoryKey(int id) => _categories.where((c) => c.id == id).firstOrNull?.icon ?? '';

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;

    return Column(children: [
      Container(
        color: K.verde,
        padding: const EdgeInsets.fromLTRB(K.screen, 12, K.screen, 14),
        child: SafeArea(
          bottom: false,
          child: Column(children: [
            Row(children: [
              const KumpraLogo(),
              const Spacer(),
              const Icon(Icons.place_outlined, color: Colors.white, size: 16),
              const SizedBox(width: 2),
              const Text('Bissau', style: TextStyle(color: Colors.white, fontSize: 12)),
              const SizedBox(width: 4),
              const ThemeButton(),
            ]),
            const SizedBox(height: 10),
            SizedBox(
              height: 44,
              child: TextField(
                key: const Key('search'),
                controller: _search,
                onSubmitted: (value) {
                  _query = value.trim();
                  _filter = const ProductFilter();
                  _load();
                },
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: s.t('search'),
                  prefixIcon: Icon(Icons.search, color: K.cinza),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          key: const Key('search_clear'),
                          icon: Icon(Icons.close, color: K.cinza),
                          onPressed: () {
                            _search.clear();
                            _query = '';
                            _load();
                          },
                        ),
                  contentPadding: EdgeInsets.zero,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(999), borderSide: BorderSide.none),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(999), borderSide: BorderSide.none),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(999), borderSide: BorderSide(color: K.caju, width: 2)),
                ),
              ),
            ),
          ]),
        ),
      ),
      Expanded(
        child: _loading
            ? Center(child: CircularProgressIndicator(color: K.verde))
            : _failed && _products.isEmpty
            ? Center(
                key: const Key('home_failed'),
                child: Padding(
                  padding: const EdgeInsets.all(K.screen),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.wifi_off, size: 40, color: K.cinza),
                    const SizedBox(height: 12),
                    Text(s.t('offline_empty'), textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                      onPressed: () {
                        setState(() => _loading = true);
                        _load();
                      },
                      child: Text(s.t('retry')),
                    ),
                  ]),
                ),
              )
            : RefreshIndicator(
                color: K.verde,
                onRefresh: _load,
                child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.all(K.screen), children: [
                if (_banners.isNotEmpty && _query.isEmpty) ...[
                  PromoCarousel(banners: _banners, onTap: _openBanner),
                  const SizedBox(height: K.gap),
                ],
                Wrap(spacing: 8, runSpacing: 8, children: [
                  Pill(s.t('verified_sellers'), icon: Icons.check),
                  Pill(s.t('pay_on_delivery'), background: K.cajuClaro, color: K.cajuInk),
                ]),
                if (app.offline) ...[
                  const SizedBox(height: K.gap),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: K.cajuClaro, borderRadius: BorderRadius.circular(6), border: Border(left: BorderSide(color: K.cajuEscuro, width: 4))),
                    child: Text(s.t('offline'), style: const TextStyle(fontSize: 12)),
                  ),
                ],
                const SizedBox(height: K.gap),
                // défile à l'horizontale : l'admin peut ajouter autant de catégories qu'il veut
                SizedBox(
                  height: 92,
                  child: ListView(
                    key: const Key('home_categories'),
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final c in _categories)
                        _CategoryButton(
                          label: c.name(app.locale),
                          icon: categoryIcon(c.icon),
                          selected: false,
                          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => CategoryProductsScreen(category: c))),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: K.gap),
                if (_query.isEmpty) ..._sections(context) else ...[
                  Text(
                    s.t('results_for').replaceAll('{q}', _query),
                    key: const Key('list_title'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  FilterBar(
                    filter: _filter,
                    onChanged: (filter) {
                      setState(() => _filter = filter);
                      _load();
                    },
                  ),
                  const SizedBox(height: 10),
                  if (_products.isEmpty)
                    Padding(padding: const EdgeInsets.all(24), child: Center(child: Text(s.t('no_results'), style: TextStyle(color: K.cinza)))),
                  _grid(context, _products),
                  if (_searchHasMore)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: _loadingMore
                          ? Center(child: CircularProgressIndicator(color: K.verde))
                          : OutlinedButton.icon(
                              key: const Key('load_more'),
                              onPressed: _loadMoreResults,
                              icon: const Icon(Icons.expand_more),
                              label: Text(s.t('load_more')),
                            ),
                    ),
                ],
              ]),
              ),
      ),
    ]);
  }
}

class _SeeAll extends StatelessWidget {
  const _SeeAll({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(visualDensity: VisualDensity.compact, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
        child: Text(AppScope.of(context).s.t('see_all'), style: TextStyle(color: K.verde, fontWeight: FontWeight.w700, fontSize: 13)),
      );
}

/// « Ver tudo » des plus vendus : la liste complète déjà chargée (rien à retélécharger).
class _BestSellersScreen extends StatelessWidget {
  const _BestSellersScreen({required this.products, required this.card});

  final List<Product> products;
  final Widget Function(Product) card;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).s;
    return Scaffold(
      appBar: AppBar(title: Text(s.t('best_sellers'))),
      body: GridView(
        padding: const EdgeInsets.all(K.screen),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 10, mainAxisSpacing: 10, mainAxisExtent: ProductCard.height(context)),
        children: [for (final p in products) card(p)],
      ),
    );
  }
}

class _CategoryButton extends StatelessWidget {
  const _CategoryButton({required this.label, required this.icon, required this.selected, required this.onTap});

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 76,
        child: Column(children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(color: selected ? K.verdeClaro : K.surface, shape: BoxShape.circle, border: Border.all(color: selected ? K.verde : K.linha, width: 2)),
            child: Icon(icon, color: K.verde),
          ),
          const SizedBox(height: 4),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, fontWeight: selected ? FontWeight.w700 : FontWeight.w400)),
        ]),
      ),
    );
  }
}
