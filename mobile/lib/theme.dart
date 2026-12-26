import "package:flutter/material.dart";
import "package:google_fonts/google_fonts.dart";

/// BookVault palette from design.md (warm paper library).
abstract final class BookVaultColors {
  static const paper = Color(0xFFFAF6EF);
  static const surface = Color(0xFFFFFDF8);
  static const border = Color(0xFFE7DFD3);
  static const ink = Color(0xFF1C1917);
  static const muted = Color(0xFF6E675D);
  static const primary = Color(0xFF0F766E);
  static const onPrimary = Color(0xFFFFFFFF);
  static const accentSoft = Color(0xFFE9EFEA);
  static const success = Color(0xFF15803D);
  static const warning = Color(0xFFB45309);
  static const danger = Color(0xFFB3261E);

  static const spineNovel = Color(0xFF8A5A33);
  static const spineHistory = Color(0xFF5B6B4C);
  static const spineSelf = Color(0xFF0F766E);
  static const spineFantasy = Color(0xFF5B4B8A);
  static const spineMystery = Color(0xFF374151);
  static const spineGold = Color(0xFFB45309);
}

ThemeData buildBookVaultTheme() {
  final scheme = ColorScheme.light(
    primary: BookVaultColors.primary,
    onPrimary: BookVaultColors.onPrimary,
    surface: BookVaultColors.surface,
    onSurface: BookVaultColors.ink,
    surfaceContainerLowest: BookVaultColors.surface,
    error: BookVaultColors.danger,
  );

  final textTheme = GoogleFonts.interTextTheme().apply(
    bodyColor: BookVaultColors.ink,
    displayColor: BookVaultColors.ink,
  );
  final buttonTextStyle = GoogleFonts.inter(
    fontSize: 14,
    fontWeight: FontWeight.w600,
  );
  const buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(8)),
  );
  final inputBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: const BorderSide(color: BookVaultColors.border),
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: BookVaultColors.paper,
    fontFamily: GoogleFonts.inter().fontFamily,
    textTheme: textTheme.copyWith(
      displayLarge: GoogleFonts.fraunces(
        fontSize: 40,
        fontWeight: FontWeight.w600,
        color: BookVaultColors.ink,
      ),
      headlineMedium: GoogleFonts.fraunces(
        fontSize: 28,
        fontWeight: FontWeight.w600,
        color: BookVaultColors.ink,
      ),
      titleLarge: GoogleFonts.fraunces(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: BookVaultColors.ink,
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: BookVaultColors.surface,
      foregroundColor: BookVaultColors.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: BookVaultColors.primary,
        foregroundColor: BookVaultColors.onPrimary,
        disabledBackgroundColor: BookVaultColors.border,
        disabledForegroundColor: BookVaultColors.muted,
        minimumSize: const Size(64, 44),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: buttonShape,
        textStyle: buttonTextStyle,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: BookVaultColors.primary,
        minimumSize: const Size(64, 44),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        side: const BorderSide(color: BookVaultColors.border),
        shape: buttonShape,
        textStyle: buttonTextStyle,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: BookVaultColors.primary,
        minimumSize: const Size(64, 44),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: buttonShape,
        textStyle: buttonTextStyle,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: BookVaultColors.surface,
      labelStyle: const TextStyle(color: BookVaultColors.muted),
      hintStyle: const TextStyle(color: BookVaultColors.muted),
      prefixIconColor: BookVaultColors.muted,
      suffixIconColor: BookVaultColors.muted,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: inputBorder,
      enabledBorder: inputBorder,
      focusedBorder: inputBorder.copyWith(
        borderSide: const BorderSide(color: BookVaultColors.primary, width: 2),
      ),
      errorBorder: inputBorder.copyWith(
        borderSide: const BorderSide(color: BookVaultColors.danger),
      ),
      focusedErrorBorder: inputBorder.copyWith(
        borderSide: const BorderSide(color: BookVaultColors.danger, width: 2),
      ),
    ),
  );
}
