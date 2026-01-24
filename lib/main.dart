// main.dart - Thème "CACAO & CRÈME" - Style Alimenia Épuré
// Identité visuelle : Design sophistiqué et élégant 2024
// Palette : Bruns chauds, Blancs purs, Style minimaliste
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:window_manager/window_manager.dart';

import 'app_localizations.dart';
import 'firebase_options.dart';
import 'theme.dart' as NewTheme;
import 'auth/login_page.dart';
import 'auth/registration_page.dart';
import 'enhanced_home_page.dart';
import 'pages/inventory/base_storage_page.dart';
import 'pages/nutrition/add_food_page.dart';
import 'pages/nutrition/nutrition_dashboard.dart';
import 'pages/nutrition/nutrition_goals_page.dart';
import 'pages/nutrition/nutrition_history_page.dart';
import 'pages/recipes/generateur_ia.dart';
import 'pages/recipes/recettes_enregistrees_page.dart';
import 'pages/shopping/shopping_list_page.dart';
import 'settings_page.dart';
import 'theme/app_theme.dart';

// ============================================================================
// CONSTANTES DE DESIGN - Palette "CACAO & CRÈME" - Alimenia
// ============================================================================
class AppColors {
  // 🍫 Thème "CACAO & CRÈME" - Style Alimenia Épuré
  // Palette : Bruns chauds, Blancs purs, Style minimaliste et élégant

  // ============================================================================
  // COULEURS PRIMAIRES (Générales - gardées pour compatibilité)
  // ============================================================================

  /// 🍫 PRIMARY - Le brun café riche. C'est l'image de marque.
  static const primary = AppTheme.primary; // Brun café #5D4037

  /// 🍫 PRIMARY DARK - Pour les zones d'ombre ou la barre de statut.
  static const primaryDark = AppTheme.primaryDark; // Brun profond #3E2723

  /// 🍫 PRIMARY LIGHT - Pour les éléments survolés ou focus.
  static const primaryLight = AppTheme.primaryLight; // Blanc pur #FFFFFF

  // ============================================================================
  // COULEURS SPÉCIFIQUES PAR ÉLÉMENT - MODIFIABLES INDIVIDUELLEMENT
  // ============================================================================

  // --- BOUTONS D'ACTION (Page principale) - Uniformisation BRUN & BLANC ---

  /// 🍫 BOUTON "Génération de recette" - Contour
  /// 🍫 Utilisé dans: enhanced_home_page.dart ligne 336
  static const buttonBorderGenerationRecette = AppTheme.primary; // Brun riche

  /// 🍫 BOUTON "Génération de recette" - Icône
  /// 🍫 Utilisé dans: enhanced_home_page.dart ligne 488
  static const buttonIconGenerationRecette = AppTheme.primary; // Brun riche

  /// 🍫 BOUTON "Liste épiceries" - Contour
  /// 🍫 Utilisé dans: enhanced_home_page.dart ligne 345
  static const buttonBorderListeEpiceries = AppTheme.primary; // Brun riche (uniforme)

  /// 🍫 BOUTON "Liste épiceries" - Icône
  /// 🍫 Utilisé dans: enhanced_home_page.dart ligne 488
  static const buttonIconListeEpiceries = AppTheme.primary; // Brun riche (uniforme)

  /// 🍫 BOUTON "Nutrition" - Contour
  /// 🍫 Utilisé dans: enhanced_home_page.dart ligne 358
  static const buttonBorderNutrition = AppTheme.primary; // Brun riche (uniforme)

  /// 🍫 BOUTON "Nutrition" - Icône
  /// 🍫 Utilisé dans: enhanced_home_page.dart ligne 488
  static const buttonIconNutrition = AppTheme.primary; // Brun riche (uniforme)

  /// 🍫 BOUTON "Scanner" - Contour
  /// 🍫 Utilisé dans: enhanced_home_page.dart ligne 371
  static const buttonBorderScanner = AppTheme.primary; // Brun riche (uniforme)

  /// 🍫 BOUTON "Scanner" - Icône
  /// 🍫 Utilisé dans: enhanced_home_page.dart ligne 488
  static const buttonIconScanner = AppTheme.primary; // Brun riche (uniforme)

  /// 🍫 BOUTON "Mes Recettes" - Contour
  /// 🍫 Utilisé dans: enhanced_home_page.dart ligne 384
  static const buttonBorderMesRecettes = AppTheme.primary; // Brun riche (uniforme)

  /// 🍫 BOUTON "Mes Recettes" - Icône
  /// 🍫 Utilisé dans: enhanced_home_page.dart ligne 488
  static const buttonIconMesRecettes = AppTheme.primary; // Brun riche (uniforme)

