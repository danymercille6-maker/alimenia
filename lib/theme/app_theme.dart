// app_theme.dart - Thème Neutre, Chic et Élégant avec Contraste Optimal
// Design moderne avec palette neutre pour une lisibilité parfaite (WCAG AAA)

import 'package:flutter/material.dart';

/// Classe principale contenant toutes les couleurs du thème
/// Thème neutre, chic, avec contraste élevé pour une lecture optimale
class AppTheme {
  // ============================================================================
  // THÈME NEUTRE & CHIC - Couleurs principales
  // ============================================================================

  /// PRIMARY - Bleu-gris profond et professionnel (contraste élevé)
  static const Color primary = Color(0xFF2C3E50); // Bleu-gris foncé #2C3E50

  /// PRIMARY DARK - Version encore plus foncée pour contrastes
  static const Color primaryDark = Color(0xFF1A252F); // Presque noir bleuté

  /// PRIMARY LIGHT - Version claire pour hover/focus
  static const Color primaryLight = Color(0xFF3D566E); // Bleu-gris moyen

  /// ACCENT - Accent discret et élégant (bleu subtil)
  static const Color accent = Color(0xFF34495E); // Gris-bleu élégant

  // ============================================================================
  // COULEURS D'INTERFACE - Fonds neutres
  // ============================================================================

  /// BACKGROUND - Fond principal (blanc pur pour contraste maximal)
  static const Color background = Color(0xFFFFFFFF); // Blanc pur #FFFFFF

  /// SURFACE - Surface principale (blanc pur)
  static const Color surface = Color(0xFFFFFFFF); // Blanc pur #FFFFFF

  /// SURFACE VARIANT - Surface secondaire (gris très clair)
  static const Color surfaceVariant = Color(0xFFF8F9FA); // Gris très clair

  // ============================================================================
  // COULEURS DE TEXTE - Contraste Optimal (WCAG AAA)
  // ============================================================================

  /// TEXT PRIMARY - Texte principal (noir profond pour contraste maximal)
  static const Color textPrimary = Color(0xFF1A1A1A); // Presque noir #1A1A1A

  /// TEXT SECONDARY - Texte secondaire (gris foncé lisible)
  static const Color textSecondary = Color(0xFF424242); // Gris foncé #424242

  /// TEXT HINT - Hints et commentaires (gris moyen)
  static const Color textHint = Color(0xFF616161); // Gris moyen #616161

  /// TEXT DARK - Texte actif (noir profond)
  static const Color textDark = Color(0xFF000000); // Noir pur pour contraste max

  /// TEXT MUTED - Variables et texte désactivé (gris)
  static const Color textMuted = Color(0xFF757575); // Gris #757575

  // ============================================================================
  // COULEURS D'ÉTAT - Avec bons contrastes
  // ============================================================================

  /// ERROR - Rouge élégant avec bon contraste
  static const Color error = Color(0xFFC62828); // Rouge foncé #C62828

  /// SUCCESS - Vert discret et professionnel
  static const Color success = Color(0xFF2E7D32); // Vert foncé #2E7D32

  /// INFO - Bleu professionnel
  static const Color info = Color(0xFF1565C0); // Bleu foncé #1565C0

  /// WARNING - Orange-ambre visible
  static const Color warning = Color(0xFFE65100); // Orange foncé #E65100

  // ============================================================================
  // BORDURES ET CONTOURS - Subtils et élégants
  // ============================================================================

  /// OUTLINE - Bordures discrètes
  static const Color outline = Color(0xFFE0E0E0); // Gris clair #E0E0E0

  /// DIVIDER - Séparations subtiles
  static const Color divider = Color(0xFFE0E0E0); // Gris clair #E0E0E0

  /// ACTIVE BORDER - Bordures actives (couleur primaire)
  static const Color activeBorder = Color(0xFF2C3E50); // Bleu-gris foncé

  // ============================================================================
  // CONTAINERS
  // ============================================================================

  /// PRIMARY CONTAINER - Container élégant (gris très clair)
  static const Color primaryContainer = Color(0xFFF5F5F5); // Gris très clair

  /// SECONDARY CONTAINER - Container secondaire
  static const Color secondaryContainer = Color(0xFFFAFAFA); // Blanc cassé

  /// SELECTION BACKGROUND - Fond de sélection (bleu-gris très clair)
  static Color get selectionBackground => primary.withOpacity(0.08);

  // ============================================================================
  // COMPATIBILITÉ - Pour modern_theme.dart (réutilisation du thème principal)
  // ============================================================================

  /// CHIC ACCENT - Utilise la couleur primaire (cohérence)
  static const Color chicAccent = Color(0xFF2C3E50);

  /// CHIC ACCENT DARK - Version foncée
  static const Color chicAccentDark = Color(0xFF1A252F);

  /// CHIC SURFACE - Surface (blanc)
  static const Color chicSurface = Color(0xFFFFFFFF);

  /// CHIC BACKGROUND - Fond (blanc)
  static const Color chicBackground = Color(0xFFFFFFFF);

