import 'package:material_ui/material_ui.dart';

import 'data/api_repository.dart';
import 'data/demo_repository.dart';
import 'data/local_store.dart';
import 'data/repository.dart';
import 'screens/account_screen.dart';
import 'screens/cart_screen.dart';
import 'screens/categories_screen.dart';
import 'screens/home_screen.dart';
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
  final Repository repository = apiUrl.isEmpty ? DemoRepository(store: store) : ApiRepository(apiUrl);
  final state = AppState(repository, store: store);
  runApp(KumpraApp(state: state));
  if (state.signedIn) state.loadOrders();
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
