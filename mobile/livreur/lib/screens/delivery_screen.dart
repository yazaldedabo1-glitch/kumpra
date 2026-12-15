import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Détail d'une course : client, lieu (repère + GPS), boutiques, actions.
class DeliveryScreen extends StatefulWidget {
  const DeliveryScreen({super.key, required this.id});

  final int id;

  @override
  State<DeliveryScreen> createState() => _DeliveryScreenState();
}

class _DeliveryScreenState extends State<DeliveryScreen> {
  bool _busy = false;

  Future<void> _act(Future<void> Function() action, String doneKey) async {
    final app = AppScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    final before = app.pendingActions;
    try {
      await action();
      final queued = app.pendingActions > before;
      messenger.showSnackBar(SnackBar(content: Text(app.s.t(queued ? 'saved_offline' : doneKey)), backgroundColor: queued ? K.noite : K.verde));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(app.s.error(e)), backgroundColor: K.terra));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deliver(Delivery d) async {
    final result = await showModalBottomSheet<({int cash, String? code})>(
      context: context,
      isScrollControlled: true,
      backgroundColor: K.areia,
      builder: (_) => AppScope(state: AppScope.of(context), child: _DeliverSheet(expected: d.cashToCollect)),
    );
    if (result != null && mounted) await _act(() => AppScope.of(context).deliver(d.id, result.cash, code: result.code), 'done_delivered');
  }

  Future<void> _fail(Delivery d) async {
    final reason = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: K.areia,
      builder: (_) => AppScope(state: AppScope.of(context), child: const _FailSheet()),
    );
    if (reason != null && mounted) await _act(() => AppScope.of(context).fail(d.id, reason), 'done_failed');
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    final d = app.find(widget.id);
    if (d == null) return Scaffold(appBar: AppBar(), body: Center(child: Text(s.t('not_found'))));