  /// CHIC SURFACE LIGHT - Surface claire
  static const Color chicSurfaceLight = Color(0xFFF8F9FA);

  /// TEXT LIGHT - Texte clair (noir pour contraste)
  static const Color textLight = Color(0xFF1A1A1A);

  /// TEXT GREY - Texte gris (gris foncé lisible)
  static const Color textGrey = Color(0xFF424242); // Gris foncé lisible

  // ============================================================================
  // THÈME MATERIAL - Thème Neutre & Chic avec Contraste Optimal
  // ============================================================================

  /// THÈME PRINCIPAL - Thème clair neutre et chic avec contraste maximal
  static ThemeData get darkChicTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light, // Thème clair pour meilleur contraste
      colorScheme: const ColorScheme.light(
        // Couleur primaire - Bleu-gris professionnel
        primary: primary, // #2C3E50
        onPrimary: Colors.white, // Blanc pour contraste maximal
        // Couleur secondaire
        secondary: accent, // #34495E
        onSecondary: Colors.white,
        // Tertiaire - Pour accents subtils
        tertiary: Color(0xFF546E7A), // Bleu-gris moyen
        onTertiary: Colors.white,
        // Surfaces
        surface: surface, // Blanc pur
        onSurface: textPrimary, // Noir pour contraste maximal
        surfaceVariant: surfaceVariant, // Gris très clair
        onSurfaceVariant: textSecondary, // Gris foncé lisible
        // Fond
        background: background, // Blanc pur
        onBackground: textPrimary, // Noir pour contraste maximal
        // Bordures
        outline: const Color(0xFFE0E0E0), // Gris clair subtil
        outlineVariant: const Color(0xFFE0E0E0),
        // États
        error: error, // Rouge foncé
        onError: Colors.white,
        errorContainer: Color(0xFFFFEBEE), // Rouge très clair
        onErrorContainer: error,
        // Conteneurs
        primaryContainer: primaryContainer,
        onPrimaryContainer: primary,
        secondaryContainer: secondaryContainer,
        onSecondaryContainer: textPrimary,
      ),
      // Scaffold - Fond blanc pur
      scaffoldBackgroundColor: background,
      // AppBar - Bleu-gris dégradé (base bleu-gris, texte blanc)
      appBarTheme: const AppBarTheme(
        backgroundColor: primary,
        surfaceTintColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        shadowColor: Color(0x1A000000),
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
        actionsIconTheme: IconThemeData(
          color: Colors.white,
          size: 24,
        ),
        toolbarTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      ),
      // Cartes - Style suisse: blanc + bordure noire fine
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(
            color: Colors.black87,
            width: 1,
          ),
        ),
        margin: const EdgeInsets.all(8),
      ),
      // Boutons élevés - Noir & blanc, carré
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.black87,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.zero,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.0,
          ),
        ),
      ),
      // Boutons avec contour - Noir, carré
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.black87,
          side: const BorderSide(color: Colors.black87, width: 1),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.zero,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.0,
          ),
        ),
      ),
      // Boutons texte - Noir, souligné
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: Colors.black87,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.0,
            decoration: TextDecoration.underline,
          ),
        ),
      ),
      // Champs de texte - Contraste optimal
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        hintStyle: const TextStyle(
          color: textHint,
          fontSize: 16,
        ),
        labelStyle: const TextStyle(
          color: textSecondary,
          fontSize: 16,
        ),
        border: const OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: Colors.black87, width: 1),
        ),
        enabledBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: Colors.black87, width: 1),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: Colors.black87, width: 2),
        ),
        errorBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: error, width: 2),
        ),
        focusedErrorBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: error, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
      // Dialogues
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: Colors.black87, width: 1),
        ),
        titleTextStyle: const TextStyle(
          color: textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.0,
        ),
        contentTextStyle: const TextStyle(
          color: textSecondary,
          fontSize: 16,
        ),
      ),
      // SnackBar
      snackBarTheme: SnackBarThemeData(
        backgroundColor: textPrimary, // Fond sombre
        contentTextStyle: const TextStyle(
          color: Colors.white, // Texte blanc pour contraste
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        actionTextColor: Colors.white,
      ),
      // Divider
      dividerTheme: const DividerThemeData(
        color: Colors.black87,
        thickness: 1,
        space: 1,
      ),
      // ListTile
      listTileTheme: const ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        iconColor: textPrimary,
        textColor: textPrimary,
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 16,
          fontWeight: FontWeight.w500,
        ),
        subtitleTextStyle: TextStyle(
          color: textSecondary,
          fontSize: 14,
        ),
      ),
      // TabBar - Texte blanc pour AppBar colorée
      tabBarTheme: const TabBarThemeData(
        labelColor: Colors.white,
        unselectedLabelColor: Colors.white70,
        indicatorColor: Colors.white,
        labelStyle: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        unselectedLabelStyle: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.normal,
        ),
      ),
    );
  }
}
