import 'package:material_ui/material_ui.dart';

import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Étape 1 : la boutique (création, ou modification avant validation).
class ShopFormScreen extends StatefulWidget {
  const ShopFormScreen({super.key, this.editing = false});

  final bool editing;

  @override
  State<ShopFormScreen> createState() => _ShopFormScreenState();
}

class _ShopFormScreenState extends State<ShopFormScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name, _neighborhood, _whatsapp, _description;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final shop = widget.editing ? context.getInheritedWidgetOfExactType<AppScope>()!.notifier!.shop : null;
    _name = TextEditingController(text: shop?.name ?? '');
    _neighborhood = TextEditingController(text: shop?.neighborhood ?? '');
    _whatsapp = TextEditingController(text: shop?.whatsapp == null ? '' : displayPhone(shop!.whatsapp!));
    _description = TextEditingController(text: shop?.description ?? '');
  }

  @override
  void dispose() {
    for (final c in [_name, _neighborhood, _whatsapp, _description]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final app = AppScope.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final whatsapp = _whatsapp.text.trim().isEmpty ? null : _whatsapp.text.trim();
      if (widget.editing) {
        await app.updateShop(name: _name.text, neighborhood: _neighborhood.text, whatsapp: whatsapp, description: _description.text);
        if (mounted) Navigator.of(context).pop();
      } else {
        await app.createShop(name: _name.text, neighborhood: _neighborhood.text, whatsapp: whatsapp, description: _description.text);
      }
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
    String? required(String? v) => (v ?? '').trim().length < 2 ? s.t('required') : null;

    final form = Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            key: const Key('shop_name'),
            controller: _name,
            maxLength: 100,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(labelText: s.t('shop_name')),
            validator: required,
          ),
          const SizedBox(height: 8),
          TextFormField(
            key: const Key('shop_neighborhood'),
            controller: _neighborhood,
            decoration: InputDecoration(labelText: s.t('neighborhood'), hintText: 'Bandim, Pluba, Cuntum…'),
            validator: required,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _whatsapp,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(labelText: s.t('whatsapp'), prefixText: '+245 '),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _description,
            maxLines: 3,
            maxLength: 2000,
            decoration: InputDecoration(labelText: s.t('description')),
          ),
          const SizedBox(height: 8),
          FilledButton(key: const Key('shop_save'), onPressed: _busy ? null : _save, child: Text(s.t(widget.editing ? 'save_action' : 'continue'))),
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
    );

    return Scaffold(
      backgroundColor: K.areia,
      appBar: AppBar(
        title: Text(s.t(widget.editing ? 'edit_shop' : 'open_shop_title')),
        actions: [if (!widget.editing) IconButton(tooltip: s.t('logout'), icon: const Icon(Icons.logout), onPressed: app.signOut)],
      ),
      body: ListView(
        padding: const EdgeInsets.all(K.screen),
        children: [
          if (!widget.editing) ...[
            Text(s.t('open_shop_text'), style: TextStyle(color: K.cinza)),
            const SizedBox(height: 16),
            Text(s.t('step_shop'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
          ],
          form,
        ],
      ),
    );
  }
}
