import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Commandes : à confirmer, à préparer, puis toutes les autres.
class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  String? _busy;

  Future<void> _act(SellerOrder o) async {
    final app = AppScope.of(context);
    setState(() => _busy = o.reference);
    try {
      if (o.toConfirm) {
        await app.confirmOrder(o.reference);
      } else {
        await app.markReady(o.reference);
      }
    } catch (e) {
      if (mounted) toast(context, app.s.error(e));
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    final todo = app.orders.where((o) => o.toHandle).toList()..sort((a, b) => (a.createdAt ?? DateTime(0)).compareTo(b.createdAt ?? DateTime(0)));
    final others = app.orders.where((o) => !o.toHandle).toList();

    return RefreshIndicator(
      onRefresh: () => app.refreshOrders(),
      child: ListView(
        padding: const EdgeInsets.all(K.screen),
        children: [
          if (app.newOrders > 0) ...[
            MaterialBanner(
              backgroundColor: K.cajuClaro,
              leading: Icon(Icons.notifications_active, color: K.cajuInk),
              content: Text('${s.t('new_order')} (${app.newOrders})', style: const TextStyle(fontWeight: FontWeight.w700)),
              actions: [TextButton(onPressed: app.dismissNewOrders, child: Text(s.t('ok')))],
            ),
            const SizedBox(height: 8),
          ],
          if (app.demo) ...[Notice(s.t('demo_mode')), const SizedBox(height: 8)],
          if (todo.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Center(
                child: Text(
                  s.t('no_orders'),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: K.cinza),
                ),
              ),
            )
          else
            for (final o in todo) _OrderCard(order: o, busy: _busy == o.reference, onAction: () => _act(o)),
          if (others.isNotEmpty) ...[SectionTitle(s.t('all_orders')), for (final o in others) _OrderCard(order: o)],
        ],
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order, this.busy = false, this.onAction});

  final SellerOrder order;
  final bool busy;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).s;
    final o = order;
    final status = o.toConfirm ? 'pending' : (o.items.isEmpty ? o.status : o.items.first.status);
    final tone = switch (status) {
      'pending' => 'yellow',
      'cancelled' => 'red',
      'delivered' => 'solid',
      _ => 'green',
    };
    final t = o.createdAt;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: KCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    o.reference,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontFamily: 'monospace'),
                  ),
                ),
                Pill(s.status(status), tone: tone),
              ],
            ),
            Text(
              '${o.neighborhood}${t == null ? '' : ' · ${t.day.toString().padLeft(2, '0')}/${t.month.toString().padLeft(2, '0')} ${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}'}',
              style: TextStyle(color: K.cinza, fontSize: 13),
            ),
            const SizedBox(height: 8),
            for (final i in o.items)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text('${i.quantity} × ${i.name}${i.attributesLabel.isEmpty ? '' : ' · ${i.attributesLabel}'}'),
              ),
            const SizedBox(height: 6),
            Text('${s.t('net')}: ${fcfa(o.net)}', style: const TextStyle(fontWeight: FontWeight.w700)),
            if (onAction != null) ...[
              const SizedBox(height: 10),
              busy
                  ? const Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2)))
                  : FilledButton(key: Key('act_${o.reference}'), onPressed: onAction, child: Text(s.t(o.toConfirm ? 'confirm' : 'mark_ready'))),
            ],
          ],
        ),
      ),
    );
  }
}