  /// 🍫 BOUTON "Préférences" - Contour
  /// 🍫 Utilisé dans: enhanced_home_page.dart ligne 397
  static const buttonBorderPreferences = AppTheme.primary; // Brun riche (uniforme)

  /// 🍫 BOUTON "Préférences" - Icône
  /// 🍫 Utilisé dans: enhanced_home_page.dart ligne 488
  static const buttonIconPreferences = AppTheme.primary; // Brun riche (uniforme)

  // --- APP BAR (En-tête de toutes les pages) ---

  /// 🍫 APP BAR - Gradient début (Blanc pur)
  /// 🍫 Utilisé dans: Toutes les pages AppBar (enhanced_home_page, generateur_ia, etc.)
  static const appBarGradientStart = AppTheme.surface; // Blanc pur #FFFFFF

  /// 🍫 APP BAR - Gradient milieu (Blanc pur)
  /// 🍫 Utilisé dans: Toutes les pages AppBar
  static const appBarGradientMiddle = AppTheme.surface; // Blanc pur #FFFFFF

  /// 🍫 APP BAR - Gradient fin (Blanc pur)
  /// 🍫 Utilisé dans: Toutes les pages AppBar
  static const appBarGradientEnd = AppTheme.surface; // Blanc pur #FFFFFF

  /// 🍫 APP BAR - Texte du titre
  /// 🍫 Utilisé dans: Toutes les pages AppBar
  static const appBarTitleText = Colors.white; // Texte blanc

  /// 🍫 APP BAR - Icônes (menu, retour, etc.)
  /// 🍫 Utilisé dans: Toutes les pages AppBar
  static const appBarIcons = Colors.white; // Icônes blanches

  // ============================================================================
  // COULEURS SECONDAIRES
  // ============================================================================

  /// 🍫 SECONDARY - Le bronze doux (Accents)
  /// 🍫 Utilisé dans: enhanced_home_page.dart ligne 358 (Nutrition), ligne 397 (Préférences), ligne 700 (Épices)
  static const secondary = AppTheme.accent; // Bronze/Cacao #8D6E63

  /// 🍫 SECONDARY LIGHT - Blanc pur (Clair pour hover)
  static const secondaryLight = AppTheme.primaryLight; // Blanc pur #FFFFFF

  // ============================================================================
  // COULEURS TERTIAIRES
  // ============================================================================

  /// 🍫 TERTIARY - Bronze/Cacao (Accents naturels)
  /// 🍫 Utilisé dans: enhanced_home_page.dart ligne 345 (Liste épiceries), ligne 384 (Mes Recettes), ligne 658 (Frigo)
  static const tertiary = AppTheme.accent; // Bronze/Cacao #8D6E63

  /// 🍫 TERTIARY LIGHT - Blanc pur pour accents
  static const tertiaryLight = AppTheme.primaryLight; // Blanc pur

  // Couleurs d'Interface (Thème Clair "CACAO & CRÈME")
  static const background = AppTheme.background; // Blanc crème #FAFAFA - fond principal
  static const surface = AppTheme.surface; // Blanc pur #FFFFFF - surface
  static const surfaceVariant = AppTheme.surfaceVariant; // Gris pierre #F5F5F5 - sidebar
  static const backgroundLight = AppTheme.surface; // Blanc pur - section header

  // Texte (Contraste optimal sur fond clair)
  static const textPrimary = AppTheme.textPrimary; // Brun profond #3E2723 - texte principal
  static const textSecondary = AppTheme.textSecondary; // Gris #757575 - texte secondaire
  static const textHint = AppTheme.textHint; // Brun-gris #A1887F - hints et commentaires
  static const textDark = AppTheme.textDark; // Brun profond - texte actif
  static const textMuted = AppTheme.textMuted; // Gris #9E9E9E - variables

  // ============================================================================
  // COULEURS D'ÉTAT ET ACCENTS
  // ============================================================================

  /// 🍫 ACCENT - Accents généraux (Bronze/Cacao)
  static const accent = AppTheme.accent;

  /// 🍫 ERROR - Rouge mat (pas flash)
  /// 🍫 Utilisé dans: enhanced_home_page.dart ligne 877-882 (icône block)
  static const error = AppTheme.error; // Rouge mat #D32F2F

  /// 🍫 SUCCESS - Vert forêt (naturel)
  static const success = AppTheme.success; // Vert forêt #388E3C

  /// 🍫 INFO - Bleu standard
  static const info = AppTheme.info; // Bleu #1976D2

