import 'package:flutter/material.dart';

/// Tokens de cor da spec (3 temas).
class AppCores {
  final Color fundo;
  final Color superficie;
  final Color texto;
  final Color textoSecundario;
  final Color primaria;
  final Color dourado;
  final Color douradoTextoPequeno;
  final Color borda;
  const AppCores({
    required this.fundo,
    required this.superficie,
    required this.texto,
    required this.textoSecundario,
    required this.primaria,
    required this.dourado,
    required this.douradoTextoPequeno,
    required this.borda,
  });
}

const pergaminho = AppCores(
  fundo: Color(0xFFF9F5EB),
  superficie: Color(0xFFFFFDF7),
  texto: Color(0xFF2C221E),
  textoSecundario: Color(0xFF5C4D44),
  primaria: Color(0xFF6B1D2F),
  dourado: Color(0xFFB8860B),
  douradoTextoPequeno: Color(0xFF7A5A06),
  borda: Color(0xFFE4D7B8),
);

const azulMariano = AppCores(
  fundo: Color(0xFF0F2340),
  superficie: Color(0xFF16305A),
  texto: Color(0xFFEAF0F8),
  textoSecundario: Color(0xFFA9BDD6),
  primaria: Color(0xFFD4AF37),
  dourado: Color(0xFFD4AF37),
  douradoTextoPequeno: Color(0xFF8FB8E0),
  borda: Color(0xFF2F5282),
);

const noite = AppCores(
  fundo: Color(0xFF000000),
  superficie: Color(0xFF0D0D0D),
  texto: Color(0xFFD4AF37),
  textoSecundario: Color(0xFFA89150),
  primaria: Color(0xFFD4AF37),
  dourado: Color(0xFFD4AF37),
  douradoTextoPequeno: Color(0xFF9C8436),
  borda: Color(0xFF5A4B1F),
);

const List<AppCores> temas = [pergaminho, azulMariano, noite];

/// Cor de texto/ícone sobre a cor primária, pelo contraste dela
/// (bordô pede texto claro; dourado dos temas escuros pede texto escuro).
Color corSobrePrimaria(AppCores c) => c.primaria.computeLuminance() > 0.35
    ? const Color(0xFF0F2340)
    : const Color(0xFFF9F5EB);
const List<String> nomesTemas = ['Pergaminho', 'Azul Mariano', 'Noite'];

ThemeData temaApp(int indiceTema, int tamanhoTexto) {
  final c = temas[indiceTema.clamp(0, 2)];
  final fator = [0.9, 1.0, 1.12][tamanhoTexto.clamp(0, 2)];
  final escuro = indiceTema != 0;
  return ThemeData(
    useMaterial3: true,
    brightness: escuro ? Brightness.dark : Brightness.light,
    scaffoldBackgroundColor: c.fundo,
    colorScheme: ColorScheme(
      brightness: escuro ? Brightness.dark : Brightness.light,
      primary: c.primaria,
      onPrimary: indiceTema == 0
          ? const Color(0xFFF9F5EB)
          : const Color(0xFF0F2340),
      secondary: c.dourado,
      onSecondary: c.fundo,
      error: const Color(0xFFB3261E),
      onError: Colors.white,
      surface: c.superficie,
      onSurface: c.texto,
    ),
    fontFamily: 'Inter',
    textTheme: TextTheme(
      displayLarge: TextStyle(
        fontFamily: 'Cormorant Garamond',
        fontSize: 96 * fator,
        fontWeight: FontWeight.w600,
        color: c.texto,
      ),
      headlineLarge: TextStyle(
        fontFamily: 'Cormorant Garamond',
        fontSize: 36 * fator,
        fontWeight: FontWeight.w600,
        color: c.texto,
      ),
      headlineMedium: TextStyle(
        fontFamily: 'Cormorant Garamond',
        fontSize: 26 * fator,
        fontWeight: FontWeight.w600,
        color: c.texto,
      ),
      titleLarge: TextStyle(
        fontFamily: 'Cormorant Garamond',
        fontSize: 21 * fator,
        fontWeight: FontWeight.w600,
        color: c.texto,
      ),
      titleMedium: TextStyle(
        fontSize: 17 * fator,
        fontWeight: FontWeight.w600,
        color: c.texto,
        height: 1.25,
      ),
      titleSmall: TextStyle(
        fontSize: 15 * fator,
        fontWeight: FontWeight.w600,
        color: c.texto,
        height: 1.25,
      ),
      bodyLarge: TextStyle(
        fontFamily: 'Cormorant Garamond',
        fontSize: 20 * fator,
        color: c.texto,
        height: 1.45,
      ),
      bodyMedium: TextStyle(fontSize: 16 * fator, color: c.texto),
      bodySmall: TextStyle(fontSize: 14 * fator, color: c.textoSecundario),
      labelLarge: TextStyle(
        fontFamily: 'Cinzel',
        fontSize: 13 * fator,
        fontWeight: FontWeight.w600,
        letterSpacing: 1.6,
        color: c.douradoTextoPequeno,
      ),
      labelMedium: TextStyle(
        fontFamily: 'Cinzel',
        fontSize: 11.5 * fator,
        fontWeight: FontWeight.w500,
        letterSpacing: 1.4,
        color: c.douradoTextoPequeno,
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: c.fundo,
      foregroundColor: c.texto,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        fontFamily: 'Cinzel',
        fontSize: 14 * fator,
        fontWeight: FontWeight.w600,
        letterSpacing: 1.6,
        color: c.texto,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: c.primaria,
        foregroundColor: indiceTema == 0
            ? const Color(0xFFF9F5EB)
            : const Color(0xFF0F2340),
        minimumSize: const Size.fromHeight(56),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: c.primaria,
        side: BorderSide(color: c.primaria),
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: c.primaria,
        minimumSize: const Size(48, 48),
        textStyle: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    listTileTheme: ListTileThemeData(
      minTileHeight: 56,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      titleTextStyle: TextStyle(
        fontFamily: 'Inter',
        fontSize: 16 * fator,
        color: c.texto,
      ),
      subtitleTextStyle: TextStyle(
        fontFamily: 'Inter',
        fontSize: 14 * fator,
        color: c.textoSecundario,
        height: 1.35,
      ),
    ),
    cardTheme: CardThemeData(
      margin: EdgeInsets.zero,
      color: c.superficie,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: c.borda),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? c.primaria : null,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? c.primaria.withValues(alpha: 0.4)
            : null,
      ),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: c.dourado,
      inactiveTrackColor: c.borda,
      thumbColor: c.dourado,
    ),
  );
}
