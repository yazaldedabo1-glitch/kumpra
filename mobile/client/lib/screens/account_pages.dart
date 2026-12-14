import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'favorites_screen.dart';
import 'order_screen.dart';
import 'product_screen.dart';

/// Numéro WhatsApp de l'équipe (--dart-define=SUPPORT_WHATSAPP=+245…) ; vide : bouton caché.
const supportWhatsapp = String.fromEnvironment('SUPPORT_WHATSAPP');

/// Ligne d'une commande (Conta et « As minhas encomendas »).
class OrderTile extends StatelessWidget {
  const OrderTile(this.order, {super.key});

  final PlacedOrder order;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).s;
    final o = order;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        key: Key('order_${o.reference}'),
        borderRadius: BorderRadius.circular(K.radiusCard),
        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => OrderScreen(reference: o.reference))),
        child: KBox(
          child: Row(children: [
            const Icon(Icons.receipt_long_outlined, color: K.verde),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(o.reference, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text('${o.address.neighborhood} · ${o.method == PaymentMethod.cashOnDelivery ? s.t('cash') : 'Orange Money'}', style: const TextStyle(color: K.cinza, fontSize: 12)),
              ]),
            ),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(fcfa(o.total), style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              OrderStatusPill(o),
            ]),
            const Icon(Icons.chevron_right, color: K.cinza),
          ]),
        ),
      ),
    );
  }
}

/// Pastille de statut d'une commande.
class OrderStatusPill extends StatelessWidget {
  const OrderStatusPill(this.order, {super.key});

  final PlacedOrder order;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).s;
    final key = order.awaitingPayment ? 'awaiting_payment' : order.status;
    final (Color bg, Color fg) = switch (key) {
      'delivered' => (K.verdeClaro, K.verde),
      'cancelled' || 'returned' => (const Color(0xFFF6DED7), K.terra),
      'awaiting_payment' => (K.cajuClaro, K.cajuEscuro),
      _ => (const Color(0xFFEDEBE6), const Color(0xFF4A4A4A)),
    };
    return Container(
      key: Key('order_status_${order.reference}'),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(s.t('st_$key'), style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w700)),
    );
  }
}

/// « As minhas encomendas » : toutes les commandes, tirer pour relire.
class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    return Scaffold(
      appBar: AppBar(title: Text(s.t('my_orders'))),
      body: RefreshIndicator(
        color: K.verde,
        onRefresh: app.loadOrders,
        child: ListView(padding: const EdgeInsets.all(K.screen), children: [
          if (app.orders.isEmpty) Text(s.t('no_orders'), style: const TextStyle(color: K.cinza)),
          for (final o in app.orders) OrderTile(o),
        ]),
      ),
    );
  }
}

/// « As minhas avaliações » : articles livrés, notés ou à noter (la notation se fait dans la commande).
class MyReviewsScreen extends StatelessWidget {
  const MyReviewsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    final lines = [
      for (final o in app.orders.where((o) => o.status == 'delivered'))
        for (final item in o.items) (order: o, item: item),
    ]..sort((a, b) => (a.item.reviewRating == null ? 0 : 1).compareTo(b.item.reviewRating == null ? 0 : 1));
    return Scaffold(
      appBar: AppBar(title: Text(s.t('my_reviews'))),
      body: ListView(padding: const EdgeInsets.all(K.screen), children: [
        if (lines.isEmpty) Text(s.t('reviews_empty'), style: const TextStyle(color: K.cinza)),
        for (final l in lines)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              borderRadius: BorderRadius.circular(K.radiusCard),
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => OrderScreen(reference: l.order.reference))),
              child: KBox(
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(l.item.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text(l.order.reference, style: const TextStyle(color: K.cinza, fontSize: 12)),
                    ]),
                  ),
                  if (l.item.reviewRating == null)
                    Pill(s.t('to_review'), background: K.cajuClaro, color: const Color(0xFF7A5200))
                  else
                    Row(children: [for (var i = 1; i <= 5; i++) Icon(i <= l.item.reviewRating! ? Icons.star : Icons.star_border, size: 16, color: K.caju)]),
                  const Icon(Icons.chevron_right, color: K.cinza),
                ]),
              ),
            ),
          ),
      ]),
    );
  }
}

/// « Vistos recentemente » : gardés sur le téléphone, utiles hors ligne.
class RecentlyViewedScreen extends StatelessWidget {
  const RecentlyViewedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    final list = app.recent;
    return Scaffold(
      appBar: AppBar(title: Text(s.t('recently_viewed')), actions: [
        if (list.isNotEmpty) TextButton(onPressed: app.clearRecent, child: Text(s.t('clear_history'), style: const TextStyle(color: Colors.white))),
      ]),
      body: list.isEmpty
          ? Center(child: Padding(padding: const EdgeInsets.all(K.screen), child: Text(s.t('recent_empty'), textAlign: TextAlign.center, style: const TextStyle(color: K.cinza))))
          : GridView(
              padding: const EdgeInsets.all(K.screen),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 10, mainAxisSpacing: 10, mainAxisExtent: ProductCard.height(context)),
              children: [
                for (final p in list)
                  ProductCard(
                    product: p,
                    favorite: app.isFavorite(p),
                    onFavorite: () => toggleFavoriteWithNotice(context, p),
                    outOfStockLabel: s.t('out_of_stock'),
                    categoryKey: '',
                    onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ProductScreen(product: p, categoryName: '', categoryKey: ''))),
                  ),
              ],
            ),
    );
  }
}

