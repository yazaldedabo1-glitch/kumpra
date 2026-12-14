import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

enum _Mode { password, create, code }

/// Connexion par téléphone ou e-mail + mot de passe (par défaut), création de compte,
/// ou code WhatsApp/SMS en secours. Renvoie true une fois connecté.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.initialPhone});

  /// Prérempli avec le téléphone de livraison saisi juste avant.
  final String? initialPhone;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  late final String _initial = widget.initialPhone == null ? '' : localPhone(widget.initialPhone!);
  late final _login = TextEditingController(text: _initial);
  late final _phone = TextEditingController(text: _initial);
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _name = TextEditingController();
  _Mode _mode = _Mode.password;
  bool _showPassword = false;
  String? _sentTo;
  String _channel = 'sms';
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_login, _phone, _password, _confirm, _email, _code, _name]) {
      c.dispose();
    }
    super.dispose();
  }

  void _switch(_Mode mode) => setState(() {
        _mode = mode;
        _error = null;
        _sentTo = null;
        _password.clear();
        _confirm.clear();
      });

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

  void _fail(String key) => setState(() => _error = AppScope.of(context).s.t(key));

  void _passwordLogin() {
    final app = AppScope.of(context);
    final navigator = Navigator.of(context);
    final raw = _login.text.trim();
    final login = raw.contains('@') ? raw.toLowerCase() : normalizePhone(raw);
    if (login == null) return _fail('invalid_phone');
    if (_password.text.isEmpty) return _fail('login_failed');
    _run(() async {
      await app.signInWithPassword(login, _password.text);
      navigator.pop(true);
    });
  }

  void _register() {
    final app = AppScope.of(context);
    final navigator = Navigator.of(context);
    final phone = normalizePhone(_phone.text);
    final email = _email.text.trim();
    if (_name.text.trim().length < 2) return _fail('name_required');
    if (phone == null) return _fail('invalid_phone');
    if (email.isNotEmpty && !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) return _fail('email_invalid');
    if (_password.text.length < 8) return _fail('password_short');
    if (_password.text != _confirm.text) return _fail('password_mismatch');
    _run(() async {
      await app.register(name: _name.text.trim(), phone: phone, email: email.isEmpty ? null : email, password: _password.text);
      navigator.pop(true);
    });
  }

  void _sendCode() {
    final app = AppScope.of(context);
    final phone = normalizePhone(_phone.text);
    if (phone == null) return _fail('invalid_phone');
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

  Widget _passwordField(S s, TextEditingController c, String label, {required Key key, String? helper, VoidCallback? onSubmitted}) => TextField(
        key: key,
        controller: c,
        obscureText: !_showPassword,
        autocorrect: false,
        enableSuggestions: false,
        autofillHints: const [AutofillHints.password],
        decoration: InputDecoration(
          labelText: label,
          helperText: helper,
          suffixIcon: IconButton(
            tooltip: s.t('show_password'),
            icon: Icon(_showPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined),
            onPressed: () => setState(() => _showPassword = !_showPassword),
          ),
        ),
        onSubmitted: onSubmitted == null ? null : (_) => onSubmitted(),
      );

  Widget _phoneField(S s, {VoidCallback? onSubmitted}) => TextField(
        key: const Key('login_phone'),
        controller: _phone,
        keyboardType: TextInputType.phone,
        autofillHints: const [AutofillHints.telephoneNumber],
        decoration: InputDecoration(labelText: s.t('phone'), prefixText: '+245 ', hintText: '955 00 00 00'),
        onSubmitted: onSubmitted == null ? null : (_) => onSubmitted(),
      );

  List<Widget> _passwordMode(S s) => [
        Text(s.t('login_password_note'), style: const TextStyle(color: K.cinza)),
        const SizedBox(height: 18),
        TextField(
          key: const Key('login_id'),
          controller: _login,
          keyboardType: TextInputType.emailAddress,
          autocorrect: false,
          autofillHints: const [AutofillHints.username],
          decoration: InputDecoration(labelText: s.t('login_id'), hintText: '955 00 00 00'),
        ),
        const SizedBox(height: 12),
        _passwordField(s, _password, s.t('password'), key: const Key('login_password'), onSubmitted: _passwordLogin),
        const SizedBox(height: 16),
        FilledButton(key: const Key('login_submit'), onPressed: _busy ? null : _passwordLogin, child: Text(s.t('enter'))),
        const SizedBox(height: 8),
        OutlinedButton(key: const Key('login_create'), onPressed: _busy ? null : () => _switch(_Mode.create), child: Text(s.t('create_account'))),
        TextButton(key: const Key('login_use_code'), onPressed: _busy ? null : () => _switch(_Mode.code), child: Text(s.t('login_with_code'))),
      ];

  List<Widget> _createMode(S s) => [
        Text(s.t('create_account_note'), style: const TextStyle(color: K.cinza)),
        const SizedBox(height: 18),
        TextField(
          key: const Key('register_name'),
          controller: _name,
          maxLength: 80,
          textCapitalization: TextCapitalization.words,
          autofillHints: const [AutofillHints.name],
          decoration: InputDecoration(labelText: s.t('full_name')),
        ),
        _phoneField(s),
        const SizedBox(height: 12),
        TextField(
          key: const Key('register_email'),
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          autocorrect: false,
          autofillHints: const [AutofillHints.email],
          decoration: InputDecoration(labelText: s.t('email_optional')),
        ),
        const SizedBox(height: 12),
        _passwordField(s, _password, s.t('password'), key: const Key('register_password'), helper: s.t('password_hint')),
        const SizedBox(height: 12),
        _passwordField(s, _confirm, s.t('password_confirm'), key: const Key('register_confirm'), onSubmitted: _register),
        const SizedBox(height: 16),
        FilledButton(key: const Key('register_submit'), onPressed: _busy ? null : _register, child: Text(s.t('create_account'))),
        TextButton(onPressed: _busy ? null : () => _switch(_Mode.password), child: Text(s.t('have_account'))),
      ];

  List<Widget> _codeMode(S s) => [
        Text(s.t('login_note'), style: const TextStyle(color: K.cinza)),
        const SizedBox(height: 18),
        if (_sentTo == null) ...[
          _phoneField(s, onSubmitted: _sendCode),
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
        TextButton(onPressed: _busy ? null : () => _switch(_Mode.password), child: Text(s.t('login_with_password'))),
      ];

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    final demoNote = !app.repository.isDemo
        ? null
        : _mode == _Mode.password
            ? s.t('demo_password')
            : _mode == _Mode.code && _sentTo != null
                ? s.t('demo_code')
                : null;

    return Scaffold(
      appBar: AppBar(title: Text(s.t(_mode == _Mode.create ? 'create_account' : 'login_title'))),
      body: AutofillGroup(
        child: ListView(padding: const EdgeInsets.all(K.screen + 4), children: [
          ...switch (_mode) {
            _Mode.password => _passwordMode(s),
            _Mode.create => _createMode(s),
            _Mode.code => _codeMode(s),
          },
          if (_busy) const Padding(padding: EdgeInsets.only(top: 16), child: Center(child: CircularProgressIndicator())),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Text(_error!, key: const Key('login_error'), style: const TextStyle(color: K.terra, fontWeight: FontWeight.w600)),
            ),
          if (demoNote != null) ...[
            const SizedBox(height: 20),
            KBox(child: Text(demoNote, style: const TextStyle(fontSize: 13))),
          ],
        ]),
      ),
    );
  }
}
