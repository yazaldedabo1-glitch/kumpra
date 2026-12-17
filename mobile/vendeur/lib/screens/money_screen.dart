import 'package:material_ui/material_ui.dart';

import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Revenus : solde à recevoir et reversements de Kumpra.
class MoneyScreen extends StatelessWidget {
  const MoneyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    final e = app.earnings;
    Widget line(String label, int value, {bool strong = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: TextStyle(color: strong ? null : K.cinza)),
          ),
          Text(fcfa(value), style: TextStyle(fontWeight: strong ? FontWeight.w700 : FontWeight.w500)),
        ],
      ),
    );

    return RefreshIndicator(
      onRefresh: app.refreshEarnings,
      child: ListView(
        padding: const EdgeInsets.all(K.screen),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: K.verde, borderRadius: BorderRadius.circular(K.radiusCard)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.t('balance'), style: const TextStyle(color: Colors.white70)),
                const SizedBox(height: 4),
                Text(
                  fcfa(e.net),
                  key: const Key('balance'),
                  style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          KCard(
            child: Column(
              children: [
                line(s.t('sales'), e.gross),
                line(s.t('commission'), -e.commission),
                line(s.t('awaiting_cash'), e.awaitingCash),
                line(s.t('pending_payouts'), e.pendingPayouts),
              ],
            ),
          ),
          SectionTitle(s.t('payouts')),
          if (e.payouts.isEmpty)
            Text(s.t('no_payouts'), style: TextStyle(color: K.cinza))
          else
            for (final p in e.payouts)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: KCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(fcfa(p.net), style: const TextStyle(fontWeight: FontWeight.w700)),
                            Text(
                              '${p.periodStart ?? ''} → ${p.periodEnd ?? ''}${p.method == null ? '' : ' · ${p.method}'}',
                              style: TextStyle(color: K.cinza, fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                      Pill(s.t(p.status == 'paid' ? 'st_paid' : 'pending_payouts'), tone: p.status == 'paid' ? 'green' : 'yellow'),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
