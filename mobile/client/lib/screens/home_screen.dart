import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'favorites_screen.dart';
import 'product_screen.dart';

/// Écran 1 « Início » : recherche, confiance, catégories, meilleures ventes.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onOpenCategories});

  final VoidCallback onOpenCategories;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Category> _categories = [];
  List<Product> _products = [];
  int? _categoryId;
  String _query = '';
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

  Future<void> _load() async {
    final repo = AppScope.of(context).repository;
    try {
      final results = await Future.wait([repo.categories(), repo.products(categoryId: _categoryId, query: _query)]);
      if (!mounted) return;
      setState(() {
        _categories = results[0] as List<Category>;
        _products = results[1] as List<Product>;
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
              IconButton(
                key: const Key('open_favorites'),
                tooltip: s.t('favorites'),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const FavoritesScreen())),
                icon: Badge(
                  isLabelVisible: app.favorites.isNotEmpty,
                  label: Text('${app.favorites.length}'),
                  backgroundColor: K.caju,
                  textColor: K.noite,
                  child: const Icon(Icons.favorite_border, color: Colors.white),
                ),
              ),
              const Icon(Icons.place_outlined, color: Colors.white, size: 16),
              const SizedBox(width: 2),
              const Text('Bissau', style: TextStyle(color: Colors.white, fontSize: 12)),
            ]),
            const SizedBox(height: 10),
            SizedBox(
              height: 44,
              child: TextField(
                key: const Key('search'),
                controller: _search,
                onSubmitted: (value) {
                  _query = value.trim();
                  _load();
                },
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: s.t('search'),
                  prefixIcon: const Icon(Icons.search, color: K.cinza),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          key: const Key('search_clear'),
                          icon: const Icon(Icons.close, color: K.cinza),
                          onPressed: () {
                            _search.clear();
                            _query = '';
                            _load();
                          },
                        ),
                  contentPadding: EdgeInsets.zero,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(999), borderSide: BorderSide.none),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(999), borderSide: BorderSide.none),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(999), borderSide: const BorderSide(color: K.caju, width: 2)),
                ),
              ),
            ),
          ]),
        ),
      ),
      Expanded(
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: K.verde))
            : _failed && _products.isEmpty
            ? Center(
                key: const Key('home_failed'),
                child: Padding(
                  padding: const EdgeInsets.all(K.screen),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.wifi_off, size: 40, color: K.cinza),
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
            : ListView(padding: const EdgeInsets.all(K.screen), children: [
                Wrap(spacing: 8, runSpacing: 8, children: [
                  Pill(s.t('verified_sellers'), icon: Icons.check),
                  Pill(s.t('pay_on_delivery'), background: K.cajuClaro, color: const Color(0xFF7A5200)),
                ]),
                if (app.offline) ...[
                  const SizedBox(height: K.gap),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: K.cajuClaro, borderRadius: BorderRadius.circular(6), border: const Border(left: BorderSide(color: K.cajuEscuro, width: 4))),
                    child: Text(s.t('offline'), style: const TextStyle(fontSize: 12)),
                  ),
                ],
                const SizedBox(height: K.gap),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  for (final c in _categories)
                    _CategoryButton(
                      label: c.name(app.locale),
                      icon: categoryIcon(c.icon),
                      selected: _categoryId == c.id,
                      onTap: () {
                        _categoryId = _categoryId == c.id ? null : c.id;
                        _load();
                      },
                    ),
                ]),
                const SizedBox(height: K.gap),
                Row(children: [
                  Expanded(
                    child: Text(
                      _query.isEmpty ? s.t('best_sellers') : s.t('results_for').replaceAll('{q}', _query),
                      key: const Key('list_title'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                  ),
                  if (_query.isEmpty)
                    TextButton(
                      onPressed: widget.onOpenCategories,
                      style: TextButton.styleFrom(visualDensity: VisualDensity.compact, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                      child: Text(s.t('see_all'), style: const TextStyle(color: K.verde, fontWeight: FontWeight.w600, fontSize: 12)),
                    ),
                ]),
                const SizedBox(height: 6),
                if (_products.isEmpty)
                  Padding(padding: const EdgeInsets.all(24), child: Center(child: Text(s.t('no_results'), style: const TextStyle(color: K.cinza)))),
                GridView(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero, // sinon la grille ajoute la hauteur de la barre d'état (vide sous le titre)
                  physics: const NeverScrollableScrollPhysics(),
                  // Hauteur fixe ajustée au contenu de la carte (au lieu d'un ratio qui laisse du vide).
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    mainAxisExtent: ProductCard.height(context),
                  ),
                  children: [
                    for (final p in _products)
                      ProductCard(
                        product: p,
                        favorite: app.isFavorite(p),
                        onFavorite: () => toggleFavoriteWithNotice(context, p),
                        outOfStockLabel: s.t('out_of_stock'),
                        categoryKey: _categoryKey(p.categoryId),
                        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                          builder: (_) => ProductScreen(product: p, categoryName: _categories.where((c) => c.id == p.categoryId).firstOrNull?.name(app.locale) ?? '', categoryKey: _categoryKey(p.categoryId)),
                        )),
                      ),
                  ],
                ),
              ]),
      ),
    ]);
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
            decoration: BoxDecoration(color: selected ? K.verdeClaro : Colors.white, shape: BoxShape.circle, border: Border.all(color: selected ? K.verde : K.linha, width: 2)),
            child: Icon(icon, color: K.verde),
          ),
          const SizedBox(height: 4),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, fontWeight: selected ? FontWeight.w700 : FontWeight.w400)),
        ]),
      ),
    );
  }
}
