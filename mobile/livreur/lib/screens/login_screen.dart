import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/demo_repository.dart';
import '../l10n.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Connexion : numéro de téléphone, puis code reçu par WhatsApp ou SMS.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phone = TextEditingController();
  final _code = TextEditingController();
  String? _sentTo;
  String _channel = 'sms';
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _phone.dispose();
    _code.dispose();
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

  void _verify() => _run(() => AppScope.of(context).signIn(_sentTo!, _code.text.trim()));

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;

    // Le bandeau vert passe sous la barre d'état (icônes blanches).
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: const Color(0x00000000)),
      child: Scaffold(
        backgroundColor: K.areia,
        body: SafeArea(
          top: false,
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              Container(
                color: K.verde,
                padding: EdgeInsets.fromLTRB(24, 40 + MediaQuery.paddingOf(context).top, 24, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const KumpraLogo(height: 34),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        const Icon(Icons.two_wheeler, color: K.caju, size: 26),
                        const SizedBox(width: 8),
                        Text(
                          s.t('courier_app'),
                          style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(s.t('login_title'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    Text(s.t('login_note'), style: const TextStyle(color: K.cinza)),
                    const SizedBox(height: 20),
                    if (_sentTo == null) ...[
                      TextField(
                        key: const Key('phone'),
                        controller: _phone,
                        keyboardType: TextInputType.phone,
                        autofillHints: const [AutofillHints.telephoneNumber],
                        decoration: InputDecoration(labelText: s.t('phone'), prefixText: '+245 ', hintText: '955 12 34 56'),
                        onSubmitted: (_) => _sendCode(),
                      ),
                      const SizedBox(height: 16),
                      FilledButton(onPressed: _busy ? null : _sendCode, child: Text(s.t('send_code'))),
                    ] else ...[
                      Text('${s.t(_channel == 'whatsapp' ? 'code_sent_whatsapp' : 'code_sent_sms')} ${displayPhone(_sentTo!)}'),
                      const SizedBox(height: 12),
                      TextField(
                        key: const Key('code'),
                        controller: _code,
                        autofocus: true,
                        keyboardType: TextInputType.number,
                        autofillHints: const [AutofillHints.oneTimeCode],
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                        style: const TextStyle(fontSize: 22, letterSpacing: 8, fontWeight: FontWeight.w700),
                        decoration: InputDecoration(labelText: s.t('code')),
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
                    if (_busy)
                      const Padding(
                        padding: EdgeInsets.only(top: 16),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 14),
                        child: Text(
                          _error!,
                          key: const Key('login_error'),
                          style: const TextStyle(color: K.terra, fontWeight: FontWeight.w600),
                        ),
                      ),
                    if (app.demo) ...[
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: K.cajuClaro, borderRadius: BorderRadius.circular(K.radiusField)),
                        child: Text('${s.t('demo_hint')} (${DemoRepository.demoPhone})', style: const TextStyle(fontSize: 13)),
                      ),
                    ],
                    const SizedBox(height: 20),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      children: [
                        for (final l in ['pt', 'kea', 'fr'])
                          ChoiceChip(label: Text(S.localeNames[l]!), selected: app.locale == l, onSelected: (_) => app.setLocale(l)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