/// « Dados da conta » : nom et e-mail ; le téléphone reste l'identifiant.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final _name = TextEditingController(text: AppScope.of(context).user?.name ?? '');
  late final _email = TextEditingController(text: AppScope.of(context).user?.email ?? '');
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final app = AppScope.of(context);
    final email = _email.text.trim();
    if (email.isNotEmpty && !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      setState(() => _error = app.s.t('email_invalid'));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await app.updateProfile(name: _name.text.trim().isEmpty ? null : _name.text.trim(), email: email.isEmpty ? null : email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(app.s.t('saved')), behavior: SnackBarBehavior.floating));
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) setState(() => _error = app.s.error(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    return Scaffold(
      appBar: AppBar(title: Text(s.t('account_details'))),
      body: ListView(padding: const EdgeInsets.all(K.screen), children: [
        TextField(key: const Key('profile_name'), controller: _name, maxLength: 80, decoration: InputDecoration(labelText: s.t('full_name'))),
        const SizedBox(height: 8),
        TextField(key: const Key('profile_email'), controller: _email, keyboardType: TextInputType.emailAddress, decoration: InputDecoration(labelText: s.t('email_optional'))),
        const SizedBox(height: 16),
        KBox(
          child: Row(children: [
            const Icon(Icons.phone_android, color: K.cinza),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(displayPhone(app.user?.phone ?? ''), style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(s.t('phone_login_hint'), style: const TextStyle(color: K.cinza, fontSize: 12)),
              ]),
            ),
          ]),
        ),
        if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: const TextStyle(color: K.terra))),
        const SizedBox(height: 20),
        FilledButton(key: const Key('profile_save'), onPressed: _busy ? null : _save, child: Text(s.t('save'))),
      ]),
    );
  }
}

/// Aide : questions fréquentes et contact WhatsApp de l'équipe.
class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).s;
    return Scaffold(
      appBar: AppBar(title: Text(s.t('help_support'))),
      body: ListView(padding: const EdgeInsets.all(K.screen), children: [
        if (supportWhatsapp.isNotEmpty) ...[
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: K.whatsapp),
            onPressed: () => launchUrl(Uri.parse('https://wa.me/${supportWhatsapp.replaceAll(RegExp(r'\D'), '')}'), mode: LaunchMode.externalApplication),
            icon: const Icon(Icons.chat_outlined),
            label: Text(s.t('contact_whatsapp')),
          ),
          const SizedBox(height: 20),
        ],
        Text(s.t('faq'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
        const SizedBox(height: 8),
        for (final k in ['order', 'pay', 'delivery', 'track', 'sellers'])
          Card(
            elevation: 0,
            color: Colors.white,
            margin: const EdgeInsets.only(bottom: 8),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(K.radiusCard), side: const BorderSide(color: K.linha)),
            child: ExpansionTile(
              shape: const Border(),
              title: Text(s.t('faq_${k}_q'), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              expandedAlignment: Alignment.centerLeft,
              children: [Text(s.t('faq_${k}_a'))],
            ),
          ),
      ]),
    );
  }
}

/// Politique de confidentialité (résumé clair, dans la langue choisie).
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).s;
    return Scaffold(
      appBar: AppBar(title: Text(s.t('privacy_policy'))),
      body: ListView(padding: const EdgeInsets.all(K.screen), children: [Text(s.t('privacy_text'), style: const TextStyle(height: 1.45))]),
    );
  }
}

/// Choisir (compte créé par code SMS) ou changer le mot de passe.
class PasswordScreen extends StatefulWidget {
  const PasswordScreen({super.key});

  @override
  State<PasswordScreen> createState() => _PasswordScreenState();
}

class _PasswordScreenState extends State<PasswordScreen> {
  final _current = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _show = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save(bool hasPassword) async {
    final app = AppScope.of(context);
    if (_password.text.length < 8) return setState(() => _error = app.s.t('password_short'));
    if (_password.text != _confirm.text) return setState(() => _error = app.s.t('password_mismatch'));
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await app.setPassword(current: hasPassword ? _current.text : null, password: _password.text);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(app.s.t('saved')), behavior: SnackBarBehavior.floating));
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) setState(() => _error = app.s.error(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _field(TextEditingController c, String label, Key key, {String? helper}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          key: key,
          controller: c,
          obscureText: !_show,
          autocorrect: false,
          enableSuggestions: false,
          decoration: InputDecoration(
            labelText: label,
            helperText: helper,
            suffixIcon: IconButton(
              icon: Icon(_show ? Icons.visibility_off_outlined : Icons.visibility_outlined),
              onPressed: () => setState(() => _show = !_show),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    final hasPassword = app.user?.hasPassword ?? true;
    return Scaffold(
      appBar: AppBar(title: Text(s.t('password_page'))),
      body: ListView(padding: const EdgeInsets.all(K.screen), children: [
        Text(s.t(hasPassword ? 'password_page_note' : 'choose_password'), style: const TextStyle(color: K.cinza)),
        const SizedBox(height: 16),
        if (hasPassword) _field(_current, s.t('current_password'), const Key('password_current')),
        _field(_password, s.t('new_password'), const Key('password_new'), helper: s.t('password_hint')),
        _field(_confirm, s.t('password_confirm'), const Key('password_confirm')),
        const SizedBox(height: 4),
        FilledButton(key: const Key('password_save'), onPressed: _busy ? null : () => _save(hasPassword), child: Text(s.t('save'))),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Text(_error!, key: const Key('password_error'), style: const TextStyle(color: K.terra, fontWeight: FontWeight.w600)),
          ),
      ]),
    );
  }
}
