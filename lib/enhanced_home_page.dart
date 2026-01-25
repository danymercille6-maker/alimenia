// enhanced_home_page.dart - Écran d'accueil amélioré avec animations WOW

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'theme/app_theme.dart'; // Pour AppTheme
import 'pages/nutrition/nutrition_dashboard.dart';
import 'pages/shopping/shopping_list_page.dart';
import 'pages/recipes/recettes_enregistrees_page.dart';
import 'pages/recipes/generateur_ia.dart';
import 'pages/inventory/enhanced_scanner_page.dart';
import 'pages/inventory/base_storage_page.dart';
import 'app_localizations.dart';
import 'settings_page.dart';
import 'pages/nutrition/meal_selection_page.dart';
import 'pages/recipes/excluded_ingredients_page.dart';
import 'pages/guides/page_guide_widget.dart';
import 'services/firestore_service.dart';

class EnhancedHomePage extends StatefulWidget {
  const EnhancedHomePage({super.key});

  @override
  State<EnhancedHomePage> createState() => _EnhancedHomePageState();
}

class _EnhancedHomePageState extends State<EnhancedHomePage>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _slideController;
  late AnimationController _fadeController;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;
  final FirestoreService _firestoreService = FirestoreService();
  static const String _inventoryUserId = 'user_test_1';
  
  // Clé pour forcer la reconstruction du FutureBuilder du nombre d'ingrédients
  int _refreshKey = 0;

  @override
  void initState() {
    super.initState();
    // Écouter les changements de langue
    AppLocalizations.instance.addListener(_onLanguageChanged);
    
    // Animation de pulsation pour les éléments importants
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    
    
    // Animation de slide pour les cartes
    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeOutCubic,
    ));
    
    // Animation de fade
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeIn),
    );
    
    // Démarrer les animations
    _slideController.forward();
    _fadeController.forward();
    
    // Feedback haptique au chargement
    HapticFeedback.lightImpact();
  }

  void _onLanguageChanged() {
    setState(() {});
  }

  @override
  void dispose() {
    AppLocalizations.instance.removeListener(_onLanguageChanged);
    _pulseController.dispose();
    _slideController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.instance;
    final isFrench = loc.isFrench;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textPrimary = colorScheme.onSurface;
    final textSecondary = colorScheme.onSurfaceVariant;
    return PageGuideWidget(
      pageType: PageGuideType.home,
      child: Scaffold(
        backgroundColor: colorScheme.background,
        appBar: AppBar(
          title: Text(AppLocalizations.instance.appTitle.toUpperCase()),
          automaticallyImplyLeading: false,
          elevation: 0,
          backgroundColor: colorScheme.background,
          foregroundColor: colorScheme.onSurface,
          actions: [
            // Menu déroulant (3 lignes) pour paramètres
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert_rounded),
              tooltip: AppLocalizations.instance.settings,
              color: colorScheme.surface,
              onSelected: (value) async {
                if (value == 'settings') {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const SettingsPage(),
                    ),
                  );
                  if (result == true) {
                    // Recharger la page si la langue a changé
                    setState(() {});
                  }
                }
              },
              itemBuilder: (BuildContext context) => [
                PopupMenuItem<String>(
                  value: 'settings',
                  child: Row(
                    children: [
                      Icon(Icons.settings_rounded,
                          size: 20, color: colorScheme.onSurface),
                      const SizedBox(width: 12),
                      Text(
                        AppLocalizations.instance.settings,
                        style: TextStyle(color: colorScheme.onSurface),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
        body: Container(
          color: colorScheme.background,
          child: SafeArea(
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 20,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Titre principal
                        Text(
                          loc.welcome.toUpperCase(),
                          style: TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.w900,
                            color: textPrimary,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Divider(
                          thickness: 5,
                          color: Colors.black,
                          height: 1,
                        ),
                        const SizedBox(height: 24),

                        // Métadonnées
                        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                          key: ValueKey('ingredients_count_$_refreshKey'),
                          stream: _firestoreService
                              .getInventoryStream(_inventoryUserId),
                          builder: (context, snapshot) {
                            final docs = snapshot.data?.docs ?? [];
                            if (docs.isNotEmpty) {
                              final totalCount = docs.length;
                              return Text(
                                (isFrench
                                        ? 'INGRÉDIENTS DISPONIBLES'
                                        : 'INGREDIENTS AVAILABLE') +
                                    ': $totalCount',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: textSecondary,
                                  letterSpacing: 1.2,
                                ),
                              );
                            }
                            return FutureBuilder<Map<String, int>>(
                              future: _getLocalInventoryCounts(),
                              builder: (context, localSnapshot) {
                                final totalCount =
                                    localSnapshot.data?['total'] ?? 0;
                                return Text(
                                  (isFrench
                                          ? 'INGRÉDIENTS DISPONIBLES'
                                          : 'INGREDIENTS AVAILABLE') +
                                      ': $totalCount',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: textSecondary,
                                    letterSpacing: 1.2,
                                  ),
                                );
                              },
                            );
                          },
                        ),
                        const SizedBox(height: 32),
                        
                        // Section Tableau de bord
                        Text(
                          isFrench ? 'TABLEAU DE BORD' : 'DASHBOARD',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: textPrimary,
                            letterSpacing: 1.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Divider(
                          thickness: 5,
                          color: Colors.black,
                          height: 1,
                        ),
                        const SizedBox(height: 20),
                        
                        // Grille d'actions principales
                        _buildActionGrid(context),
                        
                        const SizedBox(height: 32),
                        
                        // Section Inventaires
                        _buildInventorySection(),
                        
                        const SizedBox(height: 32),
                        
                        // Section ingrédients exclus
                        _buildExcludedIngredientsSection(context),
                        
                        // Espace en bas
                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }


  Widget _buildActionGrid(BuildContext context) {
    final isFrench = AppLocalizations.instance.isFrench;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textPrimary = colorScheme.onSurface;
    final textSecondary = colorScheme.onSurfaceVariant;
    return GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: 1.1,
          children: [
            // Carte Génération de recette - Style suisse
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const GenerateurIaPage(),
                    ),
                  );
                },
                child: Container(
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: Colors.black,
                      width: 2,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          isFrench ? 'GÉNÉRATION' : 'RECIPE',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: textPrimary,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isFrench ? 'DE RECETTE' : 'GENERATOR',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: textPrimary,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          isFrench ? 'IA CHEF' : 'AI CHEF',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.normal,
                            color: textSecondary,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            _buildSwissActionCard(
              context,
              isFrench ? 'LISTE' : 'SHOPPING',
              isFrench ? 'ÉPICERIES' : 'LIST',
              isFrench ? 'COURSES' : 'GROCERIES',
              () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ShoppingListPage(),
                ),
              ),
            ),
            _buildSwissActionCard(
              context,
              isFrench ? 'NUTRITION' : 'NUTRITION',
              '',
              isFrench ? 'SUIVI COMPLET' : 'FULL TRACKING',
              () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const NutritionDashboard(),
                ),
              ),
            ),
            _buildSwissActionCard(
              context,
              isFrench ? 'SCANNER' : 'SCANNER',
              '',
              isFrench ? 'AJOUT RAPIDE' : 'QUICK ADD',
              () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const EnhancedScannerPage(),
                ),
              ),
            ),
            _buildSwissActionCard(
              context,
              isFrench ? 'MES' : 'MY',
              isFrench ? 'RECETTES' : 'RECIPES',
              isFrench ? 'FAVORIS' : 'FAVORITES',
              () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const RecettesEnregistreesPage(),
                ),
              ),
            ),
            _buildSwissActionCard(
              context,
              isFrench ? 'PRÉFÉRENCES' : 'PREFERENCES',
              '',
              isFrench ? 'MON RÉGIME' : 'MY DIET',
              () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const FoodPreferencesPage(),
                ),
              ),
            ),
          ],
        );
  }
  
  Widget _buildSwissActionCard(
    BuildContext context,
    String title1,
    String title2,
    String subtitle,
    VoidCallback onTap,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textPrimary = colorScheme.onSurface;
    final textSecondary = colorScheme.onSurfaceVariant;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(
              color: Colors.black,
              width: 2,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (title1.isNotEmpty)
                  Text(
                    title1,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: textPrimary,
                      letterSpacing: 1.2,
                    ),
                  ),
                if (title2.isNotEmpty) ...[
                  if (title1.isNotEmpty) const SizedBox(height: 2),
                  Text(
                    title2,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: textPrimary,
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
                if (subtitle.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.normal,
                      color: textSecondary,
                      letterSpacing: 0.8,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }



  Widget _buildInventorySection() {
    final isFrench = AppLocalizations.instance.isFrench;
    final colorScheme = Theme.of(context).colorScheme;
    final textPrimary = colorScheme.onSurface;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isFrench ? 'MES INVENTAIRES' : 'MY INVENTORIES',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: textPrimary,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 4),
        const Divider(
          thickness: 5,
          color: Colors.black,
          height: 1,
        ),
        const SizedBox(height: 20),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          key: ValueKey('inventory_section_$_refreshKey'),
          stream: _firestoreService.getInventoryStream(_inventoryUserId),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: CircularProgressIndicator(),
                ),
              );
            }

            final docs = snapshot.data?.docs ?? [];
            if (docs.isEmpty) {
              return FutureBuilder<Map<String, int>>(
                future: _getLocalInventoryCounts(),
                builder: (context, localSnapshot) {
                  final counts = localSnapshot.data ?? const {};
                  final frigoCount = counts['frigo'] ?? 0;
                  final gardeMangerCount = counts['garde'] ?? 0;
                  final epicesCount = counts['epices'] ?? 0;
                  return _buildInventoryCountsContainer(
                    context,
                    isFrench,
                    frigoCount,
                    gardeMangerCount,
                    epicesCount,
                  );
                },
              );
            }

            int countForStorage(String storageKey) {
              return docs.where((doc) {
                final data = doc.data();
                final docStorage = data['storageKey'] as String?;
                return docStorage == null || docStorage == storageKey;
              }).length;
            }

            final frigoCount = countForStorage('ingredients_frigo');
            final gardeMangerCount = countForStorage('ingredients_gardemanger');
            final epicesCount = countForStorage('ingredients_epices');

            return _buildInventoryCountsContainer(
              context,
              isFrench,
              frigoCount,
              gardeMangerCount,
              epicesCount,
            );
          },
        ),
      ],
    );
  }

  Widget _buildInventoryCountsContainer(
    BuildContext context,
    bool isFrench,
    int frigoCount,
    int gardeMangerCount,
    int epicesCount,
  ) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(
          color: Colors.black,
          width: 2,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildInventoryItem(
              context,
              isFrench ? 'Frigo' : 'Fridge',
              Icons.kitchen_rounded,
              AppTheme.chicAccent,
              frigoCount,
              'ingredients_frigo',
            ),
            const Divider(
              thickness: 2,
              color: Colors.black,
              height: 1,
            ),
            _buildInventoryItem(
              context,
              isFrench ? 'Garde-Manger' : 'Pantry',
              Icons.inventory_2_rounded,
              AppTheme.chicAccent,
              gardeMangerCount,
              'ingredients_gardemanger',
            ),
            const Divider(
              thickness: 2,
              color: Colors.black,
              height: 1,
            ),
            _buildInventoryItem(
              context,
              isFrench ? 'Épices' : 'Spices',
              Icons.grass_rounded,
              AppTheme.chicAccent,
              epicesCount,
              'ingredients_epices',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInventoryItem(
    BuildContext context,
    String title,
    IconData icon,
    Color color,
    int count,
    String storageKey,
  ) {
    final isFrench = AppLocalizations.instance.isFrench;
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => BaseStoragePage(
                title: title,
                storageKey: storageKey,
                itemType: title == (isFrench ? 'Épices' : 'Spices')
                    ? (isFrench ? 'épice' : 'spice')
                    : (isFrench ? 'ingrédient' : 'ingredient'),
                emptyMessage: isFrench
                    ? 'Votre $title est vide.'
                    : 'Your $title is empty.',
                icon: icon,
              ),
            ),
          ).then((_) {
            setState(() {
              _refreshKey++;
            });
          });
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title.toUpperCase(),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isFrench
                          ? '$count ARTICLE${count > 1 ? 'S' : ''}'
                          : '$count ITEM${count > 1 ? 'S' : ''}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.normal,
                        color: colorScheme.onSurfaceVariant,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<Map<String, int>> _getLocalInventoryCounts() async {
    final prefs = await SharedPreferences.getInstance();
    final frigo = prefs.getStringList('ingredients_frigo')?.length ?? 0;
    final garde = prefs.getStringList('ingredients_gardemanger')?.length ?? 0;
    final epices = (prefs.getStringList('ingredients_epices')?.length ?? 0) +
        (prefs.getStringList('epices')?.length ?? 0);
    return {
      'frigo': frigo,
      'garde': garde,
      'epices': epices,
      'total': frigo + garde + epices,
    };
  }

  Widget _buildExcludedIngredientsSection(BuildContext context) {
    final isFrench = AppLocalizations.instance.isFrench;
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isFrench ? 'INGRÉDIENTS EXCLUS' : 'EXCLUDED INGREDIENTS',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 4),
        const Divider(
          thickness: 5,
          color: Colors.black,
          height: 1,
        ),
        const SizedBox(height: 16),
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ExcludedIngredientsPage(),
                ),
              );
            },
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(
                  color: Colors.black,
                  width: 2,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: FutureBuilder<List<String>>(
                  future: _getExcludedIngredients(),
                  builder: (context, snapshot) {
                    final excluded = snapshot.data ?? [];
                    return Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isFrench
                                    ? 'INGRÉDIENTS EXCLUS'
                                    : 'EXCLUDED INGREDIENTS',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.onSurface,
                                  letterSpacing: 1.0,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                excluded.isEmpty
                                    ? (isFrench
                                        ? 'AUCUN INGRÉDIENT EXCLU'
                                        : 'NO EXCLUDED INGREDIENTS')
                                    : (isFrench
                                        ? '${excluded.length} INGRÉDIENT${excluded.length > 1 ? 'S' : ''} EXCLU${excluded.length > 1 ? 'S' : ''}'
                                        : '${excluded.length} EXCLUDED ITEM${excluded.length > 1 ? 'S' : ''}'),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: colorScheme.onSurfaceVariant,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<List<String>> _getExcludedIngredients() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getStringList('excluded_ingredients') ?? [];
    } catch (e) {
      return [];
    }
  }
}

