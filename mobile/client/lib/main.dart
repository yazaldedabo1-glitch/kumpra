import 'package:material_ui/material_ui.dart';

import 'data/api_repository.dart';
import 'data/demo_repository.dart';
import 'data/local_store.dart';
import 'data/offline_repository.dart';
import 'data/repository.dart';
import 'firebase_config.dart';
import 'push/firebase_push.dart';
import 'screens/account_screen.dart';
import 'screens/cart_screen.dart';
import 'screens/categories_screen.dart';
import 'screens/favorites_screen.dart';
import 'screens/home_screen.dart';
import 'screens/order_screen.dart';
import 'screens/product_screen.dart';
import 'state/app_state.dart';
import 'theme.dart';

/// Adresse du serveur, sans /api/v1 (ex. --dart-define=API_URL=https://api.kumpra.gw).
/// Vide : données de démonstration intégrées.
const apiUrl = String.fromEnvironment('API_URL');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LocalStore store;
  try {
    store = await PrefsStore.open();
  } catch (_) {
    store = MemoryStore(); // stockage indisponible : l'app marche quand même, sans mémoire
  }
  // catalogue et commandes gardés sur le téléphone pour le réseau coupé (aussi en démo, avec « Simular sem rede »)
  final Repository repository = OfflineRepository(apiUrl.isEmpty ? DemoRepository(store: store) : ApiRepository(apiUrl), store);
  // push seulement avec le vrai serveur : en démo, il n'y a personne pour envoyer
  final push = apiUrl.isEmpty ? null : await FirebasePush.start(firebaseOptions);
  final state = push == null ? AppState(repository, store: store) : AppState(repository, store: store, push: push);
  runApp(KumpraApp(state: state));
  if (state.signedIn) {
    state.loadOrders();
    state.registerDevice();
  }
  state.syncFavorites();
  state.loadZones();
}

class KumpraApp extends StatefulWidget {
  const KumpraApp({super.key, required this.state});

  final AppState state;

  @override
  State<KumpraApp> createState() => _KumpraAppState();
}

class _KumpraAppState extends State<KumpraApp> {
  late String _theme;

  @override
  void initState() {
    super.initState();
    _theme = widget.state.theme;
    widget.state.addListener(_onState);
  }

  @override
  void dispose() {
    widget.state.removeListener(_onState);
    super.dispose();
  }

  /// Thème changé : nouveau ThemeData, et tout l'arbre redessiné avec les couleurs de K.
  void _onState() {
    if (widget.state.theme == _theme) return;
    setState(() => _theme = widget.state.theme);
    rebuildAll(context);
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: widget.state,
      child: MaterialApp(
        title: 'Kumpra',
        debugShowCheckedModeBanner: false,
        theme: kumpraTheme(),
        home: const HomeShell(),
      ),
    );
  }
}

/// Barre de navigation du bas : Início, Categorias, Carrinho, Favoritos, Conta.
/// Un onglet n'est construit qu'à sa première ouverture (rien à charger d'avance sur le réseau).
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;
  final Set<int> _opened = {0};
  AppState? _app;

  /// Compteurs de visite : revenir sur Início ou Categorias relit le catalogue
  /// (une catégorie ou une bannière ajoutée par l'admin apparaît sans relancer l'app).
  int _homeVisits = 0;
  int _categoriesVisits = 0;

  void _go(int i) {
    // favoris déjà ouverts : relire le stock (la première ouverture le fait elle-même)
    if (i == 3 && _opened.contains(3)) _app?.syncFavorites();
    if (i == 0 && _opened.contains(0)) _homeVisits++;
    if (i == 1 && _opened.contains(1)) _categoriesVisits++;
    setState(() {
      _tab = i;
      _opened.add(i);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final app = AppScope.of(context);
    if (!identical(app, _app)) {
      _app?.removeListener(_onPush);
      _app = app..addListener(_onPush);
      _onPush();
    }
  }

  @override
  void dispose() {
    _app?.removeListener(_onPush);
    super.dispose();
  }

  /// Notification touchée : ouvrir la commande ; reçue app ouverte : bandeau en bas.
  void _onPush() {
    final app = _app!;
    if (app.openCart) {
      app.openCart = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _go(2);
      });
      return;
    }
    final slug = app.openProduct;
    if (slug != null) {
      app.openProduct = null;
      _openProduct(slug);
      return;
    }
    final reference = app.openOrder;
    final notice = app.pushNotice;
    if (reference == null && notice == null) return;
    app.openOrder = null;
    app.pushNotice = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (reference != null) {
        Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => OrderScreen(reference: reference)));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(notice!), behavior: SnackBarBehavior.floating, duration: const Duration(seconds: 4)));
      }
    });
  }

  /// Baisse de prix d'un favori : la fiche, relue au serveur pour le nouveau prix.
  Future<void> _openProduct(String slug) async {
    final app = _app!;
    try {
      final product = await app.repository.product(slug);
      if (!mounted) return;
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ProductScreen(product: product, categoryName: '', categoryKey: '')));
    } catch (_) {
      // produit retiré ou hors ligne : rien à ouvrir
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    final pages = [
      HomeScreen(onOpenCategories: () => _go(1), refresh: _homeVisits),
      CategoriesScreen(refresh: _categoriesVisits),
      CartScreen(onBrowse: () => _go(0)),
      const FavoritesScreen(),
      const AccountScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _tab, children: [for (var i = 0; i < pages.length; i++) _opened.contains(i) ? pages[i] : const SizedBox.shrink()]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: _go,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        backgroundColor: K.surface,
        indicatorColor: K.verdeClaro,
        height: 64,
        destinations: [
          NavigationDestination(icon: const Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home, color: K.verde), label: s.t('home')),
          NavigationDestination(icon: const Icon(Icons.grid_view_outlined), selectedIcon: Icon(Icons.grid_view, color: K.verde), label: s.t('categories')),
          NavigationDestination(
            icon: Badge(isLabelVisible: app.cartCount > 0, label: Text('${app.cartCount}'), backgroundColor: K.caju, textColor: K.onAccent, child: const Icon(Icons.shopping_cart_outlined)),
            selectedIcon: Badge(isLabelVisible: app.cartCount > 0, label: Text('${app.cartCount}'), backgroundColor: K.caju, textColor: K.onAccent, child: Icon(Icons.shopping_cart, color: K.verde)),
            label: s.t('cart'),
          ),
          NavigationDestination(
            icon: Badge(
              key: const Key('open_favorites'),
              isLabelVisible: app.favorites.isNotEmpty,
              label: Text('${app.favorites.length}'),
              backgroundColor: K.caju,
              textColor: K.onAccent,
              child: const Icon(Icons.favorite_border),
            ),
            selectedIcon: Icon(Icons.favorite, color: K.verde),
            label: s.t('favorites'),
          ),
          NavigationDestination(icon: const Icon(Icons.person_outline), selectedIcon: Icon(Icons.person, color: K.verde), label: s.t('account')),
        ],
      ),
    );
  }
}
