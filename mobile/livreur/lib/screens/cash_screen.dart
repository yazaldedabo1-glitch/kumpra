import 'package:material_ui/material_ui.dart';

import '../l10n.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Cash encaissé à remettre à Kumpra, langue, déconnexion.
class CashScreen extends StatelessWidget {
  const CashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;

    return Scaffold(
      appBar: AppBar(title: Text(s.t('tab_cash'))),
      body: RefreshIndicator(
        color: K.verde,
        onRefresh: app.refresh,
        child: ListView(
          padding: const EdgeInsets.all(K.screen),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: K.verdeEscuro, borderRadius: BorderRadius.circular(K.radiusCard)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.t('cash_in_hand'), style: const TextStyle(color: Colors.white70)),
                const SizedBox(height: 6),
                Text(fcfa(app.cash.cashInHand), key: const Key('cash_in_hand'), style: const TextStyle(color: K.caju, fontSize: 32, fontWeight: FontWeight.w800)),
                Text(s.count(app.cash.deliveries, 'deliveries_unreconciled_one', 'deliveries_unreconciled'), style: const TextStyle(color: Colors.white)),
                const SizedBox(height: 12),
                Text(s.t('cash_hand_note'), style: const TextStyle(color: Colors.white, fontSize: 13)),
              ]),
            ),
            SectionTitle(s.t('language')),
            KCard(
              padding: const EdgeInsets.all(10),
              child: Wrap(spacing: 8, children: [
                for (final l in S.locales)
                  ChoiceChip(label: Text(S.localeNames[l]!), selected: app.locale == l, onSelected: (_) => app.setLocale(l)),
              ]),
            ),
            const SizedBox(height: 20),
            if (app.courier != null)
              Text('${app.courier!.name} · ${displayPhone(app.courier!.phone)}', textAlign: TextAlign.center, style: const TextStyle(color: K.cinza)),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              key: const Key('logout'),
              // des livraisons pas encore envoyées seraient perdues : on attend le réseau
              onPressed: () => app.pendingActions > 0
                  ? ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.t('pending_logout')), backgroundColor: K.terra))
                  : app.signOut(),
              icon: const Icon(Icons.logout),
              label: Text(s.t('logout')),
            ),
            if (app.demo)
              SwitchListTile(
                key: const Key('simulate_offline'),
                contentPadding: EdgeInsets.zero,
                title: Text(s.t('simulate_offline')),
                value: app.simulatingOffline,
                onChanged: (_) => app.toggleOffline(),
              ),
            if (app.demo)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(s.t('demo_mode'), textAlign: TextAlign.center, style: const TextStyle(color: K.cinza, fontSize: 12)),
              ),
          ],
        ),
      ),
    );
  }
}
