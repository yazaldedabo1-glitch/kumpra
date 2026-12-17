import 'package:material_ui/material_ui.dart';

import '../l10n.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/markdown_text.dart';
import 'identity_screen.dart';

/// Inscription du vendeur en un seul formulaire : compte (nom, téléphone, e-mail, mot de passe),
/// boutique, et conditions (contrat vendeur) lues puis cochées. Reste ensuite la vérification d'identité.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _password2 = TextEditingController();
  final _shop = TextEditingController();
  final _neighborhood = TextEditingController();
  final _whatsapp = TextEditingController();
  final _description = TextEditingController();
  Future<ContractInfo>? _contract;
  String? _readLocale; // langue dans laquelle les conditions ont été lues
  bool _accepted = false;
  bool _showPassword = false;
  bool _busy = false;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _contract ??= AppScope.of(context).publicContract();
  }

  @override
  void dispose() {
    for (final c in [_name, _phone, _email, _password, _password2, _shop, _neighborhood, _whatsapp, _description]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _readTerms() async {
    final app = AppScope.of(context);
    try {
      final info = await _contract!;
      if (!mounted) return;
      final locale = await Navigator.of(context).push<String>(MaterialPageRoute(builder: (_) => ContractReader(info: info, initialLocale: _readLocale ?? app.locale)));
      if (locale != null && mounted) setState(() => _readLocale = locale);
    } catch (e) {
      if (mounted) {
        setState(() => _contract = app.publicContract());
        toast(context, app.s.error(e));
      }
    }
  }

  Future<void> _submit() async {
    final app = AppScope.of(context);
    final s = app.s;
    setState(() => _error = null);
    if (!_form.currentState!.validate()) return;
    if (!_accepted) {
      setState(() => _error = s.t('terms_required'));
      return;
    }
    setState(() => _busy = true);
    final nav = Navigator.of(context);
    try {
      final contract = await _contract!;
      await app.register(
        name: _name.text,
        phone: normalizePhone(_phone.text)!,
        email: _email.text,
        password: _password.text,
        shopName: _shop.text,
        neighborhood: _neighborhood.text,
        whatsapp: _whatsapp.text.trim().isEmpty ? null : _whatsapp.text.trim(),
        description: _description.text,
        contract: contract,
        contractLocale: _readLocale ?? app.locale,
      );
      // Étape suivante directe : scan de la pièce d'identité et vidéo selfie.
      nav.popUntil((r) => r.isFirst);
      nav.push(MaterialPageRoute<void>(builder: (_) => const IdentityScreen()));
    } catch (e) {
      if (mounted) setState(() => _error = s.error(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    String? required(String? v) => (v ?? '').trim().length < 2 ? s.t('required') : null;
    Widget title(String key) => Padding(
          padding: const EdgeInsets.only(top: 18, bottom: 10),
          child: Text(s.t(key), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        );

    return Scaffold(
      backgroundColor: K.areia,
      appBar: AppBar(title: Text(s.t('register_title'))),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(K.screen),
          children: [
            Text(s.t('register_intro'), style: TextStyle(color: K.cinza)),
            title('section_account'),
            TextFormField(key: const Key('reg_name'), controller: _name, textCapitalization: TextCapitalization.words, autofillHints: const [AutofillHints.name], decoration: InputDecoration(labelText: s.t('full_name')), validator: required),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('reg_phone'),
              controller: _phone,
              keyboardType: TextInputType.phone,
              autofillHints: const [AutofillHints.telephoneNumber],
              decoration: InputDecoration(labelText: s.t('phone'), prefixText: '+245 ', hintText: '955 12 34 56'),
              validator: (v) => normalizePhone(v ?? '') == null ? s.t('invalid_phone') : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('reg_email'),
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              autofillHints: const [AutofillHints.email],
              decoration: InputDecoration(labelText: s.t('email_optional')),
              validator: (v) => (v ?? '').trim().isEmpty || RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v!.trim()) ? null : s.t('invalid_email'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('reg_password'),
              controller: _password,
              obscureText: !_showPassword,
              autocorrect: false,
              enableSuggestions: false,
              autofillHints: const [AutofillHints.newPassword],
              decoration: InputDecoration(
                labelText: s.t('password'),
                helperText: s.t('password_short'),
                suffixIcon: IconButton(
                  icon: Icon(_showPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                  onPressed: () => setState(() => _showPassword = !_showPassword),
                ),
              ),
              validator: (v) => (v ?? '').length < 8 ? s.t('password_short') : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('reg_password2'),
              controller: _password2,
              obscureText: !_showPassword,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(labelText: s.t('password_confirm')),
              validator: (v) => v != _password.text ? s.t('password_mismatch') : null,
            ),
            title('section_shop'),
            TextFormField(key: const Key('reg_shop'), controller: _shop, maxLength: 100, textCapitalization: TextCapitalization.words, decoration: InputDecoration(labelText: s.t('shop_name')), validator: required),
            const SizedBox(height: 8),
            TextFormField(key: const Key('reg_neighborhood'), controller: _neighborhood, decoration: InputDecoration(labelText: s.t('neighborhood'), hintText: 'Bandim, Pluba, Cuntum…'), validator: required),
            const SizedBox(height: 12),
            TextFormField(controller: _whatsapp, keyboardType: TextInputType.phone, decoration: InputDecoration(labelText: s.t('whatsapp'), prefixText: '+245 ')),
            const SizedBox(height: 12),
            TextFormField(controller: _description, maxLines: 3, maxLength: 2000, decoration: InputDecoration(labelText: s.t('description'))),
            title('section_terms'),
            OutlinedButton.icon(key: const Key('read_terms'), onPressed: _readTerms, icon: const Icon(Icons.description_outlined), label: Text(s.t('read_terms'))),
            const SizedBox(height: 6),
            CheckboxListTile(
              key: const Key('reg_terms'),
              value: _accepted,
              onChanged: (v) => setState(() => _accepted = v ?? false),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
              title: Text(s.t('terms_check'), style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
            Text(s.t('terms_note'), style: TextStyle(color: K.cinza, fontSize: 13)),
            const SizedBox(height: 16),
            FilledButton(key: const Key('reg_submit'), onPressed: _busy ? null : _submit, child: Text(s.t('create_account'))),
            if (_busy) const Padding(padding: EdgeInsets.only(top: 12), child: Center(child: CircularProgressIndicator())),
            if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Notice(_error!, tone: 'red', key: const Key('reg_error'))),
            TextButton(onPressed: _busy ? null : () => Navigator.of(context).pop(), child: Text(s.t('have_account'))),
          ],
        ),
      ),
    );
  }
}

/// Lecture des conditions (contrat vendeur) dans les trois langues ; renvoie la langue lue.
class ContractReader extends StatefulWidget {
  const ContractReader({super.key, required this.info, required this.initialLocale});

  final ContractInfo info;
  final String initialLocale;

  @override
  State<ContractReader> createState() => _ContractReaderState();
}

class _ContractReaderState extends State<ContractReader> {
  late String _lang = widget.info.texts.containsKey(widget.initialLocale) ? widget.initialLocale : widget.info.texts.keys.first;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).s;
    final text = widget.info.texts[_lang]!;
    return Scaffold(
      backgroundColor: K.areia,
      appBar: AppBar(title: Text(s.t('section_terms'))),
      body: ListView(
        padding: const EdgeInsets.all(K.screen),
        children: [
          Wrap(spacing: 8, children: [
            for (final l in S.locales)
              if (widget.info.texts.containsKey(l))
                ChoiceChip(key: Key('lang_$l'), label: Text(S.localeNames[l]!), selected: _lang == l, onSelected: (_) => setState(() => _lang = l)),
          ]),
          const SizedBox(height: 12),
          KCard(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(text.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text('${s.t('version')} ${widget.info.version}', style: TextStyle(color: K.cinza, fontSize: 12)),
              const SizedBox(height: 8),
              MarkdownText(text.body),
            ]),
          ),
          const SizedBox(height: 16),
          FilledButton(key: const Key('terms_close'), onPressed: () => Navigator.of(context).pop(_lang), child: Text(s.t('close'))),
        ],
      ),
    );
  }
}
