import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Une palette de couleurs : les mêmes rôles dans chaque thème.
/// Les noms gardent ceux des maquettes de Sabi : [verde] = couleur principale, [caju] = accent,
/// [areia] = fond, [noite] = texte, [surface] = cartes et champs.
class KPalette {
  const KPalette({
    required this.id,
    required this.verde,
    required this.verdeEscuro,
    required this.verdeClaro,
    required this.caju,
    required this.cajuEscuro,
    required this.cajuClaro,
    required this.cajuInk,
    required this.terra,
    required this.terraClaro,
    required this.areia,
    required this.noite,
    required this.cinza,
    required this.linha,
    this.surface = const Color(0xFFFFFFFF),
    required this.placeholder,
    required this.placeholder2,
    required this.placeholderInk,
    required this.neutral,
    this.onAccent = const Color(0xFF1E1E1E),
    this.dark = false,
  });

  final String id;
  final Color verde, verdeEscuro, verdeClaro, caju, cajuEscuro, cajuClaro, cajuInk, terra, terraClaro;
  final Color areia, noite, cinza, linha, surface, placeholder, placeholder2, placeholderInk, neutral, onAccent;
  final bool dark;
}

/// Thèmes au choix (bouton palette en haut à droite) : la même liste que le site (web/src/lib/themes.ts).
const kThemes = <KPalette>[
  // Clássico : design-tokens.json (maquettes de Sabi, v1.1)
  KPalette(
    id: 'kumpra', verde: Color(0xFF0F6B4F), verdeEscuro: Color(0xFF0A5039), verdeClaro: Color(0xFFE3F0EA),
    caju: Color(0xFFF5B700), cajuEscuro: Color(0xFFE08A00), cajuClaro: Color(0xFFFFF1C2), cajuInk: Color(0xFF7A5200),
    terra: Color(0xFFB4472A), terraClaro: Color(0xFFF6DED7), areia: Color(0xFFFAF6EC), noite: Color(0xFF1E1E1E),
    cinza: Color(0xFF6B6B6B), linha: Color(0xFFE6E0D2), placeholder: Color(0xFFEEE8DA), placeholder2: Color(0xFFE6DFCE),
    placeholderInk: Color(0xFFB5AC97), neutral: Color(0xFFF1ECDF),
  ),
  KPalette(
    id: 'oceano', verde: Color(0xFF0B5A7A), verdeEscuro: Color(0xFF08415A), verdeClaro: Color(0xFFE0EFF5),
    caju: Color(0xFFFF8C61), cajuEscuro: Color(0xFFE5683A), cajuClaro: Color(0xFFFFE4D8), cajuInk: Color(0xFF8A3412),
    terra: Color(0xFFC2412D), terraClaro: Color(0xFFF8DFD9), areia: Color(0xFFF3F7F9), noite: Color(0xFF15232B),
    cinza: Color(0xFF5E6E76), linha: Color(0xFFD8E3E8), placeholder: Color(0xFFE1EAEE), placeholder2: Color(0xFFD5E1E6),
    placeholderInk: Color(0xFF9DB0B9), neutral: Color(0xFFE7EEF1), onAccent: Color(0xFF15232B),
  ),
  KPalette(
    id: 'por-do-sol', verde: Color(0xFFA63D1F), verdeEscuro: Color(0xFF7A2B14), verdeClaro: Color(0xFFF8E4DA),
    caju: Color(0xFFF4A93B), cajuEscuro: Color(0xFFD9861C), cajuClaro: Color(0xFFFDEBCC), cajuInk: Color(0xFF7A4A06),
    terra: Color(0xFFB3261E), terraClaro: Color(0xFFF7DCD9), areia: Color(0xFFFCF6F0), noite: Color(0xFF2A1A14),
    cinza: Color(0xFF75625A), linha: Color(0xFFEBDCCF), placeholder: Color(0xFFF0E3D7), placeholder2: Color(0xFFE8D7C8),
    placeholderInk: Color(0xFFBFA593), neutral: Color(0xFFF3E8DE), onAccent: Color(0xFF2A1A14),
  ),
  KPalette(
    id: 'hibisco', verde: Color(0xFFB0175B), verdeEscuro: Color(0xFF860F44), verdeClaro: Color(0xFFFBE4EE),
    caju: Color(0xFFFFB627), cajuEscuro: Color(0xFFE89400), cajuClaro: Color(0xFFFFF0CC), cajuInk: Color(0xFF7A4D00),
    terra: Color(0xFFC0392B), terraClaro: Color(0xFFF8DEDB), areia: Color(0xFFFFF8FA), noite: Color(0xFF2A1520),
    cinza: Color(0xFF76606A), linha: Color(0xFFF0DDE5), placeholder: Color(0xFFF3E2EA), placeholder2: Color(0xFFEBD5DF),
    placeholderInk: Color(0xFFC3A2B1), neutral: Color(0xFFF6E9EF), onAccent: Color(0xFF2A1520),
  ),
  KPalette(
    id: 'violeta', verde: Color(0xFF5A2E8A), verdeEscuro: Color(0xFF3F1F63), verdeClaro: Color(0xFFEEE6F8),
    caju: Color(0xFFF2B33D), cajuEscuro: Color(0xFFD99211), cajuClaro: Color(0xFFFCEFD0), cajuInk: Color(0xFF6E4A00),
    terra: Color(0xFFB83A4B), terraClaro: Color(0xFFF6DDE1), areia: Color(0xFFFAF8FD), noite: Color(0xFF1F1730),
    cinza: Color(0xFF6A6277), linha: Color(0xFFE4DCEE), placeholder: Color(0xFFE9E2F2), placeholder2: Color(0xFFDFD6EC),
    placeholderInk: Color(0xFFADA0C2), neutral: Color(0xFFEFEAF5), onAccent: Color(0xFF1F1730),
  ),
  // Noite : thème sombre, moins d'éblouissement le soir et moins de batterie sur les écrans OLED
  KPalette(
    id: 'noite', verde: Color(0xFF23926B), verdeEscuro: Color(0xFF14503D), verdeClaro: Color(0xFF1A3A30),
    caju: Color(0xFFF5B700), cajuEscuro: Color(0xFFF0B429), cajuClaro: Color(0xFF3A3016), cajuInk: Color(0xFFF5CF5C),
    terra: Color(0xFFEE8467), terraClaro: Color(0xFF3D1F18), areia: Color(0xFF101614), noite: Color(0xFFE7EDEA),
    cinza: Color(0xFF9AA8A2), linha: Color(0xFF2A3531), surface: Color(0xFF18201D), placeholder: Color(0xFF222C28),
    placeholder2: Color(0xFF1C2522), placeholderInk: Color(0xFF4A5853), neutral: Color(0xFF222C28),
    onAccent: Color(0xFF1A1A1A), dark: true,
  ),
];