  /// 🍫 WARNING - Ambre
  /// 🍫 Utilisé dans: enhanced_home_page.dart ligne 371 (Scanner), ligne 679 (Garde-Manger)
  static const warning = AppTheme.warning; // Ambre #FFA000

  /// 🍫 STATUS - Barre de statut
  static const status = AppTheme.surfaceVariant;

  // ============================================================================
  // BORDURES ET CONTOURS
  // ============================================================================

  /// 🍫 OUTLINE - Bordures brunes subtiles
  /// 🍫 Utilisé dans: enhanced_home_page.dart ligne 631 (bordures cartes), lignes 669/690 (séparateurs), lignes 820-823 (boutons)
  static Color get outline => AppTheme.outline; // Brun profond avec opacité 0.2

  /// 🍫 DIVIDER - Séparations brunes subtiles
  static Color get divider => AppTheme.divider; // Brun profond avec opacité 0.1

  /// 🍫 ACTIVE BORDER - Bordures actives (Brun riche)
  static const activeBorder = AppTheme.activeBorder;

  /// 🍫 TAB ACTIVE BORDER - Bordure des onglets actifs
  static const tabActiveBorder = AppTheme.primary; // Brun riche

  // Containers et overlays
  static const primaryContainer = AppTheme.primaryContainer; // Beige pâle - container élégant
  static const secondaryContainer = AppTheme.secondaryContainer; // Gris pierre - container secondaire

  // Sélection
  static Color get selectionBackground => AppTheme.selectionBackground; // Brun riche transparent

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

// ============================================================================
// SYSTÈME DE DIMENSIONS BASÉ SUR LE NOMBRE D'OR (φ ≈ 1.618)
// L'Harmonie Organisée - Toutes les dimensions respectent φ
// ============================================================================
class AppDimensions {
  // Constante du nombre d'or (Phi)
  static const double phi = 1.618033988749895;

  // Base unitaire (unité fondamentale)
  static const double baseUnit = 10.0;

  // Calcul des dimensions selon la séquence de Fibonacci/nombre d'or
  // Séquence : baseUnit → baseUnit*φ → baseUnit*φ² → baseUnit*φ³ → ...

  // ESPACEMENTS (spacing) - Progressions géométriques basées sur φ
  static const double spacingXSmall = 6.0; // ~baseUnit/φ²
  static const double spacingSmall = 10.0; // baseUnit
  static const double spacingMedium = 16.0; // ~baseUnit*φ (16.18)
  static const double spacingLarge = 26.0; // ~baseUnit*φ² (26.18)
  static const double spacingXLarge = 42.0; // ~baseUnit*φ³ (42.36)
  static const double spacingXXLarge = 68.0; // ~baseUnit*φ⁴ (68.54)

  // RAYONS (borderRadius) - Harmonisés avec φ
  static const double radiusSmall = 10.0; // baseUnit
  static const double radiusMedium = 16.0; // ~baseUnit*φ
  static const double radiusLarge = 26.0; // ~baseUnit*φ²
  static const double radiusXLarge = 42.0; // ~baseUnit*φ³

  // TAILLES D'ICÔNES - Basées sur φ
  static const double iconSizeSmall = 16.0; // ~baseUnit*φ
  static const double iconSizeMedium = 26.0; // ~baseUnit*φ²
  static const double iconSizeLarge = 42.0; // ~baseUnit*φ³
  static const double iconSizeXLarge = 68.0; // ~baseUnit*φ⁴

  // TAILLES DE TOUCH TARGET - Respectent l'accessibilité et φ
  static const double minTouchTarget =
      42.0; // ~baseUnit*φ³ (accessible et harmonieux)
  static const double touchTargetMedium = 68.0; // ~baseUnit*φ⁴
  static const double touchTargetLarge = 110.0; // ~baseUnit*φ⁵

  // TAILLES DE POLICE - Basées sur φ (pour harmonie visuelle)
  static const double fontSizeXSmall = 10.0; // baseUnit
  static const double fontSizeSmall = 12.0; // ~baseUnit*1.2
  static const double fontSizeMedium = 14.0; // ~baseUnit*1.4
  static const double fontSizeLarge = 16.0; // ~baseUnit*1.6
  static const double fontSizeXLarge = 20.0; // baseUnit*2
  static const double fontSizeXXLarge = 26.0; // ~baseUnit*φ²
  static const double fontSizeXXXLarge = 42.0; // ~baseUnit*φ³

  // ÉPAISSEURS DE LIGNE - Basées sur φ
  static const double lineWidthThin = 1.0;
  static const double lineWidthMedium = 2.0; // ~1*φ
  static const double lineWidthThick = 3.0; // ~2*φ

