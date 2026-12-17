import 'package:material_ui/material_ui.dart';

import '../state/app_state.dart';
import '../l10n.dart';
import '../theme.dart';
import '../widgets/theme_button.dart';
import '../models.dart';
import 'account_pages.dart';
import 'delivery_screen.dart';
import 'favorites_screen.dart';
import 'login_screen.dart';

/// Conta : accueil personnalisé, « A minha conta » (commandes, avis, favoris, vus récemment),
/// « Definições » (adresse, données, langue, confidentialité, fermeture du compte), aide.
class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  void _push(BuildContext context, Widget page) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  Future<void> _closeAccount(BuildContext context) async {
    final app = AppScope.of(context);
    final s = app.s;
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(s.t('close_account')),
        content: Text(s.t('close_account_text')),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: Text(s.t('cancel'))),
          FilledButton(
            key: const Key('close_account_confirm'),
            style: FilledButton.styleFrom(backgroundColor: K.terra),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(s.t('close_account_confirm')),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context)..clearSnackBars();
    try {
      await app.closeAccount();
      messenger.showSnackBar(SnackBar(content: Text(s.t('account_closed')), behavior: SnackBarBehavior.floating));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(s.error(e)), behavior: SnackBarBehavior.floating));
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    final user = app.user;
    final name = user?.name?.trim() ?? '';
    final toReview = app.orders.where((o) => o.status == 'delivered').expand((o) => o.items).where((i) => i.reviewRating == null).length;

    return Scaffold(
      appBar: AppBar(title: Text(s.t('account')), actions: const [ThemeButton()]),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          // bienvenue
          Container(
            color: K.surface,
            padding: const EdgeInsets.fromLTRB(K.screen, 18, K.screen, 18),
            child: user != null
                ? Row(children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: K.verdeClaro,
                      child: Text(name.isEmpty ? '?' : name.characters.first.toUpperCase(), style: TextStyle(color: K.verde, fontWeight: FontWeight.w800, fontSize: 20)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(name.isEmpty ? s.t('hello') : s.tf('hello_name', {'name': name.split(' ').first}), key: const Key('account_hello'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                        Text(displayPhone(user.phone), style: TextStyle(color: K.cinza)),
                        if (user.email?.isNotEmpty ?? false) Text(user.email!, style: TextStyle(color: K.cajuEscuro, fontSize: 13)),
                      ]),
                    ),
                  ])
                : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(s.t('hello'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text(s.t('welcome_guest'), style: TextStyle(color: K.cinza)),
                    const SizedBox(height: 12),
                    FilledButton(
                      style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                      onPressed: () => _push(context, const LoginScreen()),
                      child: Text(s.t('sign_in')),
                    ),
                  ]),
          ),
          const SizedBox(height: 8),
          _Tile(icon: Icons.help_outline, label: s.t('help_support'), onTap: () => _push(context, const HelpScreen())),

          _Section(s.t('my_account')),
          _Tile(icon: Icons.inventory_2_outlined, label: s.t('my_orders'), count: app.orders.length, onTap: () => _push(context, const OrdersScreen())),
          _Tile(icon: Icons.rate_review_outlined, label: s.t('my_reviews'), count: toReview, onTap: () => _push(context, const MyReviewsScreen())),
          _Tile(key: const Key('account_favorites'), icon: Icons.favorite_border, label: s.t('favorites'), count: app.favorites.length, onTap: () => _push(context, const FavoritesScreen())),
          _Tile(key: const Key('account_recent'), icon: Icons.history, label: s.t('recently_viewed'), count: app.recent.length, onTap: () => _push(context, const RecentlyViewedScreen())),
          if (app.orders.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(K.screen, 12, K.screen, 0),
              child: Column(children: [for (final o in app.orders.take(3)) OrderTile(o)]),
            ),
          ],

          _Section(s.t('settings')),
          _Tile(
            icon: Icons.place_outlined,
            label: s.t('delivery_address'),
            subtitle: app.address == null ? s.t('no_address') : '${app.address!.neighborhood} · ${app.address!.landmark}',
            onTap: () => _push(context, const DeliveryScreen(editOnly: true)),
          ),
          if (user != null) _Tile(icon: Icons.manage_accounts_outlined, label: s.t('account_details'), onTap: () => _push(context, const ProfileScreen())),
          if (user != null)
            _Tile(
              key: const Key('account_password'),
              icon: Icons.lock_outline,
              label: s.t('password_page'),
              subtitle: user.hasPassword ? null : s.t('choose_password'),
              onTap: () => _push(context, const PasswordScreen()),
            ),
          if (user != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: K.screen),
              child: SwitchListTile(
                key: const Key('favorite_alerts'),
                value: user.notifyFavorites,
                onChanged: (on) => app.setFavoriteAlerts(on).catchError((Object e) {
                  if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.error(e))));
                }),
                secondary: Icon(Icons.notifications_active_outlined, color: K.noite),
                title: Text(s.t('favorite_alerts'), style: const TextStyle(fontSize: 15)),
                subtitle: Text(s.t('favorite_alerts_hint'), style: TextStyle(fontSize: 12.5, color: K.cinza)),
                contentPadding: EdgeInsets.zero,
                activeThumbColor: K.verde,
              ),
            ),
          // suggestions « Para si » : connecté ou non (identifiant anonyme du téléphone)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: K.screen),
            child: SwitchListTile(
              key: const Key('personalized'),
              value: app.personalized,
              onChanged: app.setPersonalized,
              secondary: Icon(Icons.auto_awesome_outlined, color: K.noite),
              title: Text(s.t('personalized'), style: const TextStyle(fontSize: 15)),
              subtitle: Text(s.t('personalized_hint'), style: TextStyle(fontSize: 12.5, color: K.cinza)),
              contentPadding: EdgeInsets.zero,
              activeThumbColor: K.verde,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(K.screen, 12, K.screen, 4),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Padding(padding: EdgeInsets.only(top: 8), child: Icon(Icons.translate, color: K.noite)),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Padding(padding: const EdgeInsets.only(top: 8), child: Text(s.t('language'), style: const TextStyle(fontSize: 15))),
                  const SizedBox(height: 4),
                  Wrap(spacing: 6, runSpacing: 4, children: [
                for (final l in S.locales)
                  ChoiceChip(
                    label: Text(S.localeNames[l]!),
                    selected: app.locale == l,
                    onSelected: (_) => app.setLocale(l),
                    selectedColor: K.verdeClaro,
                    showCheckmark: false,
                    visualDensity: VisualDensity.compact,
                    side: BorderSide(color: app.locale == l ? K.verde : K.linha, width: 2),
                    shape: const StadiumBorder(),
                  ),
                  ]),
                ]),
              ),
            ]),
          ),
          _Tile(icon: Icons.privacy_tip_outlined, label: s.t('privacy_policy'), onTap: () => _push(context, const PrivacyScreen())),
          if (user != null) ...[
            _Tile(key: const Key('close_account'), icon: Icons.no_accounts_outlined, label: s.t('close_account'), color: K.terra, onTap: () => _closeAccount(context)),
            _Tile(icon: Icons.logout, label: s.t('sign_out'), onTap: app.signOut),
          ],

          if (app.repository.isDemo) ...[
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: K.screen),
              child: Column(children: [
                SwitchListTile(
                  value: app.offline,
                  onChanged: (_) => app.toggleOffline(),
                  title: Text(s.t('simulate_offline')),
                  contentPadding: EdgeInsets.zero,
                  activeThumbColor: K.verde,
                ),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: K.cajuClaro, borderRadius: BorderRadius.circular(8)),
                  child: Text(s.t('demo_mode'), style: const TextStyle(fontSize: 12)),
                ),
              ]),
            ),
          ],
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(top: 16),
        padding: const EdgeInsets.fromLTRB(K.screen, 10, K.screen, 6),
        width: double.infinity,
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: K.linha))),
        child: Text(title.toUpperCase(), style: TextStyle(color: K.cinza, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: .6)),
      );
}

/// Ligne d'entrée du compte : icône, libellé, compteur éventuel, flèche.
class _Tile extends StatelessWidget {
  const _Tile({super.key, required this.icon, required this.label, required this.onTap, this.subtitle, this.count = 0, Color? color}) : _color = color;

  final IconData icon;
  final String label;
  final String? subtitle;
  final int count;
  final Color? _color;
  Color get color => _color ?? K.noite;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: color),
      title: Text(label, style: TextStyle(color: color, fontSize: 15)),
      subtitle: subtitle == null ? null : Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: K.cinza, fontSize: 12)),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        if (count > 0)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(color: K.verdeClaro, borderRadius: BorderRadius.circular(999)),
            child: Text('$count', style: TextStyle(color: K.verde, fontSize: 12, fontWeight: FontWeight.w700)),
          ),
        Icon(Icons.chevron_right, color: K.cinza),
      ]),
    );
  }
}