KPalette paletteById(String? id) => kThemes.firstWhere((p) => p.id == id, orElse: () => kThemes.first);

/// Couleurs du thème choisi et mesures de design-tokens.json.
/// Les couleurs suivent [K.use] : l'app se reconstruit entièrement quand le thème change.
class K {
  static KPalette palette = kThemes.first;
  static void use(String? id) => palette = paletteById(id);

  static Color get verde => palette.verde;
  static Color get verdeEscuro => palette.verdeEscuro;
  static Color get verdeClaro => palette.verdeClaro;
  static Color get caju => palette.caju;
  static Color get cajuEscuro => palette.cajuEscuro;
  static Color get cajuClaro => palette.cajuClaro;
  /// Texte posé sur [cajuClaro] (« Pague na entrega », « Por avaliar »).
  static Color get cajuInk => palette.cajuInk;
  static Color get terra => palette.terra;
  static Color get terraClaro => palette.terraClaro;
  static Color get areia => palette.areia;
  static Color get noite => palette.noite;
  static Color get cinza => palette.cinza;
  static Color get linha => palette.linha;
  /// Cartes, champs, barres : blanc, ou gris foncé dans le thème sombre.
  static Color get surface => palette.surface;
  static Color get placeholder => palette.placeholder;
  static Color get placeholder2 => palette.placeholder2;
  static Color get placeholderInk => palette.placeholderInk;
  /// Fond neutre (statut « annulé », tuiles grises).
  static Color get neutral => palette.neutral;
  /// Texte posé sur [caju].
  static Color get onAccent => palette.onAccent;
  static const whatsapp = Color(0xFF128C4A);