// ═══════════════════════════════════════════════════════════════
// DIALOGUE DE CONFIGURATION POUR LA GÉNÉRATION DE RECETTES
// ═══════════════════════════════════════════════════════════════
class _RecipeGenerationConfigDialog extends StatefulWidget {
  @override
  State<_RecipeGenerationConfigDialog> createState() => _RecipeGenerationConfigDialogState();
}

class _RecipeGenerationConfigDialogState extends State<_RecipeGenerationConfigDialog> {
  int _numberOfPeople = 2;
  int _numberOfDays = 1;
  Map<String, bool> _selectedMeals = {
    'dejeuner': false,
    'diner': false,
    'souper': false,
  };

  @override
  void initState() {
    super.initState();
    _loadSavedSettings();
  }

  Future<void> _loadSavedSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _numberOfPeople = prefs.getInt('recipe_persons_count') ?? 2;
      _numberOfDays = prefs.getInt('recipe_days_count') ?? 1;
      
      // Charger les repas sélectionnés
      final savedMeals = prefs.getStringList('selected_meals') ?? [];
      _selectedMeals = {
        'dejeuner': savedMeals.contains('dejeuner'),
        'diner': savedMeals.contains('diner'),
        'souper': savedMeals.contains('souper'),
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isFrench = AppLocalizations.instance.isFrench;

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 500, maxHeight: 600),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // En-tête
            Row(
              children: [
                Icon(
                  Icons.settings_rounded,
                  color: AppTheme.chicAccent,
                  size: 28,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    isFrench
                        ? 'Configuration de génération'
                        : 'Generation Settings',
                    style: textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Contenu scrollable
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Nombre de personnes
                    Text(
                      isFrench ? 'Nombre de personnes' : 'Number of people',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.remove_circle_outline),
                          onPressed: _numberOfPeople > 1
                              ? () => setState(() => _numberOfPeople--)
                              : null,
                        ),
                        Expanded(
                          child: Text(
                            isFrench
                                ? '$_numberOfPeople personne${_numberOfPeople > 1 ? 's' : ''}'
                                : '$_numberOfPeople person${_numberOfPeople > 1 ? 's' : ''}',
                            textAlign: TextAlign.center,
                            style: textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: AppTheme.chicAccent,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.add_circle_outline),
                          onPressed: _numberOfPeople < 8
                              ? () => setState(() => _numberOfPeople++)
                              : null,
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // 2. Nombre de jours (Slider)
                    Text(
                      isFrench ? 'Nombre de jours' : 'Number of days',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Text('1'),
                        Expanded(
                          child: Slider(
                            value: _numberOfDays.toDouble(),
                            min: 1,
                            max: 7,
                            divisions: 6,
                            label: isFrench
                                ? '$_numberOfDays jour${_numberOfDays > 1 ? 's' : ''}'
                                : '$_numberOfDays day${_numberOfDays > 1 ? 's' : ''}',
                            activeColor: AppTheme.chicAccent,
                            onChanged: (value) {
                              setState(() {
                                _numberOfDays = value.round();
                              });
                            },
                          ),
                        ),
                        const Text('7'),
                      ],
                    ),
                    Text(
                      isFrench
                          ? '$_numberOfDays jour${_numberOfDays > 1 ? 's' : ''}'
                          : '$_numberOfDays day${_numberOfDays > 1 ? 's' : ''}',
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppTheme.chicAccent,
                        fontWeight: FontWeight.w600,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),

                    // 3. Types de repas (Checkboxes)
                    Text(
                      isFrench ? 'Types de repas' : 'Meal types',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildMealCheckbox(
                      context,
                      'dejeuner',
                      isFrench ? 'Déjeuner' : 'Breakfast',
                      Icons.free_breakfast_rounded,
                      Colors.orange,
                    ),
                    const SizedBox(height: 8),
                    _buildMealCheckbox(
                      context,
                      'diner',
                      isFrench ? 'Dîner' : 'Lunch',
                      Icons.lunch_dining_rounded,
                      Colors.blue,
                    ),
                    const SizedBox(height: 8),
                    _buildMealCheckbox(
                      context,
                      'souper',
                      isFrench ? 'Souper' : 'Dinner',
                      Icons.dinner_dining_rounded,
                      Colors.purple,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Boutons d'action
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(isFrench ? 'Annuler' : 'Cancel'),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: _validateAndClose,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    foregroundColor: Theme.of(context).colorScheme.onPrimary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                  ),
                  child: Text(isFrench ? 'Valider' : 'Save'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMealCheckbox(
    BuildContext context,
    String mealId,
    String mealName,
    IconData icon,
    Color color,
  ) {
    final isSelected = _selectedMeals[mealId] ?? false;
    final colorScheme = Theme.of(context).colorScheme;

    return InkWell(
      onTap: () {
        setState(() {
          _selectedMeals[mealId] = !isSelected;
        });
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withOpacity(0.1)
              : colorScheme.surfaceVariant,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? color : Colors.transparent,
            width: 2,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isSelected ? color : color.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                icon,
                color: isSelected
                    ? Theme.of(context).colorScheme.onPrimary
                    : color,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                mealName,
                style: TextStyle(
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                  color: colorScheme.onSurface,
                ),
              ),
            ),
            Checkbox(
              value: isSelected,
              onChanged: (value) {
                setState(() {
                  _selectedMeals[mealId] = value ?? false;
                });
              },
              activeColor: color,
            ),
          ],
        ),
      ),
    );
  }

  void _validateAndClose() {
    // Vérifier qu'au moins un repas est sélectionné
    final hasSelectedMeal = _selectedMeals.values.any((selected) => selected);
    
    if (!hasSelectedMeal) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez sélectionner au moins un type de repas.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // Retourner les paramètres sélectionnés
    final selectedMealsList = _selectedMeals.entries
        .where((entry) => entry.value)
        .map((entry) => entry.key)
        .toList();

    Navigator.of(context).pop({
      'numberOfPeople': _numberOfPeople,
      'numberOfDays': _numberOfDays,
      'selectedMeals': selectedMealsList,
    });
  }
}


