import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/demo_repository.dart';
import '../data/offline_repository.dart';
import '../l10n.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Commande passée : référence, total, prochaines étapes ; pour Orange Money, paiement à confirmer et suivi.
class ConfirmationScreen extends StatefulWidget {
  const ConfirmationScreen({super.key, required this.order});

  final PlacedOrder order;

  @override
  State<ConfirmationScreen> createState() => _ConfirmationScreenState();
}

class _ConfirmationScreenState extends State<ConfirmationScreen> with WidgetsBindingObserver {
  late PlacedOrder _order = widget.order;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Retour dans l'app après la page Orange Money : on vérifie tout de suite.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _order.awaitingPayment) _check(quiet: true);
  }

  Future<void> _check({bool quiet = false}) async {
    final app = AppScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _checking = true);
    try {
      final order = await app.refreshOrder(_order.reference);
      if (!mounted) return;
      setState(() => _order = order);
      if (!quiet && order.awaitingPayment) messenger.showSnackBar(SnackBar(content: Text(app.s.t('pay_still_pending'))));
    } catch (e) {
      if (!quiet) messenger.showSnackBar(SnackBar(content: Text(app.s.error(e)), backgroundColor: K.terra));
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _pay() async {
    final app = AppScope.of(context);
    final wrapped = app.repository;
    final repo = wrapped is OfflineRepository ? wrapped.inner : wrapped;
    if (repo is DemoRepository) {
      // démo : page Orange Money simulée dans l'app
      final success = await showModalBottomSheet<bool>(
        context: context,
        builder: (_) => _OrangeSimulator(order: _order, s: app.s),
      );
      if (success == null) return;
      repo.settlePayment(_order.reference, success);
      await _check(quiet: true);
      return;
    }
    final url = _order.paymentUrl;
    if (url == null) return _check();
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).s;
    final order = _order;
    final orange = order.method == PaymentMethod.orangeMoney;
    final failed = order.paymentState == PaymentState.failed;

    // Fond crème : icônes sombres dans la barre d'état.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: const Color(0x00000000)),
      child: Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const SizedBox(height: 32),
              Center(
                child: Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: failed ? const Color(0xFFF6DED7) : (order.awaitingPayment ? K.cajuClaro : K.verdeClaro),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    failed ? Icons.close_rounded : (order.awaitingPayment ? Icons.phone_android : Icons.check_rounded),
                    color: failed ? K.terra : (order.awaitingPayment ? K.cajuEscuro : K.verde),
                    size: 52,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                failed ? s.t('pay_failed') : (order.awaitingPayment ? s.t('pay_om_title') : s.t('order_placed')),
                key: const Key('order_title'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                '${s.t('order_ref')} ${order.reference}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 15, color: K.verde, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 20),
              KBox(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LineRow(s.t(order.paymentState == PaymentState.paid ? 'total_paid' : 'total_pay'), fcfa(order.total), bold: true),
                    const SizedBox(height: 6),
                    Text(
                      !orange ? s.t('cash') : (order.paymentState == PaymentState.paid ? s.t('paid_online') : 'Orange Money'),
                      style: TextStyle(color: order.paymentState == PaymentState.paid ? K.verde : K.cinza, fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                    Text('${order.address.neighborhood} · ${order.address.landmark}', style: const TextStyle(color: K.cinza, fontSize: 12)),
                    if (s.eta(order, DateTime.now()) case final eta?) ...[
                      const SizedBox(height: 6),
                      Row(children: [
                        const Icon(Icons.schedule, size: 16, color: K.verde),
                        const SizedBox(width: 6),
                        Expanded(child: Text(eta, key: const Key('confirmation_eta'), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13))),
                      ]),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (order.awaitingPayment) ...[
                Text(s.t('pay_om_note'), style: const TextStyle(color: K.cinza)),
                const SizedBox(height: 16),
                FilledButton.icon(
                  key: const Key('pay_orange'),
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFFFF7900)),
                  onPressed: _checking ? null : _pay,
                  icon: const Icon(Icons.phone_android),
                  label: Text(s.t('pay_om_button')),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  key: const Key('pay_check'),
                  onPressed: _checking ? null : _check,
                  child: _checking ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : Text(s.t('pay_check')),
                ),
              ] else if (orange && !failed)
                Text(s.t('pay_ok'), style: const TextStyle(color: K.cinza))
              else if (!orange)
                Text(
                  s.t('order_next').replaceAll('{total}', fcfa(order.total)),
                  key: const Key('order_next'),
                  style: const TextStyle(color: K.cinza),
                ),
              const SizedBox(height: 24),
              FilledButton(
                style: order.awaitingPayment ? FilledButton.styleFrom(backgroundColor: K.cinza) : null,
                onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
                child: Text(s.t('back_home')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Démo : imitation de la page Orange Money (aucun vrai paiement).
class _OrangeSimulator extends StatelessWidget {
  const _OrangeSimulator({required this.order, required this.s});

  final PlacedOrder order;
  final S s;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0xFFFF7900), width: 6)),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(s.t('om_sim_title'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text('Kumpra · ${order.reference}', style: const TextStyle(color: K.cinza)),
          const SizedBox(height: 10),
          Text(fcfa(order.total), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('om_pay'),
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFFF7900)),
            onPressed: () => Navigator.pop(context, true),
            child: Text(s.t('om_pay')),
          ),
          TextButton(key: const Key('om_refuse'), onPressed: () => Navigator.pop(context, false), child: Text(s.t('om_refuse'))),
        ],
      ),
    );
  }
}
