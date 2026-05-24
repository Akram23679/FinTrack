import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {

  // ── Primary Colors ───────────────────────────────────────────────────────
  // Dark navy blue — used for headers, buttons, balance text
  static const Color primary = Color(0xFF0D1B6E);

  // Bright blue — used for links, active states
  static const Color accent = Color(0xFF3D5AFE);

  // ── Background ───────────────────────────────────────────────────────────
  // Light grayish blue — main app background
  static const Color background = Color(0xFFF0F2F8);

  // Pure white — card backgrounds
  static const Color cardBg = Colors.white;

  // ── Transaction Colors ────────────────────────────────────────────────────
  // Green — income transactions
  static const Color incomeGreen      = Color(0xFF2E7D32);
  static const Color incomeGreenLight = Color(0xFFE8F5E9);

  // Red — expense transactions
  static const Color expenseRed      = Color(0xFFC62828);
  static const Color expenseRedLight = Color(0xFFFFEBEE);

  // ── Text Colors ───────────────────────────────────────────────────────────
  // Dark — titles, amounts, important text
  static const Color textDark  = Color(0xFF0D1B6E);

  // Mid — subtitles, categories
  static const Color textMid   = Color(0xFF546E7A);

  // Light — timestamps, hints, labels
  static const Color textLight = Color(0xFF90A4AE);

  // ── Divider & Border ──────────────────────────────────────────────────────
  static const Color divider = Color(0xFFE0E4EF);

  // ── ThemeData ─────────────────────────────────────────────────────────────
  // Used in MaterialApp — applies to entire app
  static ThemeData get theme {
    return ThemeData(
      useMaterial3: true,

      // Color scheme built from our primary color
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        surface: background,
      ),

      // App background color
      scaffoldBackgroundColor: background,

      // DM Sans font for all text in app
      textTheme: GoogleFonts.dmSansTextTheme(
        const TextTheme(
          // Large titles — e.g. balance amount
          displayLarge: TextStyle(
            fontSize: 34,
            fontWeight: FontWeight.w800,
            color: textDark,
          ),
          // Screen titles
          titleLarge: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: textDark,
          ),
          // Card titles
          titleMedium: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: textDark,
          ),
          // Transaction names
          bodyLarge: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: textDark,
          ),
          // Subtitles, categories
          bodyMedium: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w400,
            color: textMid,
          ),
          // Timestamps, small labels
          labelSmall: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w400,
            color: textLight,
          ),
        ),
      ),

      // AppBar style — top bar of each screen
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.dmSans(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: primary,
        ),
        iconTheme: const IconThemeData(color: primary),
      ),

      // ElevatedButton style — e.g. Save Expense button
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(double.infinity, 54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: GoogleFonts.dmSans(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),

      // Card style — white rounded boxes
      cardTheme: CardThemeData(
        color: cardBg,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),

      // Input field style — search bar, notes field
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardBg,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: primary, width: 1.5),
        ),
        hintStyle: GoogleFonts.dmSans(
          fontSize: 14,
          color: textLight,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
    );
  }
}