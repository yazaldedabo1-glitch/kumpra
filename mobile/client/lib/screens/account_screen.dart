import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../l10n.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'favorites_screen.dart';
import 'login_screen.dart';
import 'order_screen.dart';

/// Compte : langue, mes commandes, options de démonstration.
class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    return Scaffold(
      appBar: AppBar(title: Text(s.t('account'))),
      body: ListView(
        padding: const EdgeInsets.all(K.screen),
        children: [
          KBox(
            child: app.signedIn
                ? Row(
                    children: [
                      const Icon(Icons.verified_user_outlined, color: K.verde),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.t('signed_in_as'), style: const TextStyle(color: K.cinza, fontSize: 12)),
                            Text(
                              [if (app.user!.name?.isNotEmpty ?? false) app.user!.name!, displayPhone(app.user!.phone)].join(' · '),
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                      TextButton(onPressed: app.signOut, child: Text(s.t('sign_out'))),
                    ],
                  )
                : Row(
                    children: [
                      const Icon(Icons.person_outline, color: K.cinza),
                      const SizedBox(width: 10),
                      Expanded(child: Text(s.t('login_title'))),
                      FilledButton(
                        style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
                        onPressed: () => Navigator.of(context).push(MaterialPageRoute<bool>(builder: (_) => const LoginScreen())),
                        child: Text(s.t('sign_in')),
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 12),
          KBox(
            child: InkWell(
              key: const Key('account_favorites'),
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const FavoritesScreen())),
              child: Row(children: [
                const Icon(Icons.favorite_border, color: K.terra),
                const SizedBox(width: 10),
                Expanded(child: Text('${s.t('favorites')} (${app.favorites.length})', style: const TextStyle(fontWeight: FontWeight.w700))),
                const Icon(Icons.chevron_right, color: K.cinza),
              ]),
            ),
          ),
          const SizedBox(height: 20),
          Text(s.t('language'), style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final l in S.locales)
                ChoiceChip(
                  label: Text(S.localeNames[l]!),
                  selected: app.locale == l,
                  onSelected: (_) => app.setLocale(l),
                  selectedColor: K.verdeClaro,
                  showCheckmark: false,
                  side: BorderSide(color: app.locale == l ? K.verde : K.linha, width: 2),
                  shape: const StadiumBorder(),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Text(s.t('my_orders'), style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          if (app.orders.isEmpty) Text(s.t('no_orders'), style: const TextStyle(color: K.cinza)),
          for (final o in app.orders)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: InkWell(
                key: Key('order_${o.reference}'),
                borderRadius: BorderRadius.circular(K.radiusCard),
                onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => OrderScreen(reference: o.reference))),
                child: KBox(
                  child: Row(
                    children: [
                      const Icon(Icons.receipt_long_outlined, color: K.verde),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(o.reference, style: const TextStyle(fontWeight: FontWeight.w700)),
                            Text(
                              '${o.address.neighborhood} · ${o.method == PaymentMethod.cashOnDelivery ? s.t('cash') : 'Orange Money'}',
                              style: const TextStyle(color: K.cinza, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(fcfa(o.total), style: const TextStyle(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 4),
                          _OrderStatus(o, s),
                        ],
                      ),
                      const Icon(Icons.chevron_right, color: K.cinza),
                    ],
                  ),
                ),
              ),
            ),
          if (app.repository.isDemo) ...[
            const SizedBox(height: 20),
            SwitchListTile(
              value: app.offline,
              onChanged: (_) => app.toggleOffline(),
              title: Text(s.t('simulate_offline')),
              contentPadding: EdgeInsets.zero,
              activeThumbColor: K.verde,
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: K.cajuClaro, borderRadius: BorderRadius.circular(8)),
              child: Text(s.t('demo_mode'), style: const TextStyle(fontSize: 12)),
            ),
          ],
        ],
      ),
    );
  }
}

/// Pastille de statut d'une commande dans « Minhas encomendas ».
class _OrderStatus extends StatelessWidget {
  const _OrderStatus(this.order, this.s);

  final PlacedOrder order;
  final S s;

  @override
  Widget build(BuildContext context) {
    final key = order.awaitingPayment ? 'awaiting_payment' : order.status;
    final (Color bg, Color fg) = switch (key) {
      'delivered' => (K.verdeClaro, K.verde),
      'cancelled' || 'returned' => (const Color(0xFFF6DED7), K.terra),
      'awaiting_payment' => (K.cajuClaro, K.cajuEscuro),
      _ => (const Color(0xFFEDEBE6), const Color(0xFF4A4A4A)),
    };
    return Container(
      key: Key('order_status_${order.reference}'),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(
        s.t('st_$key'),
        style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
  }
}
