import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n.dart';
import '../models.dart';
import '../theme.dart';

class KumpraLogo extends StatelessWidget {
  const KumpraLogo({super.key, this.height = 28, this.white = true});

  final double height;
  final bool white;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(white ? 'assets/logo-blanc.svg' : 'assets/logo.svg', height: height, semanticsLabel: 'Kumpra');
}

/// Carte blanche à bord fin, comme dans l'app client.
class KCard extends StatelessWidget {
  const KCard({super.key, required this.child, this.padding = const EdgeInsets.all(14), this.onTap});

  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(K.radiusCard), side: const BorderSide(color: K.linha)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
    );
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status, required this.s});

  final DeliveryStatus status;
  final S s;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, key) = switch (status) {
      DeliveryStatus.assigned => (K.cajuClaro, const Color(0xFF7A5200), 'assigned'),
      DeliveryStatus.pickedUp => (K.verdeClaro, K.verdeEscuro, 'picked_up'),
      DeliveryStatus.delivered => (K.verde, Colors.white, 'delivered'),
      DeliveryStatus.failed => (const Color(0xFFF6DED7), K.terra, 'failed'),
      DeliveryStatus.pending => (K.linha, K.cinza, 'pending'),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(s.status(key), style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w700)),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 18, 2, 8),
        child: Text(text.toUpperCase(), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: K.cinza, letterSpacing: .6)),
      );
}

/// « +245955123456 » → « 955 12 34 56 » (espaces insécables : le numéro reste sur une ligne).
String displayPhone(String phone) {
  final digits = phone.replaceAll(RegExp(r'\D'), '');
  final local = digits.startsWith('245') && digits.length == 12 ? digits.substring(3) : digits;
  if (local.length != 9) return phone;
  return [local.substring(0, 3), local.substring(3, 5), local.substring(5, 7), local.substring(7)].join('\u00A0');
}

Future<void> _open(BuildContext context, Uri uri) async {
  final ok = await launchUrl(uri, mode: LaunchMode.externalApplication).catchError((_) => false);
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(uri.toString())));
  }
}

Future<void> callPhone(BuildContext context, String phone) => _open(context, Uri(scheme: 'tel', path: phone));

Future<void> openWhatsapp(BuildContext context, String phone) => _open(context, Uri.parse('https://wa.me/${phone.replaceAll(RegExp(r'\D'), '')}'));

Future<void> openMaps(BuildContext context, String url) => _open(context, Uri.parse(url));
