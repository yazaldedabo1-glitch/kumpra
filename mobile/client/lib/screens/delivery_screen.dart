import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'payment_screen.dart';

/// Écran 4 « Local de entrega » : point GPS + bairro + ponto de referência + téléphone.
class DeliveryScreen extends StatefulWidget {
  const DeliveryScreen({super.key});

  static const neighborhoods = ['Bandim', 'Bissau Velho', 'Cuntum', 'Pluba', 'Bairro Militar', 'Bairro de Ajuda', 'Missirá', 'Antula', 'Plack', 'Reno'];

  @override
  State<DeliveryScreen> createState() => _DeliveryScreenState();
}

class _DeliveryScreenState extends State<DeliveryScreen> {
  // Centre de Bissau ; la carte réelle (GPS) viendra avec le paquet de cartes.
  Offset _pin = const Offset(0.5, 0.5);
  String _neighborhood = 'Bandim';
  final _landmark = TextEditingController();
  final _phone = TextEditingController(text: '955 12 34 56');
  bool _whatsapp = true;
  bool _tried = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final saved = AppScope.of(context).address;
    if (saved != null && _landmark.text.isEmpty) {
      _neighborhood = saved.neighborhood;
      _landmark.text = saved.landmark;
      _phone.text = localPhone(saved.phone);
      _whatsapp = saved.hasWhatsapp;
      // Le point GPS est gardé avec le reste de l'adresse.
      _pin = Offset(((saved.longitude + 15.5977) / 0.04 + 0.5).clamp(0.05, 0.95), (0.5 - (saved.latitude - 11.8636) / 0.03).clamp(0.1, 0.95));
    }
  }

  @override
  void dispose() {
    _landmark.dispose();
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    final landmarkError = _tried && _landmark.text.trim().length < 5;
    final phoneError = _tried && normalizePhone(_phone.text) == null;

    return Scaffold(
      appBar: AppBar(title: Text(s.t('where_deliver'))),
      body: ListView(padding: const EdgeInsets.all(K.screen), children: [
        Steps(labels: [s.t('step_delivery'), s.t('step_payment'), s.t('step_confirm')], current: 0),
        const SizedBox(height: K.gap),
        ClipRRect(
          borderRadius: BorderRadius.circular(K.radiusCard),
          child: SizedBox(
            height: 170,
            child: LayoutBuilder(builder: (context, box) {
              return GestureDetector(
                onTapDown: (d) => setState(() => _pin = Offset(d.localPosition.dx / box.maxWidth, d.localPosition.dy / box.maxHeight)),
                onPanUpdate: (d) => setState(() => _pin = Offset((d.localPosition.dx / box.maxWidth).clamp(0.05, 0.95), (d.localPosition.dy / box.maxHeight).clamp(0.1, 0.95))),
                child: Stack(children: [
                  Positioned.fill(child: CustomPaint(painter: _MapPainter())),
                  Positioned(
                    left: _pin.dx * box.maxWidth - 16,
                    top: _pin.dy * box.maxHeight - 34,
                    child: const Icon(Icons.location_on, color: K.terra, size: 34),
                  ),
                  Positioned(
                    left: 8,
                    bottom: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.92), borderRadius: BorderRadius.circular(6)),
                      child: Text(s.t('move_map'), style: const TextStyle(fontSize: 11)),
                    ),
                  ),
                ]),
              );
            }),
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => setState(() => _pin = const Offset(0.5, 0.5)),
          icon: const Icon(Icons.my_location),
          label: Text(s.t('use_location')),
        ),
        const SizedBox(height: K.gap),
        _Label(s.t('neighborhood')),
        DropdownButtonFormField<String>(
          initialValue: _neighborhood,
          items: [for (final n in DeliveryScreen.neighborhoods) DropdownMenuItem(value: n, child: Text(n))],
          onChanged: (v) => setState(() => _neighborhood = v ?? _neighborhood),
        ),
        const SizedBox(height: K.gap),
        _Label(s.t('landmark')),
        TextField(
          controller: _landmark,
          maxLines: 2,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(hintText: s.t('landmark_hint'), errorText: landmarkError ? s.t('landmark_required') : null),
        ),
        const SizedBox(height: K.gap),
        _Label(s.t('phone')),
        TextField(
          controller: _phone,
          keyboardType: TextInputType.phone,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(prefixText: '+245 ', hintText: '955 00 00 00', errorText: phoneError ? s.t('invalid_phone') : null),
        ),
        CheckboxListTile(
          value: _whatsapp,
          onChanged: (v) => setState(() => _whatsapp = v ?? false),
          title: Text(s.t('has_whatsapp'), style: const TextStyle(fontSize: 13)),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
          activeColor: K.verde,
        ),
      ]),
      bottomNavigationBar: BottomBar(children: [
        FilledButton(
          onPressed: () {
            setState(() => _tried = true);
            final phone = normalizePhone(_phone.text);
            if (_landmark.text.trim().length < 5 || phone == null) return;
            app.setAddress(DeliveryAddress(
              neighborhood: _neighborhood,
              landmark: _landmark.text.trim(),
              phone: phone,
              latitude: 11.8636 + (0.5 - _pin.dy) * 0.03,
              longitude: -15.5977 + (_pin.dx - 0.5) * 0.04,
              hasWhatsapp: _whatsapp,
            ));
            Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PaymentScreen()));
          },
          child: Text(s.t('confirm_place')),
        ),
      ]),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Text(text, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
      );
}

/// Carte dessinée (les tuiles en ligne viendront avec la vraie carte).
class _MapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFE8E4D6));
    final water = Paint()..color = const Color(0xFFBFDCE6);
    canvas.drawPath(
      Path()
        ..moveTo(0, size.height * 0.78)
        ..quadraticBezierTo(size.width * 0.4, size.height * 0.7, size.width, size.height * 0.88)
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close(),
      water,
    );
    final green = Paint()..color = const Color(0xFFD3E5CF);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(size.width * 0.66, size.height * 0.1, size.width * 0.22, size.height * 0.25), const Radius.circular(8)), green);
    final road = Paint()
      ..color = Colors.white
      ..strokeWidth = 7
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(0, size.height * 0.3), Offset(size.width, size.height * 0.42), road);
    canvas.drawLine(Offset(size.width * 0.3, 0), Offset(size.width * 0.38, size.height * 0.75), road);
    canvas.drawLine(Offset(size.width * 0.75, 0), Offset(size.width * 0.6, size.height * 0.85), road..strokeWidth = 5);
    canvas.drawLine(Offset(0, size.height * 0.6), Offset(size.width * 0.7, size.height * 0.55), road..strokeWidth = 4);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
