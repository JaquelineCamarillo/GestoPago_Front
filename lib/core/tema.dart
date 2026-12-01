import 'package:flutter/material.dart';

import '../data/modelos.dart';

// Paleta de colores Fintech: Negro Obsidiana, Azul Eléctrico y Acentos Neón
const Color colorFondoOscuro = Color(0xFF070A12);
const Color colorSuperficieOscura = Color(0xFF0D1424);
const Color colorSuperficieElevada = Color(0xFF131D33);
const Color colorBordeOscuro = Color(0xFF1E2D4A);
const Color colorAzulElectrico = Color(0xFF0066FF);
const Color colorCianNeon = Color(0xFF00D2FF);

ThemeData construirTema(Brightness brillo) {
  final esOscuro = brillo == Brightness.dark;

  final esquema = ColorScheme.fromSeed(
    seedColor: colorAzulElectrico,
    brightness: brillo,
    primary: colorAzulElectrico,
    onPrimary: Colors.white,
    primaryContainer: const Color(0xFF0F3270),
    onPrimaryContainer: const Color(0xFFD6E4FF),
    secondary: colorCianNeon,
    onSecondary: const Color(0xFF002038),
    secondaryContainer: const Color(0xFF003859),
    onSecondaryContainer: const Color(0xFFBCE9FF),
    surface: esOscuro ? colorFondoOscuro : const Color(0xFFF8FAFC),
    onSurface: esOscuro ? const Color(0xFFF1F5F9) : const Color(0xFF0F172A),
    surfaceContainerLowest: esOscuro ? const Color(0xFF05080E) : Colors.white,
    surfaceContainerLow: esOscuro ? colorSuperficieOscura : const Color(0xFFF1F5F9),
    surfaceContainer: esOscuro ? colorSuperficieElevada : const Color(0xFFE2E8F0),
    outline: esOscuro ? colorBordeOscuro : const Color(0xFFCBD5E1),
    outlineVariant: esOscuro ? const Color(0xFF172338) : const Color(0xFFE2E8F0),
  );

  final borde = OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(color: esquema.outlineVariant, width: 1.2),
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: esquema,
    scaffoldBackgroundColor: esquema.surface,
    appBarTheme: AppBarTheme(
      backgroundColor: esquema.surface,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      centerTitle: false,
      elevation: 0,
      titleTextStyle: TextStyle(
        color: esquema.onSurface,
        fontSize: 20,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: esquema.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: esquema.outlineVariant, width: 1.2),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: esOscuro ? const Color(0xFF0B111E) : Colors.white,
      errorMaxLines: 4,
      helperMaxLines: 3,
      border: borde,
      enabledBorder: borde,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: colorCianNeon, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      hintStyle: TextStyle(
        color: esOscuro ? const Color(0xFF64748B) : const Color(0xFF94A3B8),
        fontSize: 14,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 52),
        backgroundColor: colorAzulElectrico,
        foregroundColor: Colors.white,
        elevation: 2,
        shadowColor: colorAzulElectrico.withValues(alpha: 0.4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 52),
        foregroundColor: esOscuro ? colorCianNeon : colorAzulElectrico,
        side: BorderSide(color: esOscuro ? const Color(0xFF1E3A6E) : colorAzulElectrico, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      side: BorderSide(color: esquema.outlineVariant),
      backgroundColor: esquema.surfaceContainerLow,
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: esOscuro ? colorFondoOscuro : Colors.white,
      indicatorColor: colorAzulElectrico.withValues(alpha: 0.2),
      selectedIconTheme: const IconThemeData(color: colorCianNeon),
      unselectedIconTheme: IconThemeData(color: esquema.onSurfaceVariant),
      selectedLabelTextStyle: const TextStyle(
        color: colorCianNeon,
        fontWeight: FontWeight.w700,
        fontSize: 13,
      ),
      unselectedLabelTextStyle: TextStyle(
        color: esquema.onSurfaceVariant,
        fontWeight: FontWeight.w500,
        fontSize: 13,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: esOscuro ? colorSuperficieOscura : Colors.white,
      indicatorColor: colorAzulElectrico.withValues(alpha: 0.25),
      elevation: 0,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return const TextStyle(color: colorCianNeon, fontWeight: FontWeight.w700, fontSize: 12);
        }
        return TextStyle(color: esquema.onSurfaceVariant, fontSize: 12);
      }),
    ),
  );
}

/// Color de cada resultado de pago (verde exitoso, rojo rechazado, ámbar pendiente, gris expirado).
Color colorResultado(ResultadoVisual resultado, ColorScheme esquema) =>
    switch (resultado) {
      ResultadoVisual.exitoso => const Color(0xFF00E676),
      ResultadoVisual.rechazado => const Color(0xFFFF5252),
      ResultadoVisual.pendiente => const Color(0xFFFFB300),
      ResultadoVisual.expirado => esquema.outline,
    };

IconData iconoResultado(ResultadoVisual resultado) => switch (resultado) {
      ResultadoVisual.exitoso => Icons.check_circle_rounded,
      ResultadoVisual.rechazado => Icons.cancel_rounded,
      ResultadoVisual.pendiente => Icons.schedule_rounded,
      ResultadoVisual.expirado => Icons.timer_off_rounded,
    };
