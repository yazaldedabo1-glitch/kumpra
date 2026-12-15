import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';

/// Libellé d'un tri, dans la langue de l'app.
String sortLabel(S s, ProductSort sort) => s.t(switch (sort) {
      ProductSort.newest => 'sort_newest',
      ProductSort.priceAsc => 'sort_price_asc',
      ProductSort.priceDesc => 'sort_price_desc',
      ProductSort.bestSelling => 'sort_best_selling',
    });

/// Barre « Ordenar » et « Filtros » au-dessus d'une liste de produits.
class FilterBar extends StatelessWidget {
  const FilterBar({super.key, required this.filter, required this.onChanged});

  final ProductFilter filter;
  final ValueChanged<ProductFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).s;
    return Row(children: [
      Expanded(
        child: OutlinedButton.icon(
          key: const Key('sort'),
          onPressed: () => _pickSort(context, s),
          icon: const Icon(Icons.swap_vert, size: 18),
          label: Text(sortLabel(s, filter.sort), maxLines: 1, overflow: TextOverflow.ellipsis),
          style: _style(active: filter.sort != ProductSort.newest),
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: OutlinedButton.icon(
          key: const Key('filters'),
          onPressed: () => _pickFilters(context),
          icon: Badge(isLabelVisible: filter.hasFilters, smallSize: 8, backgroundColor: K.terra, child: const Icon(Icons.tune, size: 18)),
          label: Text(s.t('filters'), maxLines: 1, overflow: TextOverflow.ellipsis),
          style: _style(active: filter.hasFilters),
        ),
      ),
    ]);
  }

  ButtonStyle _style({required bool active}) => OutlinedButton.styleFrom(
        foregroundColor: active ? K.verde : K.cinza,
        side: BorderSide(color: active ? K.verde : K.linha),
        visualDensity: VisualDensity.compact,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      );

  Future<void> _pickSort(BuildContext context, S s) async {
    final picked = await showModalBottomSheet<ProductSort>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(s.t('sort_label'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          ),
          for (final sort in ProductSort.values)
            ListTile(
              key: Key('sort_${sort.api}'),
              title: Text(sortLabel(s, sort)),
              trailing: sort == filter.sort ? Icon(Icons.check, color: K.verde) : null,
              onTap: () => Navigator.of(context).pop(sort),
            ),
        ]),
      ),
    );
    if (picked != null && picked != filter.sort) onChanged(filter.copyWith(sort: picked));
  }

  Future<void> _pickFilters(BuildContext context) async {
    final picked = await showModalBottomSheet<ProductFilter>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => _FiltersSheet(filter: filter),
    );
    if (picked != null) onChanged(picked);
  }
}

class _FiltersSheet extends StatefulWidget {
  const _FiltersSheet({required this.filter});

  final ProductFilter filter;

  @override
  State<_FiltersSheet> createState() => _FiltersSheetState();
}

class _FiltersSheetState extends State<_FiltersSheet> {
  late final _min = TextEditingController(text: widget.filter.minPrice?.toString() ?? '');
  late final _max = TextEditingController(text: widget.filter.maxPrice?.toString() ?? '');
  late bool _inStock = widget.filter.inStockOnly;

  @override
  void dispose() {
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  int? _amount(TextEditingController c) => int.tryParse(c.text.replaceAll(RegExp(r'\D'), ''));

  void _apply() {
    var min = _amount(_min);
    var max = _amount(_max);
    if (min != null && max != null && min > max) (min, max) = (max, min); // fourchette saisie à l'envers
    Navigator.of(context).pop(widget.filter.copyWith(minPrice: () => min, maxPrice: () => max, inStockOnly: _inStock));
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).s;
    InputDecoration field(String label) => InputDecoration(labelText: label, border: const OutlineInputBorder(), isDense: true);
    return Padding(
      padding: EdgeInsets.fromLTRB(K.screen, 0, K.screen, K.screen + MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(s.t('filters'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: TextField(
                key: const Key('price_min'),
                controller: _min,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: field(s.t('price_min')),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                key: const Key('price_max'),
                controller: _max,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: field(s.t('price_max')),
              ),
            ),
          ]),
          SwitchListTile(
            key: const Key('in_stock_only'),
            contentPadding: EdgeInsets.zero,
            title: Text(s.t('in_stock_only')),
            value: _inStock,
            activeThumbColor: K.verde,
            onChanged: (v) => setState(() => _inStock = v),
          ),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: OutlinedButton(
                key: const Key('filters_clear'),
                onPressed: () => Navigator.of(context).pop(ProductFilter(sort: widget.filter.sort)),
                child: Text(s.t('filters_clear')),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: FilledButton(
                key: const Key('filters_apply'),
                onPressed: _apply,
                child: Text(s.t('filters_apply')),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}
