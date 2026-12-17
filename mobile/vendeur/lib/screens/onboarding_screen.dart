import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/theme_button.dart';
import 'contract_screen.dart';
import 'identity_screen.dart';
import 'shop_form_screen.dart';

/// Ouverture de la boutique : boutique, identité, contrat, puis attente de la validation par Kumpra.
class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    final shop = app.shop!;
    final identityOk = shop.identity.complete;
    final contractOk = shop.contractOk;
    final (statusKey, tone) = switch (shop.status) {
      ShopStatus.pending => ('status_pending', 'yellow'),
      ShopStatus.rejected => ('status_rejected', 'red'),
      ShopStatus.suspended => ('status_suspended', 'red'),
      ShopStatus.verified => ('status_verified', 'green'),
    };

    void open(Widget screen) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));

    return Scaffold(
      backgroundColor: K.areia,
      appBar: AppBar(
        title: Text(s.t('steps_title')),
        actions: [
          const ThemeButton(),
          IconButton(tooltip: s.t('logout'), icon: const Icon(Icons.logout), onPressed: app.signOut),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: app.refresh,
        child: ListView(
          padding: const EdgeInsets.all(K.screen),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(shop.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                ),
                Pill(s.t(statusKey), tone: tone),
              ],
            ),
            Text(shop.neighborhood, style: TextStyle(color: K.cinza)),
            const SizedBox(height: 12),
            if (shop.statusReason != null) ...[
              Notice('${s.t('reason')} ${shop.statusReason}', tone: 'red', icon: Icons.info_outline),
              const SizedBox(height: 8),
              if (shop.status == ShopStatus.rejected) Text(s.t('rejected_fix'), style: TextStyle(color: K.cinza)),
              const SizedBox(height: 8),
            ],
            _Step(
              key: const Key('step_shop'),
              title: s.t('step_shop'),
              subtitle: shop.name,
              done: true,
              s: s,
              onTap: shop.inReview ? () => open(const ShopFormScreen(editing: true)) : null,
            ),
            _Step(
              key: const Key('step_identity'),
              title: s.t('step_identity'),
              subtitle: s.t('step_identity_sub'),
              done: identityOk,
              s: s,
              onTap: () => open(const IdentityScreen()),
            ),
            _Step(
              key: const Key('step_contract'),
              title: s.t('step_contract'),
              subtitle: s.t('step_contract_sub'),
              done: contractOk,
              s: s,
              onTap: () => open(const ContractScreen()),
            ),
            const SizedBox(height: 16),
            if (identityOk && contractOk && shop.status == ShopStatus.pending) Notice(s.t('waiting_review'), tone: 'green', icon: Icons.hourglass_top),
            const SizedBox(height: 12),
            Center(
              child: TextButton.icon(onPressed: app.loading ? null : app.refresh, icon: const Icon(Icons.refresh), label: Text(s.t('refresh'))),
            ),
            if (app.demo && identityOk && contractOk && shop.status == ShopStatus.pending)
              Center(
                child: TextButton(key: const Key('demo_verify'), onPressed: () => app.demoVerify(), child: Text(s.t('demo_verify'))),
              ),
          ],
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({super.key, required this.title, required this.subtitle, required this.done, required this.s, this.onTap});

  final String title, subtitle;
  final bool done;
  final dynamic s;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: KCard(
        onTap: onTap,
        child: Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: done ? K.verde : K.cajuClaro,
              child: Icon(done ? Icons.check : Icons.more_horiz, size: 18, color: done ? Colors.white : K.cajuInk),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5)),
                  Text(subtitle, style: TextStyle(color: K.cinza, fontSize: 13)),
                ],
              ),
            ),
            Pill(s.t(done ? 'step_done' : 'step_todo'), tone: done ? 'green' : 'yellow'),
            if (onTap != null) Icon(Icons.chevron_right, color: K.cinza),
          ],
        ),
      ),
    );
  }
}
