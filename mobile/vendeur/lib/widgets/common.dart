import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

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
      color: K.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(K.radiusCard),
        side: BorderSide(color: K.linha),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Pastille de statut colorée.
class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.tone = 'grey'});

  final String text;
  final String tone; // green, yellow, red, grey, solid

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (tone) {
      'green' => (K.verdeClaro, K.verdeEscuro),
      'yellow' => (K.cajuClaro, K.cajuInk),
      'red' => (K.terraClaro, K.terra),
      'solid' => (K.verde, Colors.white),
      _ => (K.linha, K.cinza),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(
        text,
        style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// Bandeau d'information (vert), d'attention (jaune) ou d'erreur (rouge).
class Notice extends StatelessWidget {
  const Notice(this.text, {super.key, this.tone = 'yellow', this.icon});

  final String text;
  final String tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (tone) {
      'green' => (K.verdeClaro, K.verdeEscuro),
      'red' => (K.terraClaro, K.terra),
      _ => (K.cajuClaro, K.cajuInk),
    };
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(K.radiusField)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[Icon(icon, color: fg, size: 20), const SizedBox(width: 8)],
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: fg, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

void toast(BuildContext context, String text) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(text)));

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(2, 18, 2, 8),
    child: Text(
      text.toUpperCase(),
      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: K.cinza, letterSpacing: .6),
    ),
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

Future<void> openLink(BuildContext context, String url) => _open(context, Uri.parse(url));

/// Bouton à sa taille naturelle (le thème étire les boutons sur toute la largeur) : à utiliser dans une Row.
const kCompact = ButtonStyle(minimumSize: WidgetStatePropertyAll(Size(0, 44)));
