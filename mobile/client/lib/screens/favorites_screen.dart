import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'product_screen.dart';

/// Ajoute ou retire un favori et le dit en bas de l'écran.
void toggleFavoriteWithNotice(BuildContext context, Product p) {
  final app = AppScope.of(context);
  final on = app.toggleFavorite(p);
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        content: Text(app.s.t(on ? 'favorite_added' : 'favorite_removed')),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
}

/// « Favoritos » : produits gardés pour plus tard, avec le stock relu à l'ouverture.
class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    AppScope.of(context).syncFavorites(); // stock à jour à chaque ouverture
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    final list = app.favorites;
    return Scaffold(
      appBar: AppBar(title: Text('${s.t('favorites')} (${list.length})')),
      body: RefreshIndicator(
        color: K.verde,
        onRefresh: app.syncFavorites,
        child: list.isEmpty
            ? ListView(
                padding: const EdgeInsets.all(K.screen),
                children: [
                  const SizedBox(height: 40),
                  const Icon(Icons.favorite_border, size: 48, color: K.cinza),
                  const SizedBox(height: 12),
                  Text(
                    s.t('favorites_empty'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: K.cinza),
                  ),
                ],
              )
            : GridView(
                padding: const EdgeInsets.all(K.screen),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  mainAxisExtent: ProductCard.height(context),
                ),
                children: [
                  for (final p in list)
                    ProductCard(
                      product: p,
                      categoryKey: '',
                      favorite: true,
                      outOfStockLabel: s.t('out_of_stock'),
                      onFavorite: () => toggleFavoriteWithNotice(context, p),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ProductScreen(
                            product: p,
                            categoryName: s.t('favorites'),
                            categoryKey: '',
                          ),
                        ),
                      ),
                    ),
                ],
              ),
      ),
      bottomNavigationBar: app.signedIn || list.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  s.t('favorites_sync_note'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: K.cinza, fontSize: 12),
                ),
              ),
            ),
    );
  }
}
