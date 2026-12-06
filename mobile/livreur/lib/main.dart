import 'package:material_ui/material_ui.dart';

import 'data/api_repository.dart';
import 'data/demo_repository.dart';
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
  final CourierRepository repository = apiUrl.isEmpty ? DemoRepository() : ApiRepository(apiUrl);
  // push seulement avec le vrai serveur : en démo, il n'y a personne pour envoyer
  final push = apiUrl.isEmpty ? null : await FirebasePush.start(firebaseOptions);
  runApp(CourierApp(state: push == null ? AppState(repository, demo: apiUrl.isEmpty) : AppState(repository, push: push)));
}

class CourierApp extends StatelessWidget {
  const CourierApp({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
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
        backgroundColor: Colors.white,
        indicatorColor: K.verdeClaro,
        height: 64,
        destinations: [
          NavigationDestination(
            icon: Badge(isLabelVisible: app.active.isNotEmpty, label: Text('${app.active.length}'), backgroundColor: K.caju, textColor: K.noite, child: const Icon(Icons.two_wheeler)),
            label: s.t('tab_route'),
          ),
          NavigationDestination(icon: const Icon(Icons.history), label: s.t('tab_history')),
          NavigationDestination(icon: const Icon(Icons.payments_outlined), selectedIcon: const Icon(Icons.payments, color: K.verde), label: s.t('tab_cash')),
        ],
      ),
    );
  }
}
