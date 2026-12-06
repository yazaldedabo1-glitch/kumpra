import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Connexion par numéro + code (WhatsApp, repli SMS). Renvoie true une fois connecté.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.initialPhone});

  /// Prérempli avec le téléphone de livraison saisi juste avant.
  final String? initialPhone;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  late final _phone = TextEditingController(text: widget.initialPhone == null ? '' : localPhone(widget.initialPhone!));
  final _code = TextEditingController();
  final _name = TextEditingController();
  String? _sentTo;
  String _channel = 'sms';
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _phone.dispose();
    _code.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } catch (e) {
      if (mounted) setState(() => _error = AppScope.of(context).s.error(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _sendCode() {
    final app = AppScope.of(context);
    final phone = normalizePhone(_phone.text);
    if (phone == null) {
      setState(() => _error = app.s.t('invalid_phone'));
      return;
    }
    _run(() async {
      final channel = await app.repository.requestCode(phone);
      setState(() {
        _sentTo = phone;
        _channel = channel;
      });
    });
  }

  void _verify() {
    final app = AppScope.of(context);
    final navigator = Navigator.of(context);
    _run(() async {
      await app.signIn(_sentTo!, _code.text.trim(), name: _name.text);
      navigator.pop(true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;

    return Scaffold(
      appBar: AppBar(title: Text(s.t('login_title'))),
      body: ListView(padding: const EdgeInsets.all(K.screen + 4), children: [
        Text(s.t('login_note'), style: const TextStyle(color: K.cinza)),
        const SizedBox(height: 18),
        if (_sentTo == null) ...[
          TextField(
            key: const Key('login_phone'),
            controller: _phone,
            keyboardType: TextInputType.phone,
            autofillHints: const [AutofillHints.telephoneNumber],
            decoration: InputDecoration(labelText: s.t('phone'), prefixText: '+245 ', hintText: '955 00 00 00'),
            onSubmitted: (_) => _sendCode(),
          ),
          const SizedBox(height: 16),
          FilledButton(onPressed: _busy ? null : _sendCode, child: Text(s.t('send_code'))),
        ] else ...[
          Text('${s.t(_channel == 'whatsapp' ? 'code_sent_whatsapp' : 'code_sent_sms')} $_sentTo'),
          const SizedBox(height: 12),
          TextField(
            key: const Key('login_code'),
            controller: _code,
            autofocus: true,
            keyboardType: TextInputType.number,
            autofillHints: const [AutofillHints.oneTimeCode],
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
            style: const TextStyle(fontSize: 22, letterSpacing: 8, fontWeight: FontWeight.w700),
            decoration: InputDecoration(labelText: s.t('code')),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('login_name'),
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(labelText: s.t('your_name')),
            onSubmitted: (_) => _verify(),
          ),
          const SizedBox(height: 16),
          FilledButton(onPressed: _busy ? null : _verify, child: Text(s.t('enter'))),
          TextButton(
            onPressed: _busy
                ? null
                : () => setState(() {
                      _sentTo = null;
                      _code.clear();
                    }),
            child: Text(s.t('change_number')),
          ),
        ],
        if (_busy) const Padding(padding: EdgeInsets.only(top: 16), child: Center(child: CircularProgressIndicator())),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Text(_error!, key: const Key('login_error'), style: const TextStyle(color: K.terra, fontWeight: FontWeight.w600)),
          ),
        if (app.repository.isDemo && _sentTo != null) ...[
          const SizedBox(height: 20),
          KBox(child: Text(s.t('demo_code'), style: const TextStyle(fontSize: 13))),
        ],
      ]),
    );
  }
}