    return Scaffold(
      appBar: AppBar(title: Text(d.reference)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(K.screen, K.screen, K.screen, 24),
        children: [
          Row(children: [
            StatusChip(status: d.status, s: s),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                // Course échouée : rien à encaisser, le motif suffit.
                d.status == DeliveryStatus.failed ? '' : (d.cashToCollect > 0 ? '${s.t('to_collect')}: ${fcfa(d.cashToCollect)}' : s.t('already_paid')),
                textAlign: TextAlign.end,
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: d.cashToCollect > 0 ? K.noite : K.verde),
              ),
            ),
          ]),
          if (d.status == DeliveryStatus.delivered)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(key: const Key('code_result'), children: [
                Icon(
                  d.codeConfirmed == true ? Icons.verified : Icons.help_outline,
                  size: 18,
                  color: d.codeConfirmed == true ? K.verde : (d.codeConfirmed == false ? K.terra : K.cinza),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    s.t(switch (d.codeConfirmed) { true => 'code_ok', false => 'code_wrong', null => 'code_none' }),
                    style: TextStyle(color: d.codeConfirmed == false ? K.terra : K.cinza),
                  ),
                ),
              ]),
            ),
          if (d.status == DeliveryStatus.failed && d.failureReason != null)
            Padding(padding: const EdgeInsets.only(top: 8), child: Text('${s.t('reason')}: ${d.failureReason}', style: TextStyle(color: K.terra))),
          if (d.status == DeliveryStatus.delivered && d.cashCollected != null)
            Padding(padding: const EdgeInsets.only(top: 8), child: Text('${s.t('collected')}: ${fcfa(d.cashCollected!)}${d.cashReconciled ? ' · ${s.t('handed_over')}' : ''}')),
          SectionTitle(s.t('destination')),
          KCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(d.neighborhood, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(Icons.flag_outlined, size: 18, color: K.terra),
                const SizedBox(width: 6),
                Expanded(child: Text(d.landmark, style: const TextStyle(fontSize: 15))),
              ]),
              const SizedBox(height: 4),
              Text('GPS ${d.latitude.toStringAsFixed(5)}, ${d.longitude.toStringAsFixed(5)}', style: TextStyle(color: K.cinza, fontSize: 12)),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: d.mapsUrl.isEmpty ? null : () => openMaps(context, d.mapsUrl),
                icon: const Icon(Icons.navigation_outlined),
                label: Text(s.t('navigate')),
              ),
            ]),
          ),
          SectionTitle(s.t('customer')),
          KCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(d.customerName ?? '—', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              Text(displayPhone(d.customerPhone), style: TextStyle(color: K.cinza)),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: OutlinedButton.icon(onPressed: () => callPhone(context, d.customerPhone), icon: const Icon(Icons.call), label: Text(s.t('call')))),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(foregroundColor: K.whatsapp, side: const BorderSide(color: K.whatsapp, width: 2)),
                    onPressed: () => openWhatsapp(context, d.customerPhone),
                    icon: const Icon(Icons.chat_outlined),
                    label: Text(s.t('whatsapp')),
                  ),
                ),
              ]),
              if (d.notes != null && d.notes!.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: K.cajuClaro, borderRadius: BorderRadius.circular(K.radiusField)),
                  child: Text('${s.t('notes')}: ${d.notes}'),
                ),
              ],
            ]),
          ),
          SectionTitle(s.t('pickups')),
          for (final p in d.pickups)
            Padding(
              padding: const EdgeInsets.only(bottom: K.gap),
              child: KCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Icon(Icons.storefront, color: K.verde),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(p.shop, style: const TextStyle(fontWeight: FontWeight.w700)),
                        if (p.neighborhood != null) Text(p.neighborhood!, style: TextStyle(color: K.cinza, fontSize: 13)),
                      ]),
                    ),
                    if (p.phone != null) IconButton(tooltip: s.t('call'), onPressed: () => callPhone(context, p.phone!), icon: Icon(Icons.call, color: K.verde)),
                  ]),
                  Divider(color: K.linha),
                  for (final i in p.items)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(children: [
                        Text('${i.quantity} ×', style: const TextStyle(fontWeight: FontWeight.w800)),
                        const SizedBox(width: 8),
                        Expanded(child: Text(i.attributes.isEmpty ? i.name : '${i.name} · ${i.attributes}')),
                      ]),
                    ),
                ]),
              ),
            ),
        ],
      ),
      bottomNavigationBar: d.status.active ? _actions(d, s) : null,
    );
  }

  Widget _actions(Delivery d, S s) {
    final app = AppScope.of(context);
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(K.screen, 10, K.screen, 10),
        decoration: BoxDecoration(color: K.surface, border: Border(top: BorderSide(color: K.linha))),
        child: _busy
            ? const SizedBox(height: K.touch, child: Center(child: CircularProgressIndicator()))
            : Column(mainAxisSize: MainAxisSize.min, children: [
                if (d.status == DeliveryStatus.assigned)
                  FilledButton.icon(
                    key: const Key('pickup'),
                    onPressed: () => _act(() => app.pickUp(d.id), 'done_picked'),
                    icon: const Icon(Icons.inventory_2_outlined),
                    label: Text(s.t('picked_all')),
                  )
                else
                  FilledButton.icon(
                    key: const Key('deliver'),
                    onPressed: () => _deliver(d),
                    icon: const Icon(Icons.check_circle_outline),
                    label: Text(s.t('mark_delivered')),
                  ),
                TextButton(
                  key: const Key('fail'),
                  style: TextButton.styleFrom(foregroundColor: K.terra),
                  onPressed: () => _fail(d),
                  child: Text(s.t('mark_failed')),
                ),
              ]),
      ),
    );
  }
}

/// Saisie du cash encaissé, prérempli avec le montant attendu.
class _DeliverSheet extends StatefulWidget {
  const _DeliverSheet({required this.expected});

  final int expected;

  @override
  State<_DeliverSheet> createState() => _DeliverSheetState();
}

class _DeliverSheetState extends State<_DeliverSheet> {
  // Vide exprès : le livreur compte les billets et tape ce qu'il a reçu.
  final _amount = TextEditingController();
  final _code = TextEditingController();
  bool _checked = false;

  /// Le client n'a pas son code (SMS perdu…) : la remise reste possible, signalée à l'admin.
  bool _noCode = false;

  @override
  void dispose() {
    _amount.dispose();
    _code.dispose();
    super.dispose();
  }

  int? get _value => int.tryParse(_amount.text);
  bool get _codeReady => _noCode || _code.text.length == 4;

  void _confirm(int cash) => Navigator.pop(context, (cash: cash, code: _noCode ? null : _code.text));

