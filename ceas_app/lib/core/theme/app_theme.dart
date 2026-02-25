import 'package:flutter/material.dart';

/// Tema oficial de la aplicación CEAS
/// Centro Ecuestre Apóstol Santiago
///
/// Paleta basada en el logo institucional verde
/// con acentos dorados que evocan la elegancia ecuestre.
class CeasColors {
  CeasColors._();

  // === Verdes institucionales (del logo) ===
  static const Color primaryGreen = Color(0xFF2E7D32);
  static const Color darkGreen = Color(0xFF1B5E20);
  static const Color deepGreen = Color(0xFF0D3B12);
  static const Color lightGreen = Color(0xFF4CAF50);
  static const Color paleGreen = Color(0xFFE8F5E9);
  static const Color mintGreen = Color(0xFFC8E6C9);

  // === Dorados ecuestres ===
  static const Color gold = Color(0xFFD4A843);
  static const Color lightGold = Color(0xFFF5E6B8);
  static const Color darkGold = Color(0xFFB8860B);

  // === Neutros cálidos ===
  static const Color cream = Color(0xFFFAF8F0);
  static const Color warmWhite = Color(0xFFFFFDF5);
  static const Color warmGrey = Color(0xFF5D5C58);
  static const Color darkText = Color(0xFF1A1A1A);
  static const Color subtleText = Color(0xFF6B6B6B);
  static const Color divider = Color(0xFFE8E6DF);

  // === Semánticos ===
  static const Color success = Color(0xFF2E7D32);
  static const Color error = Color(0xFFC62828);
  static const Color warning = Color(0xFFE65100);
  static const Color info = Color(0xFF1565C0);
}

class CeasTheme {
  CeasTheme._();

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,

      // === Color Scheme ===
      colorScheme: ColorScheme.fromSeed(
        seedColor: CeasColors.primaryGreen,
        brightness: Brightness.light,
        primary: CeasColors.primaryGreen,
        onPrimary: Colors.white,
        primaryContainer: CeasColors.paleGreen,
        onPrimaryContainer: CeasColors.darkGreen,
        secondary: CeasColors.gold,
        onSecondary: Colors.white,
        secondaryContainer: CeasColors.lightGold,
        onSecondaryContainer: CeasColors.darkGold,
        surface: CeasColors.warmWhite,
        onSurface: CeasColors.darkText,
        error: CeasColors.error,
        onError: Colors.white,
      ),

      // === Scaffold ===
      scaffoldBackgroundColor: CeasColors.cream,

      // === AppBar ===
      appBarTheme: const AppBarTheme(
        backgroundColor: CeasColors.primaryGreen,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontFamily: 'Roboto',
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: Colors.white,
          letterSpacing: 0.3,
        ),
        iconTheme: IconThemeData(color: Colors.white),
      ),

      // === TabBar ===
      tabBarTheme: const TabBarThemeData(
        labelColor: Colors.white,
        unselectedLabelColor: Colors.white70,
        indicatorColor: CeasColors.gold,
        indicatorSize: TabBarIndicatorSize.label,
        labelStyle: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        unselectedLabelStyle: TextStyle(fontWeight: FontWeight.w400, fontSize: 14),
      ),

      // === Cards ===
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 1,
        shadowColor: Colors.black.withOpacity(0.08),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        margin: const EdgeInsets.symmetric(vertical: 4),
      ),

      // === Elevated Button ===
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: CeasColors.primaryGreen,
          foregroundColor: Colors.white,
          elevation: 2,
          shadowColor: CeasColors.primaryGreen.withOpacity(0.3),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
      ),

      // === Filled Button ===
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: CeasColors.primaryGreen,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),

      // === Outlined Button ===
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: CeasColors.primaryGreen,
          side: const BorderSide(color: CeasColors.primaryGreen, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),

      // === Text Button ===
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: CeasColors.primaryGreen,
        ),
      ),

      // === Input Decoration ===
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: CeasColors.divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: CeasColors.divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: CeasColors.primaryGreen, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: CeasColors.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: CeasColors.error, width: 2),
        ),
        labelStyle: const TextStyle(color: CeasColors.subtleText),
        hintStyle: TextStyle(color: CeasColors.subtleText.withOpacity(0.6)),
        prefixIconColor: CeasColors.subtleText,
      ),

      // === Floating Action Button ===
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: CeasColors.primaryGreen,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: CircleBorder(),
      ),

      // === Checkbox ===
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return CeasColors.primaryGreen;
          }
          return null;
        }),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),

      // === Switch ===
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          return CeasColors.subtleText;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return CeasColors.primaryGreen;
          return CeasColors.divider;
        }),
      ),

      // === Bottom Navigation Bar ===
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Colors.white,
        selectedItemColor: CeasColors.primaryGreen,
        unselectedItemColor: CeasColors.subtleText,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
        selectedLabelStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        unselectedLabelStyle: TextStyle(fontSize: 12),
      ),

      // === Chip ===
      chipTheme: ChipThemeData(
        backgroundColor: CeasColors.paleGreen,
        labelStyle: const TextStyle(color: CeasColors.darkGreen, fontSize: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        side: BorderSide.none,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      ),

      // === Divider ===
      dividerTheme: const DividerThemeData(
        color: CeasColors.divider,
        thickness: 1,
        space: 24,
      ),

      // === Snackbar ===
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),

      // === Dialog ===
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titleTextStyle: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: CeasColors.darkText,
        ),
      ),

      // === Bottom Sheet ===
      bottomSheetTheme: const BottomSheetThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),

      // === Text Theme ===
      textTheme: const TextTheme(
        displayLarge: TextStyle(color: CeasColors.darkText, fontWeight: FontWeight.w700),
        displayMedium: TextStyle(color: CeasColors.darkText, fontWeight: FontWeight.w700),
        displaySmall: TextStyle(color: CeasColors.darkText, fontWeight: FontWeight.w700),
        headlineLarge: TextStyle(color: CeasColors.darkText, fontWeight: FontWeight.w600),
        headlineMedium: TextStyle(color: CeasColors.darkText, fontWeight: FontWeight.w600),
        headlineSmall: TextStyle(color: CeasColors.darkText, fontWeight: FontWeight.w600),
        titleLarge: TextStyle(color: CeasColors.darkText, fontWeight: FontWeight.w600),
        titleMedium: TextStyle(color: CeasColors.darkText, fontWeight: FontWeight.w500),
        titleSmall: TextStyle(color: CeasColors.darkText, fontWeight: FontWeight.w500),
        bodyLarge: TextStyle(color: CeasColors.darkText),
        bodyMedium: TextStyle(color: CeasColors.darkText),
        bodySmall: TextStyle(color: CeasColors.subtleText),
        labelLarge: TextStyle(color: CeasColors.darkText, fontWeight: FontWeight.w600),
        labelMedium: TextStyle(color: CeasColors.subtleText),
        labelSmall: TextStyle(color: CeasColors.subtleText),
      ),

      // === Progress Indicator ===
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: CeasColors.primaryGreen,
      ),

      // === Expansion Tile ===
      expansionTileTheme: const ExpansionTileThemeData(
        collapsedIconColor: CeasColors.subtleText,
        iconColor: CeasColors.primaryGreen,
      ),
    );
  }
}
