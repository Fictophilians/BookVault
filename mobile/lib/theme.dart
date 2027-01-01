import "package:flutter/material.dart";
import "package:google_fonts/google_fonts.dart";

/// BookVault palette from design.md (warm paper library + editorial ink heroes).
abstract final class BookVaultColors {
  static const paper = Color(0xFFFAF6EF);
  static const surface = Color(0xFFFFFDF8);
  static const border = Color(0xFFE7DFD3);
  static const ink = Color(0xFF1C1917);
  static const onInk = Color(0xFFFAF6EF);
  static const onInkMuted = Color(0xFFC7BCAC);
  static const muted = Color(0xFF6E675D);
  static const primary = Color(0xFF0F766E);
  static const primaryBright = Color(0xFF2DD4BF);
  static const onPrimary = Color(0xFFFFFFFF);
  static const accentSoft = Color(0xFFE9EFEA);
  static const success = Color(0xFF15803D);
  static const warning = Color(0xFFB45309);
  static const brassBright = Color(0xFFF0B45A);
  static const danger = Color(0xFFB3261E);

  static const spineNovel = Color(0xFF8A5A33);
  static const spineHistory = Color(0xFF5B6B4C);
  static const spineSelf = Color(0xFF0F766E);
  static const spineFantasy = Color(0xFF5B4B8A);
  static const spineMystery = Color(0xFF374151);
  static const spineGold = Color(0xFFB45309);
}

/// Shape tokens: sheet 28, card 16, control 12, input 14, badge pill.
abstract final class BookVaultRadii {
  static const sheet = 28.0;
  static const card = 16.0;
  static const control = 12.0;
  static const input = 14.0;
  static const pill = 999.0;
}

/// Display font for screen headlines: Anton, uppercase, tight height.
TextStyle bookVaultDisplay({
  double fontSize = 36,
  Color color = BookVaultColors.ink,
  double height = 1.06,
  double letterSpacing = 0.6,
}) {
  return GoogleFonts.anton(
    fontSize: fontSize,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
  );
}

/// Serif for book titles, sheet titles, and the wordmark: Fraunces.
TextStyle bookVaultSerif({
  double fontSize = 20,
  Color color = BookVaultColors.ink,
  FontWeight fontWeight = FontWeight.w600,
  double height = 1.2,
  double? letterSpacing,
}) {
  return GoogleFonts.fraunces(
    fontSize: fontSize,
    color: color,
    fontWeight: fontWeight,
    height: height,
    letterSpacing: letterSpacing,
  );
}

/// Machine label for indices, genres, eyebrow text: JetBrains Mono.
TextStyle bookVaultMono({
  double fontSize = 11,
  Color color = BookVaultColors.muted,
  FontWeight fontWeight = FontWeight.w600,
  double letterSpacing = 1.1,
  double? height,
}) {
  return GoogleFonts.jetBrainsMono(
    fontSize: fontSize,
    color: color,
    fontWeight: fontWeight,
    letterSpacing: letterSpacing,
    height: height,
  );
}

ThemeData buildBookVaultTheme() {
  final scheme = ColorScheme.light(
    primary: BookVaultColors.primary,
    onPrimary: BookVaultColors.onPrimary,
    secondary: BookVaultColors.ink,
    onSecondary: BookVaultColors.onInk,
    surface: BookVaultColors.surface,
    onSurface: BookVaultColors.ink,
    surfaceContainerLowest: BookVaultColors.surface,
    outline: BookVaultColors.border,
    outlineVariant: BookVaultColors.border,
    error: BookVaultColors.danger,
  );

  final textTheme = GoogleFonts.interTextTheme().apply(
    bodyColor: BookVaultColors.ink,
    displayColor: BookVaultColors.ink,
  );
  final buttonTextStyle = GoogleFonts.inter(
    fontSize: 15,
    fontWeight: FontWeight.w600,
  );
  const buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(BookVaultRadii.control)),
  );
  final inputBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(BookVaultRadii.input),
    borderSide: const BorderSide(color: BookVaultColors.border),
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: BookVaultColors.paper,
    fontFamily: GoogleFonts.inter().fontFamily,
    textTheme: textTheme.copyWith(
      displayLarge: bookVaultDisplay(fontSize: 40),
      displayMedium: bookVaultDisplay(fontSize: 34),
      displaySmall: bookVaultDisplay(fontSize: 28),
      headlineMedium: bookVaultSerif(fontSize: 26),
      titleLarge: bookVaultSerif(fontSize: 20),
      titleMedium: GoogleFonts.inter(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: BookVaultColors.ink,
      ),
      labelLarge: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: BookVaultColors.ink,
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: BookVaultColors.paper,
      foregroundColor: BookVaultColors.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: GoogleFonts.inter(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        color: BookVaultColors.ink,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: BookVaultColors.primary,
        foregroundColor: BookVaultColors.onPrimary,
        disabledBackgroundColor: BookVaultColors.border,
        disabledForegroundColor: BookVaultColors.muted,
        minimumSize: const Size(64, 48),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: buttonShape,
        textStyle: buttonTextStyle,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: BookVaultColors.primary,
        minimumSize: const Size(64, 48),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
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
      floatingLabelStyle: const TextStyle(
        color: BookVaultColors.primary,
        fontWeight: FontWeight.w600,
      ),
      hintStyle: const TextStyle(color: BookVaultColors.muted),
      prefixIconColor: BookVaultColors.muted,
      suffixIconColor: BookVaultColors.muted,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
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
    dialogTheme: DialogThemeData(
      backgroundColor: BookVaultColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      titleTextStyle: bookVaultSerif(fontSize: 20, fontWeight: FontWeight.w700),
      contentTextStyle: GoogleFonts.inter(
        fontSize: 14,
        color: BookVaultColors.muted,
        height: 1.45,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: BookVaultColors.ink,
      contentTextStyle: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: BookVaultColors.onInk,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BookVaultRadii.control),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: BookVaultColors.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: BookVaultColors.border,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(BookVaultRadii.sheet),
        ),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: BookVaultColors.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: BookVaultColors.accentSoft,
      elevation: 0,
      height: 68,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          size: 24,
          color: selected ? BookVaultColors.primary : BookVaultColors.muted,
        );
      }),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return GoogleFonts.inter(
          fontSize: 12,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          color: selected ? BookVaultColors.primary : BookVaultColors.muted,
        );
      }),
    ),
    dividerTheme: const DividerThemeData(
      color: BookVaultColors.border,
      thickness: 1,
      space: 1,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: BookVaultColors.primary,
    ),
  );
}