  /// Code à 4 chiffres que le client a reçu par SMS ou voit dans son app.
  List<Widget> _codeSection(S s) => [
        TextField(
          key: const Key('delivery_code'),
          controller: _code,
          enabled: !_noCode,
          keyboardType: TextInputType.number,
          maxLength: 4,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: 12),
          decoration: InputDecoration(labelText: s.t('delivery_code'), helperText: s.t('delivery_code_hint'), counterText: ''),
          onChanged: (_) => setState(() {}),
        ),
        CheckboxListTile(
          key: const Key('no_code'),
          value: _noCode,
          onChanged: (v) => setState(() => _noCode = v ?? false),
          title: Text(s.t('delivery_no_code'), style: const TextStyle(fontSize: 14)),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
          activeColor: K.verde,
        ),
      ];

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).s;
    // déjà payé (Orange Money…) : rien à compter, on confirme seulement la remise du colis
    if (widget.expected == 0) {
      return Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(s.t('confirm_delivery'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Row(children: [
            Icon(Icons.verified, color: K.verde),
            const SizedBox(width: 8),
            Expanded(child: Text(s.t('already_paid'), key: const Key('prepaid'), style: TextStyle(color: K.verde, fontWeight: FontWeight.w700))),
          ]),
          const SizedBox(height: 6),
          Text(s.t('prepaid_hint'), style: TextStyle(color: K.cinza)),
          const SizedBox(height: 14),
          ..._codeSection(s),
          const SizedBox(height: 8),
          FilledButton(key: const Key('confirm_deliver'), onPressed: _codeReady ? () => _confirm(0) : null, child: Text(s.t('confirm'))),
          TextButton(onPressed: () => Navigator.pop(context), child: Text(s.t('cancel'))),
        ]),
      );
    }
    final differs = _value != null && _value != widget.expected;
    final canConfirm = _value != null && (!differs || _checked) && _codeReady;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(s.t('confirm_delivery'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 14),
          ..._codeSection(s),
          const SizedBox(height: 8),
          Text('${s.t('cash_expected')}: ${fcfa(widget.expected)}', style: TextStyle(color: K.cinza)),
          const SizedBox(height: 10),
          TextField(
            key: const Key('cash'),
            controller: _amount,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            decoration: InputDecoration(labelText: s.t('cash_received'), suffixText: 'FCFA', helperText: s.t('cash_count_hint')),
            onChanged: (_) => setState(() => _checked = false),
          ),
          if (differs) ...[
            Padding(padding: const EdgeInsets.only(top: 8), child: Text(s.t('cash_differs'), style: TextStyle(color: K.cajuEscuro, fontWeight: FontWeight.w600))),
            CheckboxListTile(
              key: const Key('cash_checked'),
              value: _checked,
              onChanged: (v) => setState(() => _checked = v ?? false),
              title: Text(s.t('cash_checked'), style: const TextStyle(fontSize: 14)),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
              activeColor: K.verde,
            ),
          ],
          const SizedBox(height: 16),
          FilledButton(key: const Key('confirm_deliver'), onPressed: canConfirm ? () => _confirm(_value!) : null, child: Text(s.t('confirm'))),
          TextButton(onPressed: () => Navigator.pop(context), child: Text(s.t('cancel'))),
        ]),
      ),
    );
  }
}

/// Motif d'échec : choix rapides ou texte libre.
class _FailSheet extends StatefulWidget {
  const _FailSheet();

  @override
  State<_FailSheet> createState() => _FailSheetState();
}

class _FailSheetState extends State<_FailSheet> {
  static const _reasons = ['r_absent', 'r_unreachable', 'r_refused', 'r_address', 'r_other'];
  String? _choice;
  final _other = TextEditingController();

  @override
  void dispose() {
    _other.dispose();
    super.dispose();
  }

  String? _reason(S s) {
    if (_choice == null) return null;
    if (_choice != 'r_other') return s.t(_choice!);
    final text = _other.text.trim();
    return text.isEmpty ? null : text;
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).s;
    final reason = _reason(s);

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(s.t('mark_failed'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final r in _reasons)
            ChoiceChip(
              key: Key(r),
              label: Text(s.t(r)),
              selected: _choice == r,
              selectedColor: K.terraClaro,
              onSelected: (_) => setState(() => _choice = r),
            ),
        ]),
        if (_choice == 'r_other') ...[
          const SizedBox(height: 12),
          TextField(
            key: const Key('other_reason'),
            controller: _other,
            maxLength: 255,
            decoration: InputDecoration(labelText: s.t('reason'), hintText: s.t('reason_hint')),
            onChanged: (_) => setState(() {}),
          ),
        ],
        const SizedBox(height: 16),
        FilledButton(
          key: const Key('confirm_fail'),
          style: FilledButton.styleFrom(backgroundColor: K.terra),
          onPressed: reason == null ? null : () => Navigator.pop(context, reason),
          child: Text(s.t('confirm')),
        ),
        TextButton(onPressed: () => Navigator.pop(context), child: Text(s.t('cancel'))),
      ]),
    );
  }
}
