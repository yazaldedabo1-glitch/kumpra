import 'package:material_ui/material_ui.dart';

import '../l10n.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/theme_button.dart';

/// Cash encaissé à remettre à Kumpra, langue, déconnexion.
class CashScreen extends StatelessWidget {
  const CashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;

    return Scaffold(
      appBar: AppBar(title: Text(s.t('tab_cash')), actions: const [ThemeButton()]),
      body: RefreshIndicator(
        color: K.verde,
        onRefresh: app.refresh,
        child: ListView(
          padding: const EdgeInsets.all(K.screen),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: K.verdeEscuro, borderRadius: BorderRadius.circular(K.radiusCard)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.t('cash_in_hand'), style: const TextStyle(color: Colors.white70)),
                const SizedBox(height: 6),
                Text(fcfa(app.cash.cashInHand), key: const Key('cash_in_hand'), style: TextStyle(color: K.caju, fontSize: 32, fontWeight: FontWeight.w800)),
                Text(s.count(app.cash.deliveries, 'deliveries_unreconciled_one', 'deliveries_unreconciled'), style: const TextStyle(color: Colors.white)),
                const SizedBox(height: 12),
                Text(s.t('cash_hand_note'), style: const TextStyle(color: Colors.white, fontSize: 13)),
              ]),
            ),
            SectionTitle(s.t('today_report')),
            KCard(
              key: const Key('cash_today'),
              child: Column(children: [
                _line(s.t('done_today'), '${app.cash.todayDelivered}'),
                _line(s.t('failed_today'), '${app.cash.todayFailed}', color: app.cash.todayFailed > 0 ? K.terra : null),
                _line(s.t('collected_today'), fcfa(app.cash.todayCash)),
                Divider(color: K.linha),
                _line(s.t('to_hand_back'), fcfa(app.cash.cashInHand), bold: true),
              ]),
            ),
            SectionTitle(s.t('language')),
            KCard(
              padding: const EdgeInsets.all(10),
              child: Wrap(spacing: 8, children: [
                for (final l in S.locales)
                  ChoiceChip(label: Text(S.localeNames[l]!), selected: app.locale == l, onSelected: (_) => app.setLocale(l)),
              ]),
            ),
            const SizedBox(height: 20),
            if (app.courier != null)
              Text('${app.courier!.name} · ${displayPhone(app.courier!.phone)}', textAlign: TextAlign.center, style: TextStyle(color: K.cinza)),
            const SizedBox(height: 8),
            if (app.courier != null)
              TextButton.icon(
                key: const Key('change_password'),
                onPressed: () => showDialog<void>(context: context, builder: (_) => AppScope(state: app, child: const PasswordDialog())),
                icon: const Icon(Icons.lock_outline),
                label: Text(s.t('change_password')),
              ),
            OutlinedButton.icon(
              key: const Key('logout'),
              // des livraisons pas encore envoyées seraient perdues : on attend le réseau
              onPressed: () => app.pendingActions > 0
                  ? ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.t('pending_logout')), backgroundColor: K.terra))
                  : app.signOut(),
              icon: const Icon(Icons.logout),
              label: Text(s.t('logout')),
            ),
            if (app.demo)
              SwitchListTile(
                key: const Key('simulate_offline'),
                contentPadding: EdgeInsets.zero,
                title: Text(s.t('simulate_offline')),
                value: app.simulatingOffline,
                onChanged: (_) => app.toggleOffline(),
              ),
            if (app.demo)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(s.t('demo_mode'), textAlign: TextAlign.center, style: TextStyle(color: K.cinza, fontSize: 12)),
              ),
          ],
        ),
      ),
    );
  }
}

/// Changer le mot de passe donné par l'équipe.
class PasswordDialog extends StatefulWidget {
  const PasswordDialog({super.key});

  @override
  State<PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<PasswordDialog> {
  final _current = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final app = AppScope.of(context);
    final s = app.s;
    if (_password.text.length < 8) return setState(() => _error = s.t('password_short'));
    if (_password.text != _confirm.text) return setState(() => _error = s.t('password_mismatch'));
    setState(() {
      _busy = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await app.setPassword(current: _current.text, password: _password.text);
      navigator.pop();
      messenger.showSnackBar(SnackBar(content: Text(s.t('password_changed'))));
    } catch (e) {
      if (mounted) setState(() => _error = s.error(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _field(TextEditingController c, String label, Key key) => TextField(
        key: key,
        controller: c,
        obscureText: true,
        autocorrect: false,
        enableSuggestions: false,
        decoration: InputDecoration(labelText: label),
      );

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).s;
    return AlertDialog(
      title: Text(s.t('change_password')),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _field(_current, s.t('current_password'), const Key('password_current')),
          const SizedBox(height: 8),
          _field(_password, s.t('new_password'), const Key('password_new')),
          const SizedBox(height: 8),
          _field(_confirm, s.t('password_confirm'), const Key('password_confirm')),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(_error!, key: const Key('password_error'), style: TextStyle(color: K.terra, fontWeight: FontWeight.w600)),
            ),
        ]),
      ),
      actions: [
        TextButton(onPressed: _busy ? null : () => Navigator.of(context).pop(), child: Text(s.t('cancel'))),
        FilledButton(key: const Key('password_save'), onPressed: _busy ? null : _save, child: Text(s.t('save_action'))),
      ],
    );
  }
}

Widget _line(String label, String value, {Color? color, bool bold = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [
        Expanded(child: Text(label[0].toUpperCase() + label.substring(1), style: TextStyle(fontWeight: bold ? FontWeight.w700 : FontWeight.normal))),
        Text(value, style: TextStyle(fontWeight: FontWeight.w800, color: color, fontSize: bold ? 18 : 15)),
      ]),
    );
