import 'package:flutter/material.dart';

/// Thème minimaliste sans images - Design épuré et moderne
/// Principe: Couleurs plates, typographie claire, pas de gradients ni décorations
class AppTheme {
  // ============================================================================
  // PALETTE DE COULEURS - Thème clair minimaliste
  // ============================================================================

  static const Color primaryColor = Color(0xFF2C3E50); // Bleu-gris foncé
  static const Color primaryLight = Color(0xFF3D566E);
  static const Color backgroundColor = Color(0xFFF5F5F5);
  static const Color surfaceColor = Color(0xFFFFFFFF);
  static const Color cardColor = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF1A1A1A);
  static const Color textSecondary = Color(0xFF424242);
  static const Color textHint = Color(0xFF616161);
  static const Color errorColor = Color(0xFFC62828);
  static const Color warningColor = Color(0xFFE65100);
  static const Color successColor = Color(0xFF2E7D32);
  static const Color dividerColor = Color(0xFFE0E0E0);
  static const Color borderColor = Color(0xFFE0E0E0);

  // ============================================================================
  // THÈME CLAIR
  // ============================================================================
  static final ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: const ColorScheme.light(
      primary: primaryColor,
      onPrimary: Colors.white,
      secondary: primaryColor,
      onSecondary: Colors.white,
      surface: surfaceColor,
      onSurface: textPrimary,
      background: backgroundColor,
      onBackground: textPrimary,
      error: errorColor,
      onError: Colors.white,
      outline: borderColor,
    ),
    scaffoldBackgroundColor: backgroundColor,
    appBarTheme: const AppBarTheme(
      backgroundColor: primaryColor,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontSize: 20,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.15,
      ),
      iconTheme: IconThemeData(
        color: Colors.white,
        size: 24,
      ),
    ),
    cardTheme: CardThemeData(
      color: cardColor,
      elevation: 0,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(
          color: borderColor,
          width: 1,
        ),
      ),
    ),
  );
}

