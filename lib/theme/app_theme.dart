// ─────────────────────────────────────────────────────────────────────────────
// app_theme.dart
// Design tokens from the "FinTrack Simple" design: colors, type scale,
// spacing, plus ThemeData and a snackbar helper.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/transaction.dart';

class AppTheme {
  AppTheme._();

  // ── Colors (light) ────────────────────────────────────────────────────────
  static const Color primary               = Color(0xFF022E1D);
  static const Color onPrimary             = Colors.white;
  static const Color primaryContainer      = Color(0xFF1C4532);
  static const Color secondaryContainer    = Color(0xFFD2E4D7);
  static const Color onSecondaryContainer  = Color(0xFF101F17);

  static const Color error                 = Color(0xFFBA1A1A);
  static const Color errorContainer        = Color(0xFFFFDAD6);
  static const Color onErrorContainer      = Color(0xFF93000A);

  static const Color success               = Color(0xFF15803D);
  static const Color successContainer      = Color(0xFFDCFCE7);

  static const Color surface               = Color(0xFFF9FAF6);
  static const Color surfaceLowest         = Color(0xFFFFFFFF);
  static const Color surfaceLow            = Color(0xFFF3F4F0);
  static const Color surfaceContainer      = Color(0xFFEEEEEB);
  static const Color onSurface             = Color(0xFF1A1C1A);
  static const Color onSurfaceVariant      = Color(0xFF414943);
  static const Color outline               = Color(0xFF717973);
  static const Color outlineVariant        = Color(0xFFC1C8C1);
  static const Color inverseSurface        = Color(0xFF2F312F);

  // Border colors with the design's opacity (/60, /70)
  static Color get border       => outlineVariant.withValues(alpha: 0.7);
  static Color get borderSubtle => outlineVariant.withValues(alpha: 0.6);

  // ── Spacing (px) ──────────────────────────────────────────────────────────
  static const double gutterXs   = 4;
  static const double gutterSm   = 8;
  static const double gutterMd   = 12;
  static const double gutterLg   = 16;
  static const double gutterXl   = 24;
  static const double section    = 32;
  static const double pageMargin = 24;

  // ── Radius ────────────────────────────────────────────────────────────────
  static const double radiusSm = 6;
  static const double radiusMd = 12;
  static const double radiusLg = 16;

  // ── Type colors (expense / income / subscription) ─────────────────────────
  static Color typeColor(TransactionType type) => switch (type) {
        TransactionType.expense      => error,
        TransactionType.income       => success,
        TransactionType.subscription => primary,
      };

  static Color typeContainer(TransactionType type) => switch (type) {
        TransactionType.expense      => errorContainer,
        TransactionType.income       => successContainer,
        TransactionType.subscription => secondaryContainer,
      };

  // ── Type scale ────────────────────────────────────────────────────────────
  static const _tabular = [FontFeature.tabularFigures()];

  // Instrument Serif — headlines and big amounts
  static TextStyle get displayMobile => GoogleFonts.instrumentSerif(
      fontSize: 32, height: 38 / 32, letterSpacing: -0.25,
      color: primary, fontFeatures: _tabular);
  static TextStyle get headlineLg => GoogleFonts.instrumentSerif(
      fontSize: 30, height: 36 / 30, letterSpacing: -0.2, color: primary);
  static TextStyle get headlineMd => GoogleFonts.instrumentSerif(
      fontSize: 24, height: 30 / 24, color: primary, fontFeatures: _tabular);

  // Instrument Sans — titles, body, labels
  static TextStyle get titleLg => GoogleFonts.instrumentSans(
      fontSize: 17, height: 24 / 17, letterSpacing: -0.1,
      fontWeight: FontWeight.w600, color: primary);
  static TextStyle get titleMd => GoogleFonts.instrumentSans(
      fontSize: 15, height: 22 / 15, fontWeight: FontWeight.w600,
      color: primary, fontFeatures: _tabular);
  static TextStyle get bodyMd => GoogleFonts.instrumentSans(
      fontSize: 14, height: 20 / 14, color: onSurface);
  static TextStyle get labelLg => GoogleFonts.instrumentSans(
      fontSize: 14, height: 20 / 14, letterSpacing: 0.1,
      fontWeight: FontWeight.w600, color: primary);
  static TextStyle get labelMd => GoogleFonts.instrumentSans(
      fontSize: 12, height: 16 / 12, letterSpacing: 0.2,
      fontWeight: FontWeight.w500, color: onSurfaceVariant, fontFeatures: _tabular);
  static TextStyle get labelSm => GoogleFonts.instrumentSans(
      fontSize: 12, height: 16 / 12, letterSpacing: 0.3,
      fontWeight: FontWeight.w500, color: onSurfaceVariant);

  /// Uppercase "tracking-wider" label, e.g. TOTAL BALANCE
  static TextStyle get overline => labelSm.copyWith(letterSpacing: 0.6);

  // Spline Sans Mono — small counts like "12 entries"
  static TextStyle get monoSm => GoogleFonts.splineSansMono(
      fontSize: 12, height: 16 / 12, color: onSurfaceVariant);

  // ── Snackbar ──────────────────────────────────────────────────────────────
  // Pass a messenger captured before an `await` to stay safe across async gaps
  static void showSnack(
    ScaffoldMessengerState messenger,
    String message, {
    bool isError = false,
  }) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(message, style: bodyMd.copyWith(color: Colors.white)),
        backgroundColor: isError ? error : inverseSurface,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusMd)),
        margin: const EdgeInsets.all(gutterLg),
      ));
  }

  // ── ThemeData ─────────────────────────────────────────────────────────────
  static ThemeData get theme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        primary: primary,
        onPrimary: onPrimary,
        primaryContainer: primaryContainer,
        secondaryContainer: secondaryContainer,
        onSecondaryContainer: onSecondaryContainer,
        error: error,
        errorContainer: errorContainer,
        surface: surface,
        onSurface: onSurface,
        onSurfaceVariant: onSurfaceVariant,
        outline: outline,
        outlineVariant: outlineVariant,
      ),
      scaffoldBackgroundColor: surface,
      textTheme: GoogleFonts.instrumentSansTextTheme(),
      dividerTheme: DividerThemeData(color: borderSubtle, thickness: 1, space: 1),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: surfaceLowest,
        surfaceTintColor: Colors.transparent,
      ),
      datePickerTheme: const DatePickerThemeData(
        backgroundColor: surfaceLowest,
        surfaceTintColor: Colors.transparent,
      ),
    );
  }
}