  // ÉLEVATIONS (shadows) - Basées sur φ
  static const double elevationNone = 0.0;
  static const double elevationSmall = 2.0; // ~1*φ
  static const double elevationMedium = 4.0; // ~2*φ
  static const double elevationLarge = 8.0; // ~5*φ
  static const double elevationXLarge = 16.0; // ~10*φ

  // DURÉES D'ANIMATION - Basées sur φ (pour fluidité naturelle)
  static const Duration animationDurationFast = Duration(milliseconds: 200);
  static const Duration animationDurationMedium = Duration(milliseconds: 300);
  static const Duration animationDurationSlow = Duration(milliseconds: 500);
  static const Duration animationDurationXSlow = Duration(milliseconds: 800);
}

// ============================================================================
// CLASSE PRINCIPALE DE L'APPLICATION
// ============================================================================
class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
  }

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  bool _isInitialized = false;
  Locale? _currentLocale;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    AppLocalizations.instance.addListener(_onLanguageChanged);
    _initializeApp();
}

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    AppLocalizations.instance.removeListener(_onLanguageChanged);
    super.dispose();
  }

  void _onLanguageChanged() {
    setState(() {
      _currentLocale = Locale(AppLocalizations.instance.currentLanguage);
    });
  }

  Future<void> _initializeApp() async {
    try {
      await dotenv.load(fileName: '.env');
      await AppLocalizations.instance.init();
      await _loadPreferences();
        setState(() {
        _isInitialized = true;
        });
    } catch (e) {
      debugPrint('Erreur lors de l\'initialisation: $e');
        setState(() {
        _isInitialized = true;
        });
      }
    }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    final savedLocale = prefs.getString('app_language');
    if (savedLocale != null) {
      setState(() {
        _currentLocale = Locale(savedLocale);
      });
      AppLocalizations.instance.setLanguage(savedLocale);
    } else {
      setState(() {
        _currentLocale = Locale(AppLocalizations.instance.currentLanguage);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isInitialized) {
      return MaterialApp(
        theme: NewTheme.AppTheme.lightTheme,
        home: Scaffold(
          backgroundColor: NewTheme.AppTheme.backgroundColor,
          body: const Center(
            child: CircularProgressIndicator(),
          ),
        ),
      );
    }

    return MaterialApp(
      title: 'Alimenia',
      debugShowCheckedModeBanner: false,
      locale: _currentLocale,
      supportedLocales: const [
        Locale('fr'),
        Locale('en'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: NewTheme.AppTheme.lightTheme,
      home: const EnhancedHomePage(),
      routes: {
        '/login': (context) => const LoginPage(),
        '/register': (context) => const RegistrationPage(),
        '/home': (context) => const EnhancedHomePage(),
        '/storage': (context) => BaseStoragePage(
          title: 'Inventaire',
          storageKey: 'ingredients',
          itemType: 'ingrédient',
          emptyMessage: 'Aucun ingrédient dans votre inventaire',
                            icon: Icons.inventory_2_rounded,
                          ),
        '/nutrition': (context) => const NutritionDashboard(),
        '/nutrition/add': (context) => AddFoodPage(selectedDate: DateTime.now()),
        '/nutrition/goals': (context) => const NutritionGoalsPage(),
        '/nutrition/history': (context) => const NutritionHistoryPage(),
        '/recipes/generate': (context) => const GenerateurIaPage(),
        '/recipes/saved': (context) => const RecettesEnregistreesPage(),
        '/shopping': (context) => const ShoppingListPage(),
        '/settings': (context) => const SettingsPage(),
      },
                );
              }
}

// ============================================================================
// POINT D'ENTRÉE PRINCIPAL
// ============================================================================
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('Firebase init failed: $e');
  }

  // Configuration pour Windows Desktop (Simulation Cellulaire)
  if (Platform.isWindows) {
    try {
      await windowManager.ensureInitialized();

      const targetSize = Size(526, 850); // Largeur élargie de 1/4 supplémentaire (421 + 105)

      const windowOptions = WindowOptions(
        size: targetSize,
        minimumSize: Size(250, 600),
        center: true,
        backgroundColor: Colors.transparent,
        skipTaskbar: false,
        titleBarStyle: TitleBarStyle.normal,
      );

      windowManager.waitUntilReadyToShow(windowOptions, () async {
        await windowManager.setSize(targetSize);
        await windowManager.center();
        await windowManager.show();
        await windowManager.focus();
      });
    } catch (e) {
      debugPrint('Window manager init failed: $e');
    }
  }

  runApp(const MyApp());
}

