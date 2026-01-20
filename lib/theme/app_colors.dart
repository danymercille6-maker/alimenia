// app_colors.dart - Couleurs basées sur le thème "CACAO & CRÈME"
// Toutes les couleurs référencent AppTheme pour cohérence

import 'package:flutter/material.dart';
import 'app_theme.dart';

// ============================================================================
// CONSTANTES DE DESIGN - Palette "CACAO & CRÈME" - Alimenia
// ============================================================================
class AppColors {
  // 🍫 Thème "CACAO & CRÈME" - Style Alimenia Épuré
  // Palette : Bruns chauds, Blancs purs, Style minimaliste et élégant

  // ============================================================================
  // COULEURS PRIMAIRES (Basées sur le thème)
  // ============================================================================

  /// 🍫 PRIMARY - Le brun café riche. C'est l'image de marque.
  static const primary = AppTheme.primary;

  /// 🍫 PRIMARY DARK - Pour les zones d'ombre ou la barre de statut.
  static const primaryDark = AppTheme.primaryDark;

  /// 🍫 PRIMARY LIGHT - Pour les éléments survolés ou focus.
  static const primaryLight = AppTheme.primaryLight;

  // ============================================================================
  // COULEURS SECONDAIRES
  // ============================================================================

  /// 🍫 SECONDARY - Le bronze doux (Accents)
  static const secondary = AppTheme.accent;

  /// 🍫 SECONDARY LIGHT - Beige pâle (Clair pour hover)
  static const secondaryLight = AppTheme.primaryLight;

  // ============================================================================
  // COULEURS TERTIAIRES
  // ============================================================================

  /// 🍫 TERTIARY - Bronze/Cacao (Accents naturels)
  static const tertiary = AppTheme.accent;

  /// 🍫 TERTIARY LIGHT - Beige pâle pour accents
  static const tertiaryLight = AppTheme.primaryLight;

  // Couleurs d'Interface (Thème Clair "CACAO & CRÈME")
  static const background = AppTheme.background;
  static const surface = AppTheme.surface;
  static const surfaceVariant = AppTheme.surfaceVariant;
  static const backgroundLight = AppTheme.surface;

  // Texte (Contraste optimal sur fond clair)
  static const textPrimary = AppTheme.textPrimary;
  static const textSecondary = AppTheme.textSecondary;
  static const textHint = AppTheme.textHint;
  static const textDark = AppTheme.textDark;
  static const textMuted = AppTheme.textMuted;

  // ============================================================================
  // COULEURS D'ÉTAT ET ACCENTS
  // ============================================================================

  /// 🍫 ACCENT - Accents généraux (Bronze/Cacao)
  static const accent = AppTheme.accent;

  /// 🍫 ERROR - Rouge mat (pas flash)
  static const error = AppTheme.error;

  /// 🍫 SUCCESS - Vert forêt (naturel)
  static const success = AppTheme.success;

  /// 🍫 INFO - Bleu standard
  static const info = AppTheme.info;

  /// 🍫 WARNING - Ambre
  static const warning = AppTheme.warning;

  /// 🍫 STATUS - Barre de statut
  static const status = AppTheme.surfaceVariant;

  // ============================================================================
  // BORDURES ET CONTOURS
  // ============================================================================

  /// 🍫 OUTLINE - Bordures brunes subtiles
  static Color get outline => AppTheme.outline;

  /// 🍫 DIVIDER - Séparations brunes subtiles
  static Color get divider => AppTheme.divider;

  /// 🍫 ACTIVE BORDER - Bordures actives (Brun riche)
  static const activeBorder = AppTheme.activeBorder;

  /// 🍫 TAB ACTIVE BORDER - Bordure des onglets actifs
  static const tabActiveBorder = AppTheme.primary;

  // Containers et overlays
  static const primaryContainer = AppTheme.primaryContainer;
  static const secondaryContainer = AppTheme.secondaryContainer;

  // Sélection
  static Color get selectionBackground => AppTheme.selectionBackground;

  // ============================================================================
  // COULEURS SPÉCIFIQUES PAR ÉLÉMENT (Compatibilité)
  // ============================================================================

  // Boutons d'action - Style strict BRUN et BLANC (uniformisation)
  static const buttonBorderGenerationRecette = AppTheme.primary; // Brun
  static const buttonIconGenerationRecette = AppTheme.primary; // Brun
  static const buttonBorderListeEpiceries = AppTheme.primary; // Brun (uniforme)
  static const buttonIconListeEpiceries = AppTheme.primary; // Brun (uniforme)
  static const buttonBorderNutrition = AppTheme.primary; // Brun (uniforme)
  static const buttonIconNutrition = AppTheme.primary; // Brun (uniforme)
  static const buttonBorderScanner = AppTheme.primary; // Brun (uniforme)
  static const buttonIconScanner = AppTheme.primary; // Brun (uniforme)
  static const buttonBorderMesRecettes = AppTheme.primary; // Brun (uniforme)
  static const buttonIconMesRecettes = AppTheme.primary; // Brun (uniforme)
  static const buttonBorderPreferences = AppTheme.primary; // Brun (uniforme)
  static const buttonIconPreferences = AppTheme.primary; // Brun (uniforme)

  // AppBar (utilise le thème)
  static const appBarGradientStart = AppTheme.surface; // Blanc pur
  static const appBarGradientMiddle = AppTheme.surface; // Blanc pur
  static const appBarGradientEnd = AppTheme.surface; // Blanc pur
  static const appBarTitleText = AppTheme.textPrimary; // Brun profond
  static const appBarIcons = AppTheme.primary; // Brun riche

  // ============================================================================
  // GRADIENTS Subtils et Élégants
  // ============================================================================

  // Gradient Principal : Un fondu très léger de blanc vers gris chaud
  static LinearGradient get primaryGradient => const LinearGradient(
        colors: [
          AppTheme.surface,      // Blanc pur
          AppTheme.background,   // Blanc crème
        ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      );

  // Gradient Foncé : Pour les boutons pleins (Brun riche vers nuance plus pâle)
  static LinearGradient get primaryDarkGradient => const LinearGradient(
        colors: [
          AppTheme.primary,      // Brun riche
          Color(0xFF6D4C41),     // Nuance un peu plus pâle
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  // Gradient "Warm" : Pour donner de la vie sans agresser
  static LinearGradient get warmGradient => LinearGradient(
        colors: [
          AppTheme.surface,
          AppTheme.primaryLight.withOpacity(0.3),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  // Carte Gradient : Très subtil pour donner du volume
  static LinearGradient get cardGradient => const LinearGradient(
        colors: [
          AppTheme.surface,      // Blanc pur
          Color(0xFFFCFCFC),    // Blanc presque pur
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  // Gradients d'état (gardés simples)
  static LinearGradient get successGradient => LinearGradient(
        colors: [
          AppTheme.success,
          AppTheme.success.withOpacity(0.8),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  static LinearGradient get infoGradient => LinearGradient(
        colors: [
          AppTheme.info,
          AppTheme.info.withOpacity(0.8),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  static LinearGradient get errorGradient => LinearGradient(
        colors: [
          AppTheme.error,
          AppTheme.error.withOpacity(0.8),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  static LinearGradient get backgroundGradient => LinearGradient(
        colors: [
          AppTheme.background,
          AppTheme.surface,
          AppTheme.background,
        ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      );
}
