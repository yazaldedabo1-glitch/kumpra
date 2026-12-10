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
import 'screens/home_screen.dart';
import 'screens/order_screen.dart';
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
}

class KumpraApp extends StatelessWidget {
  const KumpraApp({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: MaterialApp(
        title: 'Kumpra',
        debugShowCheckedModeBanner: false,
        theme: kumpraTheme(),
        home: const HomeShell(),
      ),
    );
  }
}

/// Barre de navigation du bas : Início, Categorias, Carrinho, Conta.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;
  AppState? _app;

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

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    final pages = [
      HomeScreen(onOpenCategories: () => setState(() => _tab = 1)),
      const CategoriesScreen(),
      CartScreen(onBrowse: () => setState(() => _tab = 0)),
      const AccountScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _tab, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        backgroundColor: Colors.white,
        indicatorColor: K.verdeClaro,
        height: 64,
        destinations: [
          NavigationDestination(icon: const Icon(Icons.home_outlined), selectedIcon: const Icon(Icons.home, color: K.verde), label: s.t('home')),
          NavigationDestination(icon: const Icon(Icons.grid_view_outlined), selectedIcon: const Icon(Icons.grid_view, color: K.verde), label: s.t('categories')),
          NavigationDestination(
            icon: Badge(isLabelVisible: app.cartCount > 0, label: Text('${app.cartCount}'), backgroundColor: K.caju, textColor: K.noite, child: const Icon(Icons.shopping_cart_outlined)),
            selectedIcon: Badge(isLabelVisible: app.cartCount > 0, label: Text('${app.cartCount}'), backgroundColor: K.caju, textColor: K.noite, child: const Icon(Icons.shopping_cart, color: K.verde)),
            label: s.t('cart'),
          ),
          NavigationDestination(icon: const Icon(Icons.person_outline), selectedIcon: const Icon(Icons.person, color: K.verde), label: s.t('account')),
        ],
      ),
    );
  }
}
