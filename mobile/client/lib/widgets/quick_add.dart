import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';

/// « + » sur une carte : une seule variante en stock → ajout direct ; sinon, choix du modèle dans une petite fenêtre.
Future<void> quickAdd(BuildContext context, Product p) async {
  final app = AppScope.of(context);
  final s = app.s;
  final available = p.variants.where((v) => v.stock > 0).toList();
  if (available.isEmpty) return;
  var variant = available.first;
  if (available.length > 1) {
    final chosen = await showModalBottomSheet<Variant>(
      context: context,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(K.screen),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(s.t('quick_add_choose'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              const SizedBox(height: 2),
              Text(
                p.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: K.cinza, fontSize: 13),
              ),
              const SizedBox(height: 8),
              for (final v in available)
                ListTile(
                  key: Key('quick_variant_${v.id}'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(v.label),
                  subtitle: v.stock <= 3 ? Text(s.tf('stock_left', {'n': v.stock}), style: TextStyle(color: K.terra, fontSize: 12)) : null,
                  trailing: Text(fcfa(v.price), style: const TextStyle(fontWeight: FontWeight.w700)),
                  onTap: () => Navigator.pop(sheet, v),
                ),
            ],
          ),
        ),
      ),
    );
    if (chosen == null || !context.mounted) return;
    variant = chosen;
  }
  final ok = app.add(p, variant);
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        content: Text(ok ? s.t('added') : s.t('out_of_stock')),
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
        backgroundColor: ok ? K.verdeEscuro : K.terra,
        action: ok ? SnackBarAction(label: s.t('cart'), textColor: Colors.white, onPressed: app.showCart) : null,
      ),
    );
}
