import 'package:flutter/material.dart';

/// Thème minimaliste sans images - Design épuré et moderne
/// Principe: Couleurs plates, typographie claire, pas de gradients ni décorations
class AppTheme {
  // ============================================================================
  // PALETTE DE COULEURS - Minimaliste et contrastée
  // ============================================================================
  
  // Couleur primaire (Vert Alimenia)
  static const Color primaryColor = Color(0xFF4CAF50); // Vert #4CAF50
  static const Color primaryDark = Color(0xFF388E3C); // Vert foncé
  static const Color primaryLight = Color(0xFF81C784); // Vert clair
  
  // Couleurs secondaires
  static const Color secondaryColor = Color(0xFF757575); // Gris neutre
  static const Color accentColor = Color(0xFF2196F3); // Bleu pour accents
  
  // Couleurs de fond
  static const Color backgroundColor = Color(0xFFFFFFFF); // Blanc pur
  static const Color surfaceColor = Color(0xFFFAFAFA); // Gris très clair
  static const Color cardColor = Color(0xFFFFFFFF); // Blanc pour cartes
  
  // Couleurs de texte
  static const Color textPrimary = Color(0xFF212121); // Noir profond
  static const Color textSecondary = Color(0xFF757575); // Gris moyen
  static const Color textHint = Color(0xFF9E9E9E); // Gris clair
  
  // Couleurs d'état
  static const Color errorColor = Color(0xFFD32F2F); // Rouge
  static const Color successColor = Color(0xFF388E3C); // Vert
  static const Color warningColor = Color(0xFFF57C00); // Orange
  
  // Bordures et séparateurs
  static const Color dividerColor = Color(0xFFE0E0E0); // Gris très clair
  static const Color borderColor = Color(0xFFE0E0E0); // Même que divider

  // ============================================================================
  // THÈME CLAIR - Minimaliste sans images
  // ============================================================================
  static final ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    
    // Schéma de couleurs
    colorScheme: ColorScheme.light(
      primary: primaryColor,
      onPrimary: Colors.white,
      primaryContainer: primaryLight.withOpacity(0.1),
      secondary: secondaryColor,
      onSecondary: Colors.white,
      error: errorColor,
      onError: Colors.white,
      surface: surfaceColor,
      onSurface: textPrimary,
      background: backgroundColor,
      onBackground: textPrimary,
    ),
    
    // Fond de l'application
    scaffoldBackgroundColor: backgroundColor,
    
    // ============================================================================
    // APP BAR - Simple et épuré (Gris-bleu foncé)
    // ============================================================================
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF2C3E50), // Gris-bleu foncé
      foregroundColor: Colors.white,
      elevation: 0, // Pas d'ombre
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontSize: 20,
        fontWeight: FontWeight.w600, // Semi-bold au lieu de bold
        letterSpacing: 0.15,
      ),
      iconTheme: IconThemeData(
        color: Colors.white,
        size: 24,
      ),
    ),
    
    // ============================================================================
    // CARTES - Plates sans ombre
    // ============================================================================
    cardTheme: CardThemeData(
      color: cardColor,
      elevation: 0, // Pas d'ombre
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(
          color: borderColor,
          width: 1,
        ),
      ),
    ),
    
    // ============================================================================
    // BOUTONS - Formes simples
    // ============================================================================
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 0, // Pas d'ombre
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5,
        ),
      ),
    ),
    
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: primaryColor,
        side: const BorderSide(color: primaryColor, width: 1.5),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5,
        ),
      ),
    ),
    
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: primaryColor,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        textStyle: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    
    // ============================================================================
    // TYPOGRAPHIE - Claire et lisible
    // ============================================================================
    textTheme: const TextTheme(
      displayLarge: TextStyle(
        fontSize: 32,
        fontWeight: FontWeight.w700,
        color: textPrimary,
        letterSpacing: -0.5,
      ),
      displayMedium: TextStyle(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        color: textPrimary,
        letterSpacing: -0.5,
      ),
      displaySmall: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        color: textPrimary,
        letterSpacing: 0,
      ),
      headlineLarge: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w600,
        color: textPrimary,
        letterSpacing: 0,
      ),
      headlineMedium: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: textPrimary,
        letterSpacing: 0.15,
      ),
      headlineSmall: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: textPrimary,
        letterSpacing: 0.15,
      ),
      titleLarge: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: textPrimary,
        letterSpacing: 0.15,
      ),
      titleMedium: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: textPrimary,
        letterSpacing: 0.1,
      ),
      titleSmall: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: textPrimary,
        letterSpacing: 0.1,
      ),
      bodyLarge: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.normal,
        color: textPrimary,
        letterSpacing: 0.5,
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.normal,
        color: textPrimary,
        letterSpacing: 0.25,
      ),
      bodySmall: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.normal,
        color: textSecondary,
        letterSpacing: 0.4,
      ),
      labelLarge: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: textPrimary,
        letterSpacing: 0.1,
      ),
      labelMedium: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: textSecondary,
        letterSpacing: 0.5,
      ),
      labelSmall: TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w500,
        color: textSecondary,
        letterSpacing: 0.5,
      ),
    ),
    
    // ============================================================================
    // CHAMPS DE TEXTE - Bordures simples
    // ============================================================================
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surfaceColor,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: borderColor, width: 1),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: borderColor, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: primaryColor, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: errorColor, width: 1),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    ),
    
    // ============================================================================
    // DIVISEURS - Lignes simples
    // ============================================================================
    dividerTheme: const DividerThemeData(
      color: dividerColor,
      thickness: 1,
      space: 1,
    ),
    
    // ============================================================================
    // ICÔNES - Taille standardisée
    // ============================================================================
    iconTheme: const IconThemeData(
      color: textPrimary,
      size: 24,
    ),
    
    // ============================================================================
    // LIST TILES - Style minimaliste
    // ============================================================================
    listTileTheme: const ListTileThemeData(
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      minLeadingWidth: 40,
    ),
  );
}

