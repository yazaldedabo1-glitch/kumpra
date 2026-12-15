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

  bool _reordering = false;

  /// « Comprar de novo » : articles remis au panier, puis l'onglet Carrinho s'ouvre.
  Future<void> _orderAgain(PlacedOrder order) async {
    final app = AppScope.of(context);
    final s = app.s;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _reordering = true);
    final result = await app.reorder(order);
    if (!mounted) return;
    setState(() => _reordering = false);
    final text = result.added == 0
        ? s.t('order_again_none')
        : [
            s.tf('order_again_done', {'n': result.added}),
            if (result.missing > 0) s.tf('order_again_missing', {'n': result.missing}),
          ].join(' ');
    messenger.showSnackBar(SnackBar(key: const Key('order_again_notice'), content: Text(text), behavior: SnackBarBehavior.floating));
    if (result.added == 0) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
    app.showCart();
  }

  Future<void> _rate(PlacedOrder order, OrderLine item) async {
    final app = AppScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final result = await showModalBottomSheet<(int, String)>(
      context: context,
      isScrollControlled: true,
      backgroundColor: K.surface,
      builder: (_) => _RateSheet(item: item, s: app.s),
    );
    if (result == null) return;
    try {
      await app.submitReview(order.reference, item.id, result.$1, result.$2);
      messenger.showSnackBar(SnackBar(content: Text(app.s.t('rate_thanks')), backgroundColor: K.verdeEscuro));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(app.s.error(e)), backgroundColor: K.terra));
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
                    Icon(Icons.cancel_outlined, color: K.terra),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.t('track_cancelled'),
                            key: const Key('track_cancelled'),
                            style: TextStyle(fontWeight: FontWeight.w700, color: K.terra),
                          ),
                          if (order.cancellationReason != null) Text(order.cancellationReason!, style: TextStyle(color: K.cinza, fontSize: 12)),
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
            if (s.eta(order, DateTime.now()) case final eta?) ...[
              const SizedBox(height: 10),
              _EtaCard(text: eta, onTheWay: order.status == 'out_for_delivery'),
            ],
            if (!cancelled && order.awaitingPayment) ...[
              const SizedBox(height: 8),
              Text(
                s.t('st_awaiting_payment'),
                style: TextStyle(color: K.cajuEscuro, fontWeight: FontWeight.w600),
              ),
            ],
            if (order.status == 'delivered' && order.items.isNotEmpty) ...[
              const SizedBox(height: K.gap),
              Text(s.t('rate_title'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              for (final item in order.items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: KBox(
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                              if (item.label.isNotEmpty) Text(item.label, style: TextStyle(color: K.cinza, fontSize: 12)),
                            ],
                          ),
                        ),
                        if (item.reviewRating != null)
                          Stars(key: Key('rated_${item.id}'), value: item.reviewRating!.toDouble())
                        else
                          OutlinedButton(
                        key: Key('rate_${item.id}'),
                        // le thème donne aux boutons toute la largeur : ici, taille du texte (dans une ligne)
                        style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40)),
                        onPressed: () => _rate(order, item),
                        child: Text(s.t('rate_button')),
                      ),
                      ],
                    ),
                  ),
                ),
            ],
            if ((order.status == 'delivered' || cancelled) && order.items.isNotEmpty) ...[
              const SizedBox(height: K.gap),
              OutlinedButton.icon(
                key: const Key('order_again'),
                onPressed: _reordering ? null : () => _orderAgain(order),
                icon: _reordering ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.replay),
                label: Text(s.t('order_again')),
              ),
            ],
            if (order.deliveryCode != null && !cancelled && order.status != 'delivered') ...[
              const SizedBox(height: K.gap),
              _CodeCard(code: order.deliveryCode!, s: s),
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
                  Text(order.method == PaymentMethod.cashOnDelivery ? s.t('cash') : 'Orange Money', style: TextStyle(color: K.cinza, fontSize: 12)),
                  Divider(color: K.linha, height: 16),
                  Text(order.address.neighborhood, style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text(order.address.landmark, style: TextStyle(color: K.cinza, fontSize: 12)),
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
                    color: done ? K.verde : K.surface,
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

/// Code de remise : le client le donne au livreur, qui le tape pour confirmer la livraison.
class _CodeCard extends StatelessWidget {
  const _CodeCard({required this.code, required this.s});

  final String code;
  final S s;

  @override
  Widget build(BuildContext context) {
    return KBox(
      key: const Key('delivery_code'),
      child: Row(children: [
        Icon(Icons.pin_outlined, color: K.verde, size: 28),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(s.t('delivery_code'), style: const TextStyle(fontWeight: FontWeight.w700)),
            Text(s.t('delivery_code_hint'), style: TextStyle(color: K.cinza, fontSize: 12)),
          ]),
        ),
        const SizedBox(width: 8),
        Text(code, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: 4, color: K.verde)),
      ]),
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
          Text(s.t('your_courier'), style: TextStyle(color: K.cinza, fontSize: 12)),
          const SizedBox(height: 2),
          Row(
            children: [
              Icon(Icons.two_wheeler, color: K.verde),
              const SizedBox(width: 8),
              Expanded(
                child: Text(name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              ),
            ],
          ),
          Text(displayPhone(phone), style: TextStyle(color: K.cinza, fontSize: 12)),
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

/// Note (étoiles) et commentaire facultatif sur un article livré.
class _RateSheet extends StatefulWidget {
  const _RateSheet({required this.item, required this.s});

  final OrderLine item;
  final S s;

  @override
  State<_RateSheet> createState() => _RateSheetState();
}

class _RateSheetState extends State<_RateSheet> {
  int _rating = 0;
  final _comment = TextEditingController();

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.item.name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          Center(
            child: Stars(value: _rating.toDouble(), size: 40, onTap: (v) => setState(() => _rating = v)),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('rate_comment'),
            controller: _comment,
            maxLines: 3,
            maxLength: 1000,
            decoration: InputDecoration(labelText: s.t('rate_comment')),
          ),
          const SizedBox(height: 8),
          FilledButton(
            key: const Key('rate_send'),
            onPressed: _rating == 0 ? null : () => Navigator.pop(context, (_rating, _comment.text)),
            child: Text(s.t('rate_send')),
          ),
        ],
      ),
    );
  }
}

/// Arrivée prévue : heure (avant le départ) ou « le livreur arrive d'ici… » (en route).
class _EtaCard extends StatelessWidget {
  const _EtaCard({required this.text, required this.onTheWay});

  final String text;
  final bool onTheWay;

  @override
  Widget build(BuildContext context) => Container(
        key: const Key('order_eta'),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: onTheWay ? K.cajuClaro : K.verdeClaro, borderRadius: BorderRadius.circular(12)),
        child: Row(children: [
          Icon(onTheWay ? Icons.two_wheeler : Icons.schedule, color: onTheWay ? K.cajuEscuro : K.verde),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: TextStyle(fontWeight: FontWeight.w700, color: onTheWay ? K.cajuEscuro : K.verdeEscuro))),
        ]),
      );
}
