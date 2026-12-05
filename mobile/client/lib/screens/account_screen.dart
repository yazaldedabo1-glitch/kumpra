import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../l10n.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Compte : langue, mes commandes, options de démonstration.
class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    return Scaffold(
      appBar: AppBar(title: Text(s.t('account'))),
      body: ListView(padding: const EdgeInsets.all(K.screen), children: [
        Text(s.t('language'), style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, children: [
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
        ]),
        const SizedBox(height: 20),
        Text(s.t('my_orders'), style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        if (app.orders.isEmpty) Text(s.t('no_orders'), style: const TextStyle(color: K.cinza)),
        for (final o in app.orders)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: KBox(
              child: Row(children: [
                const Icon(Icons.receipt_long_outlined, color: K.verde),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(o.reference, style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text('${o.address.neighborhood} · ${o.method == PaymentMethod.cashOnDelivery ? s.t('cash') : 'Orange Money'}', style: const TextStyle(color: K.cinza, fontSize: 12)),
                  ]),
                ),
                Text(fcfa(o.total), style: const TextStyle(fontWeight: FontWeight.w700)),
              ]),
            ),
          ),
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
      ]),
    );
  }
}
