import 'package:material_ui/material_ui.dart';

import 'data/api_repository.dart';
import 'data/demo_repository.dart';
import 'data/local_store.dart';
import 'data/offline_repository.dart';
import 'data/repository.dart';
import 'firebase_config.dart';
import 'push/firebase_push.dart';
import 'screens/cash_screen.dart';
import 'screens/deliveries_screen.dart';
import 'screens/login_screen.dart';
import 'state/app_state.dart';
import 'theme.dart';

/// URL de l'API (ex. --dart-define=API_URL=https://api.kumpra.gw).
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
  final CourierRepository repository = OfflineRepository(apiUrl.isEmpty ? DemoRepository() : ApiRepository(apiUrl), store);
  // push seulement avec le vrai serveur : en démo, il n'y a personne pour envoyer
  final push = apiUrl.isEmpty ? null : await FirebasePush.start(firebaseOptions);
  const retry = Duration(minutes: 2);
  runApp(CourierApp(
    state: push == null
        ? AppState(repository, demo: apiUrl.isEmpty, store: store, retryEvery: retry)
        : AppState(repository, push: push, store: store, retryEvery: retry),
  ));
}

class CourierApp extends StatefulWidget {
  const CourierApp({super.key, required this.state});

  final AppState state;

  @override
  State<CourierApp> createState() => _CourierAppState();
}

class _CourierAppState extends State<CourierApp> {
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
        title: 'Kumpra Estafeta',
        debugShowCheckedModeBanner: false,
        theme: kumpraTheme(),
        home: const _Root(),
      ),
    );
  }
}

class _Root extends StatelessWidget {
  const _Root();

  @override
  Widget build(BuildContext context) => AppScope.of(context).signedIn ? const HomeShell() : const LoginScreen();
}

/// Onglets : Entregas, Histórico, Caixa.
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

    return Scaffold(
      body: IndexedStack(index: _tab, children: const [DeliveriesScreen(), DeliveriesScreen(history: true), CashScreen()]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        backgroundColor: K.surface,
        indicatorColor: K.verdeClaro,
        height: 64,
        destinations: [
          NavigationDestination(
            icon: Badge(isLabelVisible: app.active.isNotEmpty, label: Text('${app.active.length}'), backgroundColor: K.caju, textColor: K.onAccent, child: const Icon(Icons.two_wheeler)),
            label: s.t('tab_route'),
          ),
          NavigationDestination(icon: const Icon(Icons.history), label: s.t('tab_history')),
          NavigationDestination(icon: const Icon(Icons.payments_outlined), selectedIcon: Icon(Icons.payments, color: K.verde), label: s.t('tab_cash')),
        ],
      ),
    );
  }
}
