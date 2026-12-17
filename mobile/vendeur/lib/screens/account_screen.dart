import 'package:material_ui/material_ui.dart';

import '../l10n.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'contract_screen.dart';
import 'identity_screen.dart';

/// Compte : boutique, contrat (copie PDF), identité, langue, déconnexion.
class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    final shop = app.shop!;
    void open(Widget w) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => w));

    return ListView(
      padding: const EdgeInsets.all(K.screen),
      children: [
        KCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(shop.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              Text('${shop.neighborhood} · ${displayPhone(app.seller?.phone ?? shop.phone ?? '')}', style: TextStyle(color: K.cinza)),
              const SizedBox(height: 8),
              Pill(s.t('status_verified'), tone: 'green'),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (!shop.contractOk) ...[Notice(s.t('contract_new_version'), icon: Icons.update), const SizedBox(height: 8)],
        KCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              ListTile(
                key: const Key('open_contract'),
                leading: const Icon(Icons.description_outlined),
                title: Text(s.t('my_contract')),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => open(const ContractScreen()),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.badge_outlined),
                title: Text(s.t('my_identity')),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => open(const IdentityScreen()),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Notice(s.t('alerts_note'), tone: 'green', icon: Icons.notifications_active_outlined),
        SectionTitle(s.t('language')),
        Wrap(
          spacing: 8,
          children: [for (final l in S.locales) ChoiceChip(label: Text(S.localeNames[l]!), selected: app.locale == l, onSelected: (_) => app.setLocale(l))],
        ),
        const SizedBox(height: 24),
        OutlinedButton.icon(key: const Key('logout'), onPressed: app.signOut, icon: const Icon(Icons.logout), label: Text(s.t('logout'))),
      ],
    );
  }
}
