import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'confirmation_screen.dart';
import 'login_screen.dart';

/// Écran 5 « Pagamento » : cash à la livraison par défaut, Orange Money, Telecel bientôt.
class PaymentScreen extends StatefulWidget {
  const PaymentScreen({super.key});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  bool _sending = false;

  /// Connexion d'abord si besoin, puis envoi. En cas d'échec, on peut réessayer sans créer de doublon.
  Future<void> _confirm(AppState app) async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    if (!app.signedIn) {
      final ok = await navigator.push<bool>(MaterialPageRoute(builder: (_) => LoginScreen(initialPhone: app.address?.phone)));
      if (ok != true || !mounted) return;
    }
    setState(() => _sending = true);
    try {
      final order = await app.placeOrder();
      if (!mounted) return;
      navigator.pushAndRemoveUntil(MaterialPageRoute<void>(builder: (_) => ConfirmationScreen(order: order)), (route) => route.isFirst);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(app.s.error(e)), backgroundColor: K.terra));
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    final address = app.address!;

    Widget option(PaymentMethod? method, String title, String note, {String? badge}) {
      final selected = method != null && app.method == method;
      final enabled = method != null;
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Opacity(
          opacity: enabled ? 1 : 0.55,
          child: InkWell(
            onTap: enabled ? () => app.setMethod(method) : null,
            borderRadius: BorderRadius.circular(K.radiusCard),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: selected ? K.verdeClaro : Colors.white,
                borderRadius: BorderRadius.circular(K.radiusCard),
                border: Border.all(color: selected ? K.verde : K.linha, width: 2),
              ),
              child: Row(children: [
                Icon(selected ? Icons.radio_button_checked : Icons.radio_button_off, color: selected ? K.verde : K.cinza),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Flexible(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w700))),
                      if (badge != null) ...[const SizedBox(width: 6), Pill(badge, background: K.cajuClaro, color: const Color(0xFF7A5200))],
                    ]),
                    if (note.isNotEmpty) Text(note, style: const TextStyle(color: K.cinza, fontSize: 12)),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(s.t('how_pay'))),
      body: ListView(padding: const EdgeInsets.all(K.screen), children: [
        Steps(labels: [s.t('step_delivery'), s.t('step_payment'), s.t('step_confirm')], current: 1),
        const SizedBox(height: K.gap),
        option(PaymentMethod.cashOnDelivery, s.t('cash'), s.t('cash_note')),
        if (app.repository.orangeMoney)
          option(PaymentMethod.orangeMoney, 'Orange Money', s.t('orange_note'))
        else
          option(null, 'Orange Money', '', badge: s.t('soon')),
        option(null, 'Telecel Money', '', badge: s.t('soon')),
        const SizedBox(height: 4),
        KBox(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${s.t('deliver_at')}: ${address.neighborhood}', style: const TextStyle(fontWeight: FontWeight.w700)),
            Text(address.landmark, style: const TextStyle(color: K.cinza, fontSize: 12)),
            Text(displayPhone(address.phone), style: const TextStyle(color: K.cinza, fontSize: 12)),
            const SizedBox(height: 6),
            Text(
              s.tf('arrives_estimate', {'range': durationRange(app.zones.forNeighborhood(address.neighborhood).min, app.zones.forNeighborhood(address.neighborhood).max)}),
              key: const Key('checkout_eta'),
              style: const TextStyle(fontSize: 13),
            ),
            const Divider(color: K.linha, height: 16),
            LineRow(s.t('products'), fcfa(app.subtotal)),
            const SizedBox(height: 4),
            LineRow(s.t('delivery'), fcfa(app.deliveryFee)),
            const SizedBox(height: 4),
            LineRow(s.t('total_pay'), fcfa(app.total), bold: true),
          ]),
        ),
        const SizedBox(height: 8),
        Text(s.t('confirmation_note'), style: const TextStyle(color: K.cinza, fontSize: 12)),
      ]),
      bottomNavigationBar: BottomBar(children: [
        FilledButton(
          onPressed: _sending || app.cart.isEmpty
              ? null
              : () => _confirm(app),
          child: _sending
              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3))
              : Text('${s.t('confirm_order')} · ${fcfa(app.total)}'),
        ),
      ]),
    );
  }
}
