import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Produits de la boutique : stock, statut, et bouton « Novo produto ».
class ProductsScreen extends StatelessWidget {
  const ProductsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    final products = app.products.where((p) => p.status != 'archived').toList();
    void open([Product? p]) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ProductFormScreen(product: p)));

    return Scaffold(
      backgroundColor: K.areia,
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('new_product'),
        onPressed: () => open(),
        icon: const Icon(Icons.add_a_photo_outlined),
        label: Text(s.t('new_product')),
      ),
      body: RefreshIndicator(
        onRefresh: app.refresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(K.screen, K.screen, K.screen, 96),
          children: [
            if (products.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Center(
                  child: Text(s.t('no_products'), style: TextStyle(color: K.cinza)),
                ),
              )
            else
              for (final p in products)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: KCard(
                    onTap: () => open(p),
                    padding: const EdgeInsets.all(10),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: SizedBox(
                            width: 56,
                            height: 56,
                            child: p.images.isEmpty
                                ? ColoredBox(
                                    color: K.placeholder,
                                    child: Icon(Icons.photo_camera_outlined, color: K.placeholderInk),
                                  )
                                : Image.network(
                                    p.images.first.thumbUrl,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => ColoredBox(color: K.placeholder),
                                  ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                              Text(
                                '${fcfa(p.priceFrom)} · ${s.t('stock')} ${p.stock}${p.favorites > 0 ? ' · ♥ ${p.favorites}' : ''}',
                                style: TextStyle(color: K.cinza, fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                        Pill(
                          p.stock <= 0 && p.status == 'active' ? s.t('out_of_stock') : s.status(p.status),
                          tone: switch (p.status) {
                            'active' => p.stock <= 0 ? 'red' : 'green',
                            'rejected' => 'red',
                            'pending_review' => 'yellow',
                            _ => 'grey',
                          },
                        ),
                      ],
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

/// Création et modification d'un produit (une variante : prix et stock), puis ses photos.
class ProductFormScreen extends StatefulWidget {
  const ProductFormScreen({super.key, this.product});

  final Product? product;

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.product?.name ?? '');
  late final _description = TextEditingController(text: widget.product?.description ?? '');
  late final _price = TextEditingController(text: widget.product == null ? '' : '${widget.product!.variants.firstOrNull?.price ?? ''}');
  late final _stock = TextEditingController(text: widget.product == null ? '1' : '${widget.product!.variants.firstOrNull?.stock ?? 0}');
  late int? _category = widget.product?.categoryId;
  Product? _product;
  List<(int, String)> _categories = [];
  bool _busy = false;
  bool _uploading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _product = widget.product;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_categories.isEmpty) {
      AppScope.of(context)
          .loadCategories()
          .then((c) {
            if (mounted) setState(() => _categories = Category.flatten(c));
          })
          .catchError((_) {});
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _description, _price, _stock]) {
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
      final old = _product?.variants.firstOrNull;
      // les autres variantes (tailles, couleurs créées sur le site) sont gardées telles quelles
      final variants = [
        Variant(
          id: old?.id,
          price: int.parse(_price.text),
          stock: int.parse(_stock.text),
          comparePrice: old?.comparePrice,
          attributes: old?.attributes ?? const {},
        ),
        ...?_product?.variants.skip(1),
      ];
      final saved = await app.saveProduct(id: _product?.id, name: _name.text, categoryId: _category!, description: _description.text, variants: variants);
      if (!mounted) return;
      setState(() => _product = saved);
      toast(context, app.s.t('saved'));
    } catch (e) {
      if (mounted) setState(() => _error = app.s.error(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _addPhoto({required bool camera}) async {
    final app = AppScope.of(context);
    final file = await app.media.photo(camera: camera);
    if (file == null || !mounted) return;
    setState(() => _uploading = true);
    try {
      final p = await app.addImage(_product!.id, file);
      if (mounted) setState(() => _product = p);
    } catch (e) {
      if (mounted) toast(context, app.s.error(e));
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _deletePhoto(ProductImage image) async {
    final app = AppScope.of(context);
    setState(() => _uploading = true);
    try {
      final p = await app.deleteImage(_product!.id, image.id);
      if (mounted) setState(() => _product = p);
    } catch (e) {
      if (mounted) toast(context, app.s.error(e));
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).s;
    final p = _product;
    String? required(String? v) => (v ?? '').trim().isEmpty ? s.t('required') : null;
    final digits = [FilteringTextInputFormatter.digitsOnly];

    return Scaffold(
      backgroundColor: K.areia,
      appBar: AppBar(title: Text(s.t(p == null ? 'new_product' : 'edit_product'))),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(K.screen),
          children: [
            if (p?.statusReason != null) ...[Notice('${s.t('reason')} ${p!.statusReason}', tone: 'red'), const SizedBox(height: 12)],
            TextFormField(
              key: const Key('product_name'),
              controller: _name,
              maxLength: 150,
              decoration: InputDecoration(labelText: s.t('product_name')),
              validator: required,
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<int>(
              key: const Key('product_category'),
              initialValue: _categories.any((c) => c.$1 == _category) ? _category : null,
              isExpanded: true,
              decoration: InputDecoration(labelText: s.t('category')),
              items: [
                for (final c in _categories)
                  DropdownMenuItem(
                    value: c.$1,
                    child: Text(c.$2, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (v) => setState(() => _category = v),
              validator: (v) => v == null ? s.t('required') : null,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    key: const Key('product_price'),
                    controller: _price,
                    keyboardType: TextInputType.number,
                    inputFormatters: digits,
                    decoration: InputDecoration(labelText: s.t('price')),
                    validator: required,
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 110,
                  child: TextFormField(
                    key: const Key('product_stock'),
                    controller: _stock,
                    keyboardType: TextInputType.number,
                    inputFormatters: digits,
                    decoration: InputDecoration(labelText: s.t('stock')),
                    validator: required,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _description,
              maxLines: 4,
              maxLength: 5000,
              decoration: InputDecoration(labelText: s.t('description')),
            ),
            FilledButton(key: const Key('product_save'), onPressed: _busy ? null : _save, child: Text(s.t('save_action'))),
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
            if (p == null) ...[const SizedBox(height: 8), Text(s.t('product_review_note'), style: TextStyle(color: K.cinza, fontSize: 13))],
            SectionTitle(s.t('photos')),
            if (p == null)
              Text(s.t('photos_after_save'), style: TextStyle(color: K.cinza))
            else ...[
              Text(s.t('photos_tip'), style: TextStyle(color: K.cinza, fontSize: 13)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final img in p.images)
                    Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            img.thumbUrl,
                            width: 92,
                            height: 92,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Container(width: 92, height: 92, color: K.placeholder),
                          ),
                        ),
                        Positioned(
                          right: 0,
                          top: 0,
                          child: IconButton.filledTonal(
                            iconSize: 16,
                            visualDensity: VisualDensity.compact,
                            onPressed: _uploading ? null : () => _deletePhoto(img),
                            icon: const Icon(Icons.close),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 10),
              if (_uploading) const LinearProgressIndicator(),
              if (p.images.length < 8)
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        key: const Key('add_photo'),
                        onPressed: _uploading ? null : () => _addPhoto(camera: true),
                        icon: const Icon(Icons.photo_camera),
                        label: Text(s.t('take_photo')),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      style: kCompact,
                      onPressed: _uploading ? null : () => _addPhoto(camera: false),
                      icon: const Icon(Icons.photo_library_outlined),
                      label: Text(s.t('from_gallery')),
                    ),
                  ],
                ),
            ],
          ],
        ),
      ),
    );
  }
}
