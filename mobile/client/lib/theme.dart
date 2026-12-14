import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Couleurs et mesures de design-tokens.json (maquettes de Sabi, v1.1).
class K {
  static const verde = Color(0xFF0F6B4F);
  static const verdeEscuro = Color(0xFF0A5039);
  static const verdeClaro = Color(0xFFE3F0EA);
  static const caju = Color(0xFFF5B700);
  static const cajuEscuro = Color(0xFFE08A00);
  static const cajuClaro = Color(0xFFFFF1C2);
  static const terra = Color(0xFFB4472A);
  static const areia = Color(0xFFFAF6EC);
  static const noite = Color(0xFF1E1E1E);
  static const cinza = Color(0xFF6B6B6B);
  static const linha = Color(0xFFE6E0D2);
  static const whatsapp = Color(0xFF128C4A);

  static const radiusCard = 12.0;
  static const radiusField = 10.0;
  static const screen = 16.0;
  static const gap = 12.0;
  static const touch = 48.0;
}

ThemeData kumpraTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: K.verde, primary: K.verde, secondary: K.caju, surface: K.areia),
    scaffoldBackgroundColor: K.areia,
  );

  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: K.noite, displayColor: K.noite),
    appBarTheme: const AppBarTheme(
      // Barre d'état transparente, icônes blanches sur le vert.
      systemOverlayStyle: SystemUiOverlayStyle(statusBarColor: Color(0x00000000), statusBarIconBrightness: Brightness.light, statusBarBrightness: Brightness.dark),
      backgroundColor: K.verde,
      foregroundColor: Colors.white,
      elevation: 0,
      titleTextStyle: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: Colors.white),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: K.verde,
        minimumSize: const Size.fromHeight(K.touch),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(K.radiusCard)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: K.verde,
        minimumSize: const Size.fromHeight(K.touch),
        side: const BorderSide(color: K.verde, width: 2),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(K.radiusCard)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(K.radiusField), borderSide: const BorderSide(color: K.linha, width: 2)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(K.radiusField), borderSide: const BorderSide(color: K.linha, width: 2)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(K.radiusField), borderSide: const BorderSide(color: K.verde, width: 2)),
      hintStyle: const TextStyle(color: Color(0xFF9A9384)),
    ),
  );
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
