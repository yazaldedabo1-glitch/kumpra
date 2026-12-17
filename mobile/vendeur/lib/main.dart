import 'package:material_ui/material_ui.dart';

import 'data/api_repository.dart';
import 'data/demo_repository.dart';
import 'data/local_store.dart';
import 'data/repository.dart';
import 'firebase_config.dart';
import 'push/firebase_push.dart';
import 'screens/account_screen.dart';
import 'screens/contract_screen.dart';
import 'screens/login_screen.dart';
import 'screens/money_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/orders_screen.dart';
import 'screens/products_screen.dart';
import 'screens/shop_form_screen.dart';
import 'state/app_state.dart';
import 'theme.dart';
import 'widgets/common.dart';
import 'widgets/theme_button.dart';

/// URL de l'API (ex. --dart-define=API_URL=https://api.kumpra.gw).
/// Vide : données de démonstration intégrées.
const apiUrl = String.fromEnvironment('API_URL');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LocalStore store;
  try {
    store = await PrefsStore.open();
  } catch (_) {
    store = MemoryStore();
  }
  final SellerRepository repository = apiUrl.isEmpty ? DemoRepository() : ApiRepository(apiUrl);
  // push seulement avec le vrai serveur ; sans Firebase, l'app regarde les commandes chaque minute
  final push = apiUrl.isEmpty ? null : await FirebasePush.start(firebaseOptions);
  const poll = Duration(minutes: 1);
  runApp(
    SellerApp(
      state: push == null
          ? AppState(repository, demo: apiUrl.isEmpty, store: store, pollEvery: poll)
          : AppState(repository, push: push, store: store, pollEvery: poll),
    ),
  );
}

class SellerApp extends StatefulWidget {
  const SellerApp({super.key, required this.state});

  final AppState state;

  @override
  State<SellerApp> createState() => _SellerAppState();
}

class _SellerAppState extends State<SellerApp> {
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

  void _onState() {
    final repo = widget.state.repository;
    if (repo is ApiRepository) repo.locale = widget.state.locale; // textes du serveur dans la langue choisie
    if (widget.state.theme == _theme) return;
    setState(() => _theme = widget.state.theme);
    rebuildAll(context);
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: widget.state,
      child: MaterialApp(title: 'Kumpra Vendedor', debugShowCheckedModeBanner: false, theme: kumpraTheme(), home: const _Root()),
    );
  }
}

/// Connexion → ouverture de la boutique (3 étapes) → espace vendeur une fois validée.
class _Root extends StatelessWidget {
  const _Root();

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    if (!app.signedIn) return const LoginScreen();
    if (!app.shopLoaded) {
      return Scaffold(
        backgroundColor: K.areia,
        body: Center(
          child: app.error == null
              ? const CircularProgressIndicator()
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(app.s.error(app.error!)),
                    TextButton(onPressed: app.refresh, child: Text(app.s.t('retry'))),
                  ],
                ),
        ),
      );
    }
    final shop = app.shop;
    if (shop == null) return const ShopFormScreen();
    if (!shop.verified) return const OnboardingScreen();
    return const HomeShell();
  }
}

/// Espace vendeur : Encomendas, Produtos, Receitas, Conta.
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
    final titles = ['tab_orders', 'tab_products', 'tab_money', 'tab_account'];
    return Scaffold(
      backgroundColor: K.areia,
      appBar: AppBar(
        title: Row(children: [const KumpraLogo(height: 22), const SizedBox(width: 10), Text(s.t(titles[_tab]))]),
        actions: const [ThemeButton()],
      ),
      body: Column(
        children: [
          // nouvelle version du contrat : à accepter pour continuer à vendre
          if (!app.shop!.contractOk)
            Material(
              color: K.cajuClaro,
              child: ListTile(
                key: const Key('contract_banner'),
                leading: Icon(Icons.description_outlined, color: K.cajuInk),
                title: Text(
                  s.t('contract_new_version'),
                  style: TextStyle(color: K.cajuInk, fontWeight: FontWeight.w600),
                ),
                trailing: Icon(Icons.chevron_right, color: K.cajuInk),
                onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ContractScreen())),
              ),
            ),
          Expanded(
            child: IndexedStack(index: _tab, children: const [OrdersScreen(), ProductsScreen(), MoneyScreen(), AccountScreen()]),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) {
          setState(() => _tab = i);
          if (i == 0) app.dismissNewOrders();
        },
        backgroundColor: K.surface,
        indicatorColor: K.verdeClaro,
        height: 64,
        destinations: [
          NavigationDestination(
            icon: Badge(
              isLabelVisible: app.toHandle > 0,
              label: Text('${app.toHandle}'),
              backgroundColor: K.caju,
              textColor: K.onAccent,
              child: const Icon(Icons.receipt_long_outlined),
            ),
            label: s.t('tab_orders'),
          ),
          NavigationDestination(icon: const Icon(Icons.inventory_2_outlined), label: s.t('tab_products')),
          NavigationDestination(icon: const Icon(Icons.payments_outlined), label: s.t('tab_money')),
          NavigationDestination(icon: const Icon(Icons.person_outline), label: s.t('tab_account')),
        ],
      ),
    );
  }
}