  static const radiusCard = 12.0;
  static const radiusField = 10.0;
  static const screen = 16.0;
  static const gap = 12.0;
  static const touch = 48.0;
}

ThemeData kumpraTheme() {
  final p = K.palette;
  final brightness = p.dark ? Brightness.dark : Brightness.light;
  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: ColorScheme.fromSeed(
      seedColor: p.verde,
      brightness: brightness,
      primary: p.verde,
      onPrimary: Colors.white,
      secondary: p.caju,
      onSecondary: p.onAccent,
      surface: p.areia,
      onSurface: p.noite,
      error: p.terra,
    ),
    scaffoldBackgroundColor: p.areia,
    dividerColor: p.linha,
  );

  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: p.noite, displayColor: p.noite),
    appBarTheme: AppBarTheme(
      // Barre d'état transparente, icônes blanches sur la couleur principale.
      systemOverlayStyle: const SystemUiOverlayStyle(statusBarColor: Color(0x00000000), statusBarIconBrightness: Brightness.light, statusBarBrightness: Brightness.dark),
      backgroundColor: p.dark ? p.verdeEscuro : p.verde,
      foregroundColor: Colors.white,
      elevation: 0,
      titleTextStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: Colors.white),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: p.verde,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(K.touch),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(K.radiusCard)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: p.verde,
        minimumSize: const Size.fromHeight(K.touch),
        side: BorderSide(color: p.verde, width: 2),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(K.radiusCard)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(K.radiusField), borderSide: BorderSide(color: p.linha, width: 2)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(K.radiusField), borderSide: BorderSide(color: p.linha, width: 2)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(K.radiusField), borderSide: BorderSide(color: p.verde, width: 2)),
      hintStyle: TextStyle(color: p.cinza),
    ),
    cardTheme: CardThemeData(color: p.surface),
    dialogTheme: DialogThemeData(backgroundColor: p.surface),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: p.surface),
    navigationBarTheme: NavigationBarThemeData(backgroundColor: p.surface, indicatorColor: p.verdeClaro),
    chipTheme: ChipThemeData(backgroundColor: p.surface, side: BorderSide(color: p.linha)),
    listTileTheme: ListTileThemeData(iconColor: p.cinza, textColor: p.noite),
  );
}

/// Reconstruit tout l'arbre, widgets `const` compris : leurs couleurs viennent de [K], pas du contexte.
void rebuildAll(BuildContext context) {
  void visit(Element e) {
    e.markNeedsBuild();
    e.visitChildren(visit);
  }

  (context as Element).visitChildren(visit);
}

/// 95000 → « 95 000 FCFA ».
String fcfa(int amount) {
  final s = amount.toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write(' ');
    buf.write(s[i]);
  }
  return '$buf FCFA';
}

/// Délai lisible : (10, 35) → « 10–35 min », (60, 120) → « 1–2 h », (45, 120) → « 45 min – 2 h », (90, 180) → « 1 h 30 – 3 h ».
String durationRange(int min, int max) {
  String one(int m) => m < 60 ? '$m min' : (m % 60 == 0 ? '${m ~/ 60} h' : '${m ~/ 60} h ${m % 60}');
  if (min >= 60 && max >= 60 && min % 60 == 0 && max % 60 == 0) return min == max ? '${min ~/ 60} h' : '${min ~/ 60}–${max ~/ 60} h';
  if (max < 60) return min == max ? '$min min' : '$min–$max min';
  return min == max ? one(min) : '${one(min)} – ${one(max)}';
}

/// Heure locale « 14:05 ».
String hhmm(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
