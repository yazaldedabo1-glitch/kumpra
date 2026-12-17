import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Étape 2 : pièce d'identité (bilhete recto et verso, ou passeport) et selfie vidéo de 3 secondes.
/// Chaque pièce part seule dès qu'elle est prise : sur un réseau lent, rien n'est perdu.
class IdentityScreen extends StatefulWidget {
  const IdentityScreen({super.key});

  @override
  State<IdentityScreen> createState() => _IdentityScreenState();
}

class _IdentityScreenState extends State<IdentityScreen> {
  final _number = TextEditingController();
  String? _type;
  String? _sending; // pièce en cours d'envoi : front, back, selfie, number
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_type == null) {
      final identity = AppScope.of(context).shop?.identity;
      _type = identity?.documentType ?? 'national_id';
      _number.text = identity?.documentNumber ?? '';
    }
  }

  @override
  void dispose() {
    _number.dispose();
    super.dispose();
  }

  Future<void> _send(String what, Future<void> Function(AppState app) action) async {
    final app = AppScope.of(context);
    setState(() {
      _sending = what;
      _error = null;
    });
    try {
      await action(app);
    } catch (e) {
      if (mounted) setState(() => _error = app.s.error(e));
    } finally {
      if (mounted) setState(() => _sending = null);
    }
  }

  Future<void> _pick(String side, {required bool camera}) async {
    final app = AppScope.of(context);
    final file = side == 'selfie' ? await app.media.selfieVideo(camera: camera) : await app.media.photo(camera: camera);
    if (file == null || !mounted) return;
    final known = app.shop?.identity.documentType;
    await _send(
      side,
      (app) => app.sendIdentity(
        documentType: known == _type ? null : _type, // le type part avec la première pièce
        front: side == 'front' ? file : null,
        back: side == 'back' ? file : null,
        selfie: side == 'selfie' ? file : null,
      ),
    );
  }

  void _setType(String type) {
    setState(() => _type = type);
    // déjà des pièces envoyées : on enregistre le changement de type tout de suite
    final identity = AppScope.of(context).shop?.identity;
    if (identity != null && (identity.hasFront || identity.hasSelfie)) {
      _send('type', (app) => app.sendIdentity(documentType: type));
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    final shop = app.shop;
    final identity = shop?.identity ?? const Identity();
    final locked = shop != null && !shop.inReview;
    final passport = _type == 'passport';

    return Scaffold(
      backgroundColor: K.areia,
      appBar: AppBar(title: Text(s.t('id_title'))),
      body: ListView(
        padding: const EdgeInsets.all(K.screen),
        children: [
          if (locked)
            Notice(s.t('id_locked'), tone: 'green', icon: Icons.verified)
          else ...[
            Text(s.t('id_intro'), style: TextStyle(color: K.cinza)),
            const SizedBox(height: 14),
            if (identity.complete) ...[Notice(s.t('id_done'), tone: 'green', icon: Icons.check_circle), const SizedBox(height: 14)],
            Text(s.t('id_type'), style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              segments: [
                ButtonSegment(value: 'national_id', label: Text(s.t('id_national_id')), icon: const Icon(Icons.badge_outlined)),
                ButtonSegment(value: 'passport', label: Text(s.t('id_passport')), icon: const Icon(Icons.menu_book_outlined)),
              ],
              selected: {_type!},
              onSelectionChanged: _sending != null ? null : (v) => _setType(v.first),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _number,
              decoration: InputDecoration(
                labelText: s.t('id_number'),
                suffixIcon: IconButton(
                  tooltip: s.t('save_action'),
                  icon: const Icon(Icons.check),
                  onPressed: _sending != null
                      ? null
                      : () => _send('number', (app) => app.sendIdentity(documentType: _type, documentNumber: _number.text.trim())),
                ),
              ),
            ),
            const SizedBox(height: 8),
            _Slot(
              key: const Key('slot_front'),
              title: s.t(passport ? 'id_passport_page' : 'id_front'),
              tip: s.t('id_photo_tip'),
              icon: Icons.credit_card,
              done: identity.hasFront,
              busy: _sending == 'front',
              camLabel: s.t('take_photo'),
              s: s,
              onCamera: _sending != null ? null : () => _pick('front', camera: true),
              onGallery: _sending != null ? null : () => _pick('front', camera: false),
            ),
            if (!passport)
              _Slot(
                key: const Key('slot_back'),
                title: s.t('id_back'),
                tip: s.t('id_photo_tip'),
                icon: Icons.flip,
                done: identity.hasBack,
                busy: _sending == 'back',
                camLabel: s.t('take_photo'),
                s: s,
                onCamera: _sending != null ? null : () => _pick('back', camera: true),
                onGallery: _sending != null ? null : () => _pick('back', camera: false),
              ),
            _Slot(
              key: const Key('slot_selfie'),
              title: s.t('id_selfie'),
              tip: s.t('id_selfie_tip'),
              icon: Icons.videocam_outlined,
              done: identity.hasSelfie,
              busy: _sending == 'selfie',
              camLabel: s.t('record_video'),
              s: s,
              onCamera: _sending != null ? null : () => _pick('selfie', camera: true),
              onGallery: _sending != null ? null : () => _pick('selfie', camera: false),
            ),
            if (_sending == 'type' || _sending == 'number') const Padding(padding: EdgeInsets.only(top: 8), child: LinearProgressIndicator()),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Notice(_error!, tone: 'red'),
              ),
            if (identity.complete) ...[const SizedBox(height: 16), FilledButton(onPressed: () => Navigator.of(context).pop(), child: Text(s.t('continue')))],
          ],
        ],
      ),
    );
  }
}

class _Slot extends StatelessWidget {
  const _Slot({
    super.key,
    required this.title,
    required this.tip,
    required this.icon,
    required this.done,
    required this.busy,
    required this.camLabel,
    required this.s,
    this.onCamera,
    this.onGallery,
  });

  final String title, tip, camLabel;
  final IconData icon;
  final bool done, busy;
  final dynamic s;
  final VoidCallback? onCamera, onGallery;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: KCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: K.verde),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5)),
                ),
                if (busy)
                  const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                else
                  Pill(done ? '✓ ${s.t('sent')}' : s.t('step_todo'), tone: done ? 'green' : 'yellow'),
              ],
            ),
            const SizedBox(height: 4),
            Text(tip, style: TextStyle(color: K.cinza, fontSize: 13)),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onCamera,
                    icon: Icon(icon == Icons.videocam_outlined ? Icons.videocam : Icons.photo_camera),
                    label: Text(done ? s.t('redo') : camLabel),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(style: kCompact, onPressed: onGallery, icon: const Icon(Icons.photo_library_outlined), label: Text(s.t('from_gallery'))),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
