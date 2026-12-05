import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Commande passée : référence, total, prochaines étapes.
class ConfirmationScreen extends StatelessWidget {
  const ConfirmationScreen({super.key, required this.order});

  final PlacedOrder order;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).s;
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(24), children: [
          const SizedBox(height: 32),
          Center(
            child: Container(
              width: 84,
              height: 84,
              decoration: const BoxDecoration(color: K.verdeClaro, shape: BoxShape.circle),
              child: const Icon(Icons.check_rounded, color: K.verde, size: 52),
            ),
          ),
          const SizedBox(height: 16),
          Text(s.t('order_placed'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text('${s.t('order_ref')} ${order.reference}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, color: K.verde, fontWeight: FontWeight.w700)),
          const SizedBox(height: 20),
          KBox(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              LineRow(s.t('total_pay'), fcfa(order.total), bold: true),
              const SizedBox(height: 6),
              Text(order.method == PaymentMethod.cashOnDelivery ? s.t('cash') : 'Orange Money', style: const TextStyle(color: K.cinza, fontSize: 12)),
              Text('${order.address.neighborhood} · ${order.address.landmark}', style: const TextStyle(color: K.cinza, fontSize: 12)),
            ]),
          ),
          const SizedBox(height: 12),
          Text(s.t('order_next'), style: const TextStyle(color: K.cinza)),
          const SizedBox(height: 24),
          FilledButton(onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst), child: Text(s.t('back_home'))),
        ]),
      ),
    );
  }
}
