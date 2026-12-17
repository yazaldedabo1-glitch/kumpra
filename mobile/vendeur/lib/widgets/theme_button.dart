import 'package:material_ui/material_ui.dart';

import '../state/app_state.dart';
import '../theme.dart';

/// Bouton palette (en haut à droite) : ouvre le choix du thème ; le choix est gardé sur le téléphone.
class ThemeButton extends StatelessWidget {
  const ThemeButton({super.key, this.color = Colors.white});

  final Color color;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).s;
    return IconButton(
      key: const Key('theme_button'),
      tooltip: s.t('theme'),
      icon: Icon(Icons.palette_outlined, color: color),
      onPressed: () => showThemePicker(context),
    );
  }
}

Future<void> showThemePicker(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) {
      final app = AppScope.of(sheetContext);
      final s = app.s;
      return SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(K.screen, 0, K.screen, K.screen),
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(s.t('theme_pick'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            ),
            for (final p in kThemes)
              _ThemeTile(
                palette: p,
                label: s.t('theme_${p.id}'),
                selected: p.id == app.theme,
                onTap: () {
                  app.setTheme(p.id);
                  Navigator.of(sheetContext).pop();
                },
              ),
          ],
        ),
      );
    },
  );
}

class _ThemeTile extends StatelessWidget {
  const _ThemeTile({required this.palette, required this.label, required this.selected, required this.onTap});

  final KPalette palette;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected ? K.verdeClaro : K.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(K.radiusCard),
          side: BorderSide(color: selected ? K.verde : K.linha, width: 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key('theme_${palette.id}'),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                _Preview(palette),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                ),
                if (selected) Icon(Icons.check_circle, color: K.verde),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Mini-aperçu : barre du haut, fond, bouton accent.
class _Preview extends StatelessWidget {
  const _Preview(this.p);

  final KPalette p;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 64,
      height: 44,
      decoration: BoxDecoration(
        color: p.areia,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: p.linha),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(height: 14, color: p.dark ? p.verdeEscuro : p.verde),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(5),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(3)),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Container(
                    width: 16,
                    decoration: BoxDecoration(color: p.caju, borderRadius: BorderRadius.circular(3)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
