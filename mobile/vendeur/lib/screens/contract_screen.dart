import 'package:material_ui/material_ui.dart';

import '../l10n.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/markdown_text.dart';

/// Contrat vendeur : lecture en portugais, kriol ou français, case à cocher, nom, validation,
/// puis copie PDF téléchargeable.
class ContractScreen extends StatefulWidget {
  const ContractScreen({super.key});

  @override
  State<ContractScreen> createState() => _ContractScreenState();
}

class _ContractScreenState extends State<ContractScreen> {
  Future<ContractInfo>? _loading;
  String? _lang;
  final _name = TextEditingController();
  bool _checked = false;
  bool _busy = false;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loading == null) {
      final app = AppScope.of(context);
      _lang = app.locale;
      _name.text = app.seller?.name ?? '';
      _loading = app.contract();
    }
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _accept(ContractInfo info) async {
    final app = AppScope.of(context);
    if (_name.text.trim().length < 3) {
      setState(() => _error = app.s.t('contract_name_short'));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await app.acceptContract(version: info.version, locale: _lang!, signerName: _name.text.trim());
      if (mounted) setState(() => _loading = app.contract());
    } catch (e) {
      if (mounted) setState(() => _error = app.s.error(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _download() async {
    final app = AppScope.of(context);
    try {
      final url = await app.contractCopyLink();
      if (!mounted) return;
      if (url == null) {
        toast(context, app.s.t('contract_demo_copy'));
      } else {
        await openLink(context, url);
      }
    } catch (e) {
      if (mounted) toast(context, app.s.error(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    return Scaffold(
      backgroundColor: K.areia,
      appBar: AppBar(title: Text(s.t('contract_title'))),
      body: FutureBuilder<ContractInfo>(
        future: _loading,
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(s.error(snap.error!)),
                  TextButton(onPressed: () => setState(() => _loading = app.contract()), child: Text(s.t('retry'))),
                ],
              ),
            );
          }
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final info = snap.data!;
          final text = info.texts[_lang] ?? info.texts.values.first;
          final accepted = info.accepted;
          return ListView(
            padding: const EdgeInsets.all(K.screen),
            children: [
              if (accepted != null && accepted.current) ...[
                _AcceptedCard(agreement: accepted, s: s, onDownload: _download),
                const SizedBox(height: 12),
              ] else ...[
                if (accepted != null) ...[Notice(s.t('contract_new_version'), icon: Icons.update), const SizedBox(height: 12)],
                Text(s.t('contract_intro'), style: TextStyle(color: K.cinza)),
                const SizedBox(height: 10),
              ],
              Wrap(
                spacing: 8,
                children: [
                  for (final l in S.locales)
                    if (info.texts.containsKey(l))
                      ChoiceChip(key: Key('lang_$l'), label: Text(S.localeNames[l]!), selected: _lang == l, onSelected: (_) => setState(() => _lang = l)),
                ],
              ),
              const SizedBox(height: 12),
              KCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(text.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text('${s.t('version')} ${info.version}', style: TextStyle(color: K.cinza, fontSize: 12)),
                    const SizedBox(height: 8),
                    MarkdownText(text.body),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (accepted == null || !accepted.current)
                KCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        key: const Key('signer_name'),
                        controller: _name,
                        textCapitalization: TextCapitalization.words,
                        decoration: InputDecoration(labelText: s.t('contract_name')),
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 8),
                      CheckboxListTile(
                        key: const Key('contract_check'),
                        value: _checked,
                        onChanged: (v) => setState(() => _checked = v ?? false),
                        controlAffinity: ListTileControlAffinity.leading,
                        contentPadding: EdgeInsets.zero,
                        title: Text(s.t('contract_check'), style: const TextStyle(fontWeight: FontWeight.w700)),
                      ),
                      const SizedBox(height: 8),
                      FilledButton(
                        key: const Key('contract_accept'),
                        onPressed: _busy || !_checked || _name.text.trim().isEmpty ? null : () => _accept(info),
                        child: Text(s.t('contract_accept')),
                      ),
                      if (_busy)
                        const Padding(
                          padding: EdgeInsets.only(top: 12),
                          child: Center(child: CircularProgressIndicator()),
                        ),
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Notice(_error!, tone: 'red'),
                        ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _AcceptedCard extends StatelessWidget {
  const _AcceptedCard({required this.agreement, required this.s, required this.onDownload});

  final Agreement agreement;
  final S s;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    final at = agreement.acceptedAt;
    final when = at == null
        ? ''
        : '${at.day.toString().padLeft(2, '0')}/${at.month.toString().padLeft(2, '0')}/${at.year} ${at.hour.toString().padLeft(2, '0')}:${at.minute.toString().padLeft(2, '0')}';
    return KCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.verified, color: K.verde),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  s.t('contract_accepted'),
                  key: const Key('contract_accepted'),
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${s.t('contract_accepted_on')} ${agreement.signerName} · $when · ${S.localeNames[agreement.locale] ?? agreement.locale}',
            style: TextStyle(color: K.cinza),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            key: const Key('contract_download'),
            onPressed: onDownload,
            icon: const Icon(Icons.download),
            label: Text(s.t('contract_download')),
          ),
        ],
      ),
    );
  }
}
