import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Suivi d'une commande : étapes, livreur en route, montant.
class OrderScreen extends StatefulWidget {
  const OrderScreen({super.key, required this.reference});

  final String reference;

  @override
  State<OrderScreen> createState() => _OrderScreenState();
}

class _OrderScreenState extends State<OrderScreen> {
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh(quiet: true));
  }

  Future<void> _refresh({bool quiet = false}) async {
    final app = AppScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _loading = true);
    try {
      await app.refreshOrder(widget.reference);
    } catch (e) {
      // hors ligne : on garde le dernier statut connu
      if (!quiet) messenger.showSnackBar(SnackBar(content: Text(app.s.error(e)), backgroundColor: K.terra));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    final order = app.orders.where((o) => o.reference == widget.reference).firstOrNull;
    if (order == null) return Scaffold(appBar: AppBar(), body: const SizedBox());
    final cancelled = order.status == 'cancelled' || order.status == 'returned';
    final current = OrderScreenSteps.of(order.status);
    final labels = ['track_received', 'track_confirmed', 'track_on_way', 'track_delivered'];

    return Scaffold(
      appBar: AppBar(
        title: Text('${s.t('order_title')} ${order.reference}'),
        actions: [
          IconButton(
            key: const Key('order_refresh'),
            tooltip: s.t('refresh'),
            onPressed: _loading ? null : _refresh,
            icon: _loading
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: K.verde,
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.all(K.screen),
          children: [
            if (cancelled)
              KBox(
                child: Row(
                  children: [
                    const Icon(Icons.cancel_outlined, color: K.terra),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.t('track_cancelled'),
                            key: const Key('track_cancelled'),
                            style: const TextStyle(fontWeight: FontWeight.w700, color: K.terra),
                          ),
                          if (order.cancellationReason != null) Text(order.cancellationReason!, style: const TextStyle(color: K.cinza, fontSize: 12)),
                        ],
                      ),
                    ),
                  ],
                ),
              )
            else
              KBox(
                child: Column(
                  children: [
                    for (var i = 0; i < labels.length; i++)
                      _Step(label: s.t(labels[i]), done: i <= current, current: i == current, last: i == labels.length - 1),
                  ],
                ),
              ),
            if (!cancelled && order.awaitingPayment) ...[
              const SizedBox(height: 8),
              Text(
                s.t('st_awaiting_payment'),
                style: const TextStyle(color: K.cajuEscuro, fontWeight: FontWeight.w600),
              ),
            ],
            if (order.courier != null && !cancelled) ...[
              const SizedBox(height: K.gap),
              _CourierCard(name: order.courier!.name, phone: order.courier!.phone, s: s),
            ],
            const SizedBox(height: K.gap),
            KBox(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LineRow(s.t('total'), fcfa(order.total), bold: true),
                  const SizedBox(height: 4),
                  Text(order.method == PaymentMethod.cashOnDelivery ? s.t('cash') : 'Orange Money', style: const TextStyle(color: K.cinza, fontSize: 12)),
                  const Divider(color: K.linha, height: 16),
                  Text(order.address.neighborhood, style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text(order.address.landmark, style: const TextStyle(color: K.cinza, fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.label, required this.done, required this.current, required this.last});

  final String label;
  final bool done;
  final bool current;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: done ? K.verde : Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: done ? K.verde : K.linha, width: 2),
                  ),
                  child: done ? const Icon(Icons.check, size: 14, color: Colors.white) : null,
                ),
                if (!last) Expanded(child: Container(width: 2, color: done ? K.verde : K.linha)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(top: 1, bottom: last ? 0 : 18),
              child: Text(
                label,
                key: current ? const Key('track_current') : null,
                style: TextStyle(fontWeight: current ? FontWeight.w700 : FontWeight.w400, color: done ? K.noite : K.cinza),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CourierCard extends StatelessWidget {
  const _CourierCard({required this.name, required this.phone, required this.s});

  final String name;
  final String phone;
  final S s;

  @override
  Widget build(BuildContext context) {
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    return KBox(
      key: const Key('courier_card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.t('your_courier'), style: const TextStyle(color: K.cinza, fontSize: 12)),
          const SizedBox(height: 2),
          Row(
            children: [
              const Icon(Icons.two_wheeler, color: K.verde),
              const SizedBox(width: 8),
              Expanded(
                child: Text(name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              ),
            ],
          ),
          Text(displayPhone(phone), style: const TextStyle(color: K.cinza, fontSize: 12)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => launchUrl(Uri.parse('tel:+$digits')),
                  icon: const Icon(Icons.call, size: 18),
                  label: Text(s.t('call')),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: K.whatsapp,
                    side: const BorderSide(color: K.whatsapp, width: 2),
                  ),
                  onPressed: () => launchUrl(Uri.parse('https://wa.me/$digits'), mode: LaunchMode.externalApplication),
                  icon: const Icon(Icons.chat_outlined, size: 18),
                  label: const Text('WhatsApp'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Étape atteinte : 0 reçue, 1 confirmée, 2 en route, 3 livrée.
abstract final class OrderScreenSteps {
  static int of(String status) => switch (status) {
        'confirmed' || 'preparing' => 1,
        'out_for_delivery' => 2,
        'delivered' => 3,
        _ => 0,
      };
}
