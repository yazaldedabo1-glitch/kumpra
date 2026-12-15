import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/theme_button.dart';
import 'delivery_screen.dart';

/// Courses du jour (en cours) ou historique.
class DeliveriesScreen extends StatelessWidget {
  const DeliveriesScreen({super.key, this.history = false});

  final bool history;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    final rows = history ? app.history : app.active;

    return Scaffold(
      appBar: AppBar(
        title: history
            ? Text(s.t('tab_history'))
            : Row(children: [
                const KumpraLogo(height: 22),
                const SizedBox(width: 8),
                Text(s.t('courier_app'), style: TextStyle(color: K.caju, fontWeight: FontWeight.w700)),
              ]),
        actions: const [ThemeButton()],
      ),
      body: RefreshIndicator(
        color: K.verde,
        onRefresh: app.refresh,
        child: ListView(
          padding: const EdgeInsets.all(K.screen),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            if (!history) _Summary(count: rows.length, cash: app.cashToCollectToday, name: app.courier?.name ?? '', report: app.cash),
            if (!history && routeUrl(rows) != null)
              Padding(
                padding: const EdgeInsets.only(bottom: K.gap),
                child: FilledButton.icon(
                  key: const Key('route_all'),
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                  onPressed: () => openMaps(context, routeUrl(rows)!),
                  icon: const Icon(Icons.route),
                  label: Text('${s.t('route_all')} (${rows.where((d) => d.status.active).length})'),
                ),
              ),
            if (app.offline && app.error == null)
              _Notice(key: const Key('offline_banner'), icon: Icons.wifi_off, color: K.cinza, text: s.t('offline_banner')),
            if (app.pendingActions > 0)
              _Notice(
                key: const Key('pending_banner'),
                icon: Icons.cloud_upload_outlined,
                color: K.caju,
                text: '${app.pendingActions} ${s.t(app.pendingActions == 1 ? 'pending_one' : 'pending_many')}. ${s.t('pending_hint')}',
                action: app.loading ? null : TextButton(onPressed: app.refresh, child: Text(s.t('send_now'))),
              ),
            if (app.rejectedActions > 0)
              _Notice(
                key: const Key('rejected_banner'),
                icon: Icons.info_outline,
                color: K.terra,
                text: s.t('actions_rejected'),
                action: TextButton(onPressed: app.dismissRejected, child: Text(s.t('ok'))),
              ),
            if (app.error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: K.gap),
                child: KCard(
                  child: Row(children: [
                    Icon(Icons.wifi_off, color: K.terra),
                    const SizedBox(width: 10),
                    Expanded(child: Text(s.error(app.error!))),
                    TextButton(onPressed: app.refresh, child: Text(s.t('retry'))),
                  ]),
                ),
              ),
            if (app.loading && rows.isEmpty) const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator())),
            if (!app.loading && rows.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 48),
                child: Column(children: [
                  Icon(history ? Icons.history : Icons.two_wheeler, size: 48, color: K.linha),
                  const SizedBox(height: 10),
                  Text(s.t(history ? 'no_history' : 'no_deliveries'), textAlign: TextAlign.center, style: TextStyle(color: K.cinza)),
                ]),
              ),
            for (final d in rows) Padding(padding: const EdgeInsets.only(bottom: K.gap), child: DeliveryCard(delivery: d)),
          ],
        ),
      ),
    );
  }
}

/// Bandeau d'information (réseau, actions en attente).
class _Notice extends StatelessWidget {
  const _Notice({super.key, required this.icon, required this.color, required this.text, this.action});

  final IconData icon;
  final Color color;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: K.gap),
        child: KCard(
          child: Row(children: [
            Icon(icon, color: color),
            const SizedBox(width: 10),
            Expanded(child: Text(text)),
            ?action,
          ]),
        ),
      );
}

class _Summary extends StatelessWidget {
  const _Summary({required this.count, required this.cash, required this.name, required this.report});

  final int count;
  final int cash;
  final String name;
  final CashSummary report;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).s;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: K.verdeEscuro, borderRadius: BorderRadius.circular(K.radiusCard)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${s.t('hello')}, ${name.split(' ').first}', style: const TextStyle(color: Colors.white70)),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: _figure('$count', s.t(count == 1 ? 'today_count_one' : 'today_count'))),
          Expanded(child: _figure(fcfa(cash), s.t('to_collect_total'))),
        ]),
        const Divider(color: Colors.white24, height: 20),
        Row(key: const Key('today_report'), children: [
          Expanded(child: _figure('${report.todayDelivered}', s.t('done_today'))),
          Expanded(child: _figure(fcfa(report.cashInHand), s.t('to_hand_back'))),
        ]),
      ]),
    );
  }

  Widget _figure(String value, String label) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(value, style: TextStyle(color: K.caju, fontSize: 22, fontWeight: FontWeight.w800)),
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 12)),
      ]);
}

class DeliveryCard extends StatelessWidget {
  const DeliveryCard({super.key, required this.delivery});

  final Delivery delivery;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).s;
    final d = delivery;

    return KCard(
      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => DeliveryScreen(id: d.id))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(d.reference, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontFamily: 'monospace'))),
          StatusChip(status: d.status, s: s),
          // un seul geste : la navigation GPS s'ouvre directement depuis la liste
          if (d.status.active && d.mapsUrl.isNotEmpty)
            IconButton(
              key: Key('nav_${d.id}'),
              tooltip: s.t('navigate'),
              visualDensity: VisualDensity.compact,
              color: K.verde,
              onPressed: () => openMaps(context, d.mapsUrl),
              icon: const Icon(Icons.navigation),
            ),
        ]),
        const SizedBox(height: 10),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.place, color: K.terra, size: 20),
          const SizedBox(width: 6),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(d.neighborhood, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              Text(d.landmark, style: TextStyle(color: K.cinza)),
            ]),
          ),
        ]),
        Divider(height: 22, color: K.linha),
        Row(children: [
          Icon(Icons.storefront_outlined, size: 18, color: K.cinza),
          const SizedBox(width: 4),
          Expanded(
            child: Text('${s.count(d.pickups.length, 'shop', 'shops')} · ${s.count(d.itemCount, 'item', 'items')}',
                maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: K.cinza, fontSize: 13)),
          ),
          const SizedBox(width: 8),
          if (d.status.active)
            Text(d.cashToCollect > 0 ? fcfa(d.cashToCollect) : s.t('already_paid').split(' (').first,
                style: TextStyle(fontWeight: FontWeight.w800, color: d.cashToCollect > 0 ? K.noite : K.verde))
          else if (d.cashCollected != null)
            Text('${s.t('collected')} ${fcfa(d.cashCollected!)}', style: const TextStyle(fontWeight: FontWeight.w700)),
        ]),
        if (d.status == DeliveryStatus.failed && d.failureReason != null)
          Padding(padding: const EdgeInsets.only(top: 6), child: Text(d.failureReason!, style: TextStyle(color: K.terra, fontSize: 13))),
      ]),
    );
  }
}
