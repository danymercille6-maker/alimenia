// page_guide_widget.dart - Widget réutilisable pour afficher des guides contextuels par page

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../main.dart';
import '../../theme/app_theme.dart'; // Pour AppTheme

/// Enum pour identifier les différentes pages de l'application
enum PageGuideType {
  home,
  inventoryPantry,
  inventoryFridge,
  inventorySpices,
  recipeGenerator,
  savedRecipes,
  nutritionDashboard,
  nutritionAddFood,
  nutritionGoals,
  nutritionHistory,
  shoppingList,
  preferences,
  mealSelection,
  settings,
  excludedIngredients,
}

/// Widget réutilisable pour afficher un guide contextuel
class PageGuideWidget extends StatefulWidget {
  final PageGuideType pageType;
  final Widget child;

  const PageGuideWidget({
    super.key,
    required this.pageType,
    required this.child,
  });

  /// Méthode statique pour afficher un guide depuis n'importe où
  static void showGuide(BuildContext context, PageGuideType pageType) {
    final guideData = PageGuideData.getGuideForPage(pageType);
    if (guideData == null) return;

    HapticFeedback.lightImpact();

    showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.7),
      builder: (context) => _SimplePageGuideDialog(guideData: guideData),
    );
  }

  @override
  State<PageGuideWidget> createState() => _PageGuideWidgetState();
}

class _PageGuideWidgetState extends State<PageGuideWidget>
    with TickerProviderStateMixin {
  late AnimationController _fadeController;
  late AnimationController _slideController;
  late AnimationController _scaleController;
  late AnimationController _pulseController;

  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();

    // Contrôleurs d'animation
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Démarrer les animations
    _fadeController.forward();
    _slideController.forward();
    _scaleController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _slideController.dispose();
    _scaleController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  void _showGuide() {
    final guideData = PageGuideData.getGuideForPage(widget.pageType);
    if (guideData == null) return;

    HapticFeedback.lightImpact();

    showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.7),
      builder: (context) => _PageGuideDialog(
        guideData: guideData,
        fadeController: _fadeController,
        slideController: _slideController,
        scaleController: _scaleController,
        pulseController: _pulseController,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Si le child est un Scaffold, on doit modifier son AppBar pour ajouter le bouton d'aide
    if (widget.child is Scaffold) {
      return _wrapScaffoldWithHelpButton(widget.child as Scaffold);
    }
    
    // Sinon, utiliser un Stack avec bouton flottant
    return Stack(
      children: [
        widget.child,
        SafeArea(
          child: Positioned(
            top: 8,
            right: 8,
            child: _buildHelpButton(),
          ),
        ),
      ],
    );
  }

  Widget _buildHelpButton() {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _showGuide,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: colorScheme.surface,
            shape: BoxShape.circle,
            border: const Border.fromBorderSide(
              BorderSide(color: Colors.black87, width: 1),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 8,
                spreadRadius: 2,
              ),
            ],
          ),
          child: AnimatedBuilder(
            animation: _pulseAnimation,
            builder: (context, child) {
              return Transform.scale(
                scale: _pulseAnimation.value,
                child: Icon(
                  Icons.help_outline_rounded,
                  color: colorScheme.primary,
                  size: 20,
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _wrapScaffoldWithHelpButton(Scaffold scaffold) {
    // Ajouter le bouton d'aide dans les actions de l'AppBar pour éviter le chevauchement
    final appBar = scaffold.appBar;
    
      if (appBar != null && appBar is AppBar) {
      // Leading unique: flèche retour si possible, sinon celui de l'AppBar
      final canPop = Navigator.canPop(context);
      final Widget? customLeading =
          appBar.leading ?? (canPop ? const BackButton() : null);
      
      // Si l'AppBar existe et est de type AppBar, modifier l'AppBar
      return Scaffold(
        key: scaffold.key,
        appBar: AppBar(
          leading: customLeading,
          automaticallyImplyLeading: false,
            title: appBar.title,
            actions: [
              _buildHelpActionButton(),
              ...?appBar.actions,
            ],
            bottom: appBar.bottom,
          elevation: appBar.elevation ?? 0,
          flexibleSpace: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppTheme.primary,
                  AppTheme.primaryDark,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
            centerTitle: appBar.centerTitle,
            titleSpacing: appBar.titleSpacing,
            toolbarHeight: appBar.toolbarHeight,
        ),
      body: scaffold.body,
      floatingActionButton: scaffold.floatingActionButton,
      floatingActionButtonLocation: scaffold.floatingActionButtonLocation,
      drawer: scaffold.drawer,
      endDrawer: scaffold.endDrawer,
      bottomNavigationBar: scaffold.bottomNavigationBar,
      bottomSheet: scaffold.bottomSheet,
      backgroundColor: scaffold.backgroundColor,
      resizeToAvoidBottomInset: scaffold.resizeToAvoidBottomInset,
      extendBody: scaffold.extendBody,
      extendBodyBehindAppBar: scaffold.extendBodyBehindAppBar,
      );
    }
    
    // Si pas d'AppBar ou AppBar personnalisée, utiliser un Stack avec bouton flottant
    return Stack(
      children: [
        scaffold,
        SafeArea(
          child: Positioned(
            top: 8,
            right: 8,
            child: _buildHelpButton(),
          ),
        ),
      ],
    );
  }

  Widget _buildHelpActionButton() {
    return IconButton(
      icon: const Icon(Icons.help_outline_rounded),
      tooltip: 'Guide',
      onPressed: _showGuide,
      splashRadius: 20,
      constraints: const BoxConstraints.tightFor(width: 40, height: 40),
      padding: EdgeInsets.zero,
    );
  }
}

/// Guide complet de l'application en multi-pages (version originale)
class _GuidePageData {
  final IconData icon;
  final String title;
  final String description;
  final Color color;
  final List<String> details;

  _GuidePageData({
    required this.icon,
    required this.title,
    required this.description,
    required this.color,
    required this.details,
  });
}

/// Dialog pour afficher le guide d'une page en multi-pages (version originale restaurée)
class _PageGuideDialog extends StatefulWidget {
  final PageGuideData guideData;
  final AnimationController fadeController;
  final AnimationController slideController;
  final AnimationController scaleController;
  final AnimationController pulseController;

  const _PageGuideDialog({
    required this.guideData,
    required this.fadeController,
    required this.slideController,
    required this.scaleController,
    required this.pulseController,
  });

  @override
  State<_PageGuideDialog> createState() => _PageGuideDialogState();
}

class _PageGuideDialogState extends State<_PageGuideDialog> with TickerProviderStateMixin {
  late PageController _pageController;
  int _currentPage = 0;
  
  late AnimationController _fadeController;
  late AnimationController _slideController;
  late AnimationController _scaleController;
  
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _scaleAnimation;
  
  // Pages complètes du guide (version originale)
  late List<_GuidePageData> _pages;
  
  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    
    // Créer les contrôleurs d'animation locaux
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    
    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    
    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    
    // Configurer les animations
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeIn),
    );
    
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.2),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeOutCubic,
    ));
    
    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.easeOutBack),
    );
    
    // Créer les pages du guide basées sur le type
    _pages = _createGuidePages();
    
    // Démarrer les animations initiales
    _fadeController.forward();
    _slideController.forward();
    _scaleController.forward();
  }
  
  @override
  void dispose() {
    _pageController.dispose();
    _fadeController.dispose();
    _slideController.dispose();
    _scaleController.dispose();
    super.dispose();
  }
  
  // Créer les pages du guide selon le type de page
  List<_GuidePageData> _createGuidePages() {
    switch (widget.guideData.pageType) {
      case PageGuideType.home:
        return [
          _GuidePageData(
            icon: Icons.restaurant_menu_rounded,
            title: 'Bienvenue dans Alimenia !',
            description: 'Votre assistant culinaire intelligent pour gérer vos ingrédients, créer des recettes personnalisées et suivre votre nutrition.',
            color: AppColors.primary,
            details: [
              '📦 Ajoutez vos ingrédients dans les inventaires',
              '🤖 Générateur IA pour créer vos recettes',
              '📊 Suivi nutritionnel et objectifs',
              '🛒 Liste de courses automatique',
            ],
          ),
          _GuidePageData(
            icon: Icons.inventory_2_rounded,
            title: 'Gestion des Inventaires',
            description: 'Organisez vos ingrédients en trois catégories : garde-manger, frigo et épices. Le système apprend automatiquement vos préférences !',
            color: AppColors.info,
            details: [
              '🏠 Garde-manger : produits secs et conserves',
              '🧊 Frigo : produits frais et laitages',
              '🌶️ Épices : herbes, épices, condiments',
              '📷 Scanner de codes-barres rapide',
            ],
          ),
          _GuidePageData(
            icon: Icons.auto_awesome_rounded,
            title: 'Générateur IA de Recettes',
            description: 'Créez des recettes personnalisées selon vos ingrédients disponibles. L\'IA sélectionne intelligemment des combinaisons savoureuses !',
            color: AppColors.warning,
            details: [
              '🎯 Strict / 🆓 Libre / ⚖️ Flexible',
              '⏰ Priorité aux ingrédients proches d\'expiration',
              '🍽️ Respecte vos préférences et exclusions',
              '📤 Partage complet des recettes',
              '💾 Enregistrez vos recettes favorites',
              '🔢 Jusqu\'à 2 recettes par génération',
            ],
          ),
          _GuidePageData(
            icon: Icons.fitness_center_rounded,
            title: 'Suivi Nutritionnel',
            description: 'Enregistrez vos repas et suivez vos apports nutritionnels. Visualisez vos objectifs et votre progression !',
            color: AppColors.success,
            details: [
              '📊 Tableau de bord par nutriment',
              '🎯 Objectifs personnalisés',
              '📅 Historique des repas',
              '🍽️ Ajout de recettes enregistrées',
            ],
          ),
          _GuidePageData(
            icon: Icons.psychology_rounded,
            title: 'Système d\'Apprentissage',
            description: 'L\'application apprend de vos corrections ! Si vous reclassez un ingrédient, elle s\'en souviendra pour la prochaine fois.',
            color: AppColors.primaryDark,
            details: [
              '🧠 Mémoire de vos corrections',
              '🔄 Catégorisation améliorée',
              '📚 Apprentissage continu',
              '✨ Expérience personnalisée',
            ],
          ),
          _GuidePageData(
            icon: Icons.lightbulb_rounded,
            title: 'Astuces et Fonctionnalités',
            description: 'Découvrez toutes les fonctionnalités avancées pour tirer le meilleur parti de l\'application !',
            color: AppColors.accent,
            details: [
              '📷 Scanner de codes-barres',
              '🛒 Liste de courses intelligente',
              '📤 Partage de recettes et listes',
              '📦 Ajout auto des articles achetés',
              '🚫 Ingrédients exclus',
              '⚙️ Paramètres personnalisables',
            ],
          ),
        ];
      default:
        // Pour les autres types de pages, utiliser le guide existant
        return [
          _GuidePageData(
            icon: widget.guideData.icon,
            title: widget.guideData.title,
            description: widget.guideData.description,
            color: widget.guideData.color,
            details: widget.guideData.keyPoints,
          ),
        ];
    }
  }
  
  void _onPageChanged(int index) {
    setState(() {
      _currentPage = index;
    });
    // Réinitialiser et relancer les animations
    _fadeController.reset();
    _slideController.reset();
    _scaleController.reset();
    _fadeController.forward();
    _slideController.forward();
    _scaleController.forward();
    HapticFeedback.selectionClick();
  }
  
  void _nextPage() {
    if (_currentPage < _pages.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      Navigator.of(context).pop();
    }
  }
  
  void _previousPage() {
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(16),
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: Container(
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: BorderRadius.zero,
            border: const Border.fromBorderSide(
              BorderSide(color: Colors.black87, width: 1),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // En-tête avec bouton fermer
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Guide d\'utilisation',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      color: colorScheme.onSurface,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              
              // Indicateurs de pages (dots animés)
              _buildPageIndicators(),
              
              // PageView avec les pages
              Flexible(
                child: SizedBox(
                  height: 450,
                  child: PageView.builder(
                    controller: _pageController,
                    onPageChanged: _onPageChanged,
                    itemCount: _pages.length,
                    itemBuilder: (context, index) {
                      return _buildPage(_pages[index]);
                    },
                  ),
                ),
              ),
              
              // Boutons de navigation
              _buildNavigationButtons(),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildPageIndicators() {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(
          _pages.length,
          (index) => AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: _currentPage == index ? 24 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: _currentPage == index
                  ? colorScheme.primary
                  : AppColors.outline,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
      ),
    );
  }
  
  Widget _buildPage(_GuidePageData pageData) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: _slideAnimation,
                child: SingleChildScrollView(
                  child: Padding(
            padding: const EdgeInsets.all(32),
                      child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Icône animée
                          AnimatedBuilder(
                  animation: widget.pulseController,
                            builder: (context, child) {
                              return Transform.scale(
                      scale: _scaleAnimation.value * widget.pulseController.value,
                                child: Container(
                        width: 120,
                        height: 120,
                                  decoration: BoxDecoration(
                                    color: colorScheme.primary,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                          pageData.icon,
                          size: 60,
                                    color: Colors.white,
                                  ),
                                ),
                              );
                            },
                          ),
                
                const SizedBox(height: 32),
                
                // Titre
                Text(
                  pageData.title,
                  style: textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onSurface,
                  ),
                  textAlign: TextAlign.center,
                ),
                
                const SizedBox(height: 16),
                
                          // Description
                          Text(
                  pageData.description,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurface.withOpacity(0.7),
                    height: 1.5,
                  ),
                            textAlign: TextAlign.center,
                          ),
                
                const SizedBox(height: 32),
                
                // Liste des détails
                ...pageData.details.map((detail) => Padding(
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.check_circle_rounded,
                            color: colorScheme.primary,
                                      size: 24,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                              detail,
                              style: textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurface,
                              ),
                                      ),
                                    ),
                                  ],
                                ),
                              )),
                        ],
                      ),
                    ),
                  ),
                ),
    );
  }
  
  Widget _buildNavigationButtons() {
    return Padding(
                padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Bouton Précédent
          TextButton.icon(
            onPressed: _currentPage > 0 ? _previousPage : null,
            icon: const Icon(Icons.arrow_back_rounded),
            label: const Text('Précédent'),
          ),
          
          // Bouton Suivant / Terminer
          ElevatedButton.icon(
            onPressed: _nextPage,
            icon: Icon(_currentPage < _pages.length - 1
                ? Icons.arrow_forward_rounded
                : Icons.check_rounded),
            label: Text(_currentPage < _pages.length - 1 ? 'Suivant' : 'Terminer'),
          ),
            ],
      ),
    );
  }
}

/// Classe pour stocker les données d'un guide de page
class PageGuideData {
  final IconData icon;
  final String title;
  final String description;
  final Color color;
  final List<String> keyPoints;
  final PageGuideType pageType;

  const PageGuideData({
    required this.icon,
    required this.title,
    required this.description,
    required this.color,
    required this.keyPoints,
    required this.pageType,
  });

  /// Convertit un storageKey en PageGuideType
  static PageGuideType? getPageGuideTypeFromStorageKey(String storageKey) {
    switch (storageKey) {
      case 'ingredients_gardemanger':
        return PageGuideType.inventoryPantry;
      case 'ingredients_frigo':
        return PageGuideType.inventoryFridge;
      case 'epices':
        return PageGuideType.inventorySpices;
      default:
        return null;
    }
  }

  /// Retourne le guide approprié pour une page donnée
  static PageGuideData? getGuideForPage(PageGuideType pageType) {
    switch (pageType) {
      case PageGuideType.home:
        return const PageGuideData(
          icon: Icons.restaurant_menu_rounded,
          title: 'Bienvenue sur Alimenia',
          description:
              'Alimenia est votre assistant culinaire intelligent qui vous aide à gérer vos ingrédients, créer des recettes personnalisées avec l\'IA, suivre votre nutrition et réduire le gaspillage alimentaire.',
          color: AppColors.primary,
          pageType: PageGuideType.home,
          keyPoints: [
            '🍳 Assistant culinaire pour inventaires, recettes et nutrition',
            '📦 Ajoutez vos ingrédients (Garde-manger, Frigo, Épices)',
            '🤖 Générateur IA basé sur vos ingrédients disponibles',
            '🔔 Alertes de péremption pour réduire le gaspillage',
            '📊 Suivi nutritionnel avec objectifs et historique',
            '🛒 Liste de courses automatique depuis vos recettes',
            '⚙️ Paramètres via le menu ⋮ en haut à droite',
          ],
        );

      case PageGuideType.inventoryPantry:
        return const PageGuideData(
          icon: Icons.kitchen_rounded,
          title: 'Garde-manger - Vos Ingrédients Secs',
          description:
              'Gérez vos ingrédients secs, conserves et produits non périssables. Ces ingrédients seront utilisés par le Générateur IA pour créer vos recettes.',
          color: AppColors.info,
          pageType: PageGuideType.inventoryPantry,
          keyPoints: [
            '📦 Ajoutez pâtes, riz, conserves, farine, sucre',
            '📷 Scanner de codes-barres pour ajout rapide',
            '🏷️ Catégorisation automatique + corrections mémorisées',
            '📅 Dates de péremption pour éviter le gaspillage',
            '🤖 Utilisés automatiquement par le Générateur IA',
            '📊 Comptabilisés dans les statistiques d\'accueil',
          ],
        );

      case PageGuideType.inventoryFridge:
        return const PageGuideData(
          icon: Icons.kitchen_rounded,
          title: 'Frigo - Vos Produits Frais',
          description:
              'Gérez vos produits frais, laitages, viandes et légumes. Les produits proches de l\'expiration apparaissent sur la page d\'accueil et peuvent être priorisés dans le Générateur IA.',
          color: AppColors.info,
          pageType: PageGuideType.inventoryFridge,
          keyPoints: [
            '🧊 Ajoutez produits frais, laitages, viandes, légumes',
            '⏰ Alertes pour produits expirant bientôt',
            '🤖 Priorisés par le Générateur IA',
            '🏷️ Organisation par catégories (apprentissage auto)',
            '📅 Calcul automatique des dates de péremption',
            '📷 Scanner de codes-barres pour ajout rapide',
          ],
        );

      case PageGuideType.inventorySpices:
        return const PageGuideData(
          icon: Icons.local_florist_rounded,
          title: 'Épices et Condiments',
          description:
              'Organisez vos épices, herbes et condiments. Ces ingrédients sont automatiquement utilisés par le Générateur IA pour assaisonner vos recettes.',
          color: AppColors.info,
          pageType: PageGuideType.inventorySpices,
          keyPoints: [
            '🌶️ Ajoutez épices, herbes, condiments, sauces',
            '🤖 Utilisés automatiquement pour assaisonner',
            '🏷️ Catégorisation automatique (apprentissage auto)',
            '📅 Suivi des dates de péremption',
            '🔍 Recherche rapide par nom',
            '📷 Scanner de codes-barres pour ajout rapide',
          ],
        );

      case PageGuideType.recipeGenerator:
        return const PageGuideData(
          icon: Icons.auto_awesome_rounded,
          title: 'Générateur IA de Recettes',
          description:
              'Créez des recettes personnalisées en utilisant vos ingrédients des 3 inventaires (Garde-manger, Frigo, Épices). L\'IA priorise les produits proches de l\'expiration et respecte vos préférences.',
          color: AppColors.warning,
          pageType: PageGuideType.recipeGenerator,
          keyPoints: [
            '📦 Utilise vos 3 inventaires automatiquement',
            '⏰ Priorise les produits proches d\'expiration',
            '🎯 Strict / 🆓 Libre / ⚖️ Flexible',
            '🍽️ Respecte préférences et ingrédients exclus',
            '📤 Partage complet des recettes',
            '💾 Enregistrez vos recettes favorites',
            '🔗 Ajout possible au suivi nutritionnel',
            '🔢 Jusqu\'à 2 recettes par génération',
          ],
        );

      case PageGuideType.savedRecipes:
        return const PageGuideData(
          icon: Icons.book_rounded,
          title: 'Recettes Enregistrées',
          description:
              'Vos recettes générées par l\'IA sont sauvegardées ici. Vous pouvez les réutiliser, les ajouter à votre suivi nutritionnel ou les partager.',
          color: AppColors.warning,
          pageType: PageGuideType.savedRecipes,
          keyPoints: [
            '📚 Toutes vos recettes générées par l\'IA',
            '🔍 Recherche par titre ou ingrédient',
            '📤 Partage complet de la recette',
            '🍽️ Ajoutez au suivi nutritionnel',
            '🗑️ Supprimez les recettes inutiles',
            '🔄 Réutilisez vos recettes favorites',
          ],
        );

      case PageGuideType.nutritionDashboard:
        return const PageGuideData(
          icon: Icons.dashboard_rounded,
          title: 'Tableau de Bord Nutritionnel',
          description:
              'Visualisez vos apports nutritionnels basés sur les repas que vous enregistrez. Les recettes générées peuvent être ajoutées ici pour un suivi complet.',
          color: AppColors.success,
          pageType: PageGuideType.nutritionDashboard,
          keyPoints: [
            '📊 Vue d\'ensemble des apports du jour',
            '🍽️ Alimenté par "Ajouter un Repas"',
            '📚 Ajoutez aussi vos recettes enregistrées',
            '🎯 Comparez avec vos objectifs',
            '📈 Graphiques par nutriment',
            '📅 Historique via "Historique Nutritionnel"',
          ],
        );

      case PageGuideType.nutritionAddFood:
        return const PageGuideData(
          icon: Icons.add_circle_rounded,
          title: 'Ajouter un Repas',
          description:
              'Enregistrez vos repas pour alimenter votre tableau de bord nutritionnel. Vous pouvez aussi ajouter vos recettes enregistrées ici.',
          color: AppColors.success,
          pageType: PageGuideType.nutritionAddFood,
          keyPoints: [
            '🍽️ Ajoutez un repas ou une recette enregistrée',
            '🔍 Recherche dans la base alimentaire',
            '⚖️ Ajustez les quantités facilement',
            '📅 Classez par repas de la journée',
            '📊 Met à jour le tableau de bord',
          ],
        );

      case PageGuideType.nutritionGoals:
        return const PageGuideData(
          icon: Icons.flag_rounded,
          title: 'Objectifs Nutritionnels',
          description:
              'Définissez vos objectifs personnalisés pour chaque nutriment. L\'application vous aidera à les atteindre !',
          color: AppColors.success,
          pageType: PageGuideType.nutritionGoals,
          keyPoints: [
            '🎯 Définissez vos objectifs quotidiens',
            '📊 Suivi en temps réel',
            '📈 Visualisez la progression',
            '🔄 Ajustez vos objectifs quand vous voulez',
          ],
        );

      case PageGuideType.nutritionHistory:
        return const PageGuideData(
          icon: Icons.history_rounded,
          title: 'Historique Nutritionnel',
          description:
              'Consultez l\'historique complet de vos repas et de vos apports nutritionnels. Analysez vos habitudes alimentaires.',
          color: AppColors.success,
          pageType: PageGuideType.nutritionHistory,
          keyPoints: [
            '📅 Historique complet des repas',
            '📊 Statistiques par période',
            '🔍 Recherche par date ou repas',
            '📈 Tendances et évolution',
          ],
        );

      case PageGuideType.shoppingList:
        return const PageGuideData(
          icon: Icons.shopping_cart_rounded,
          title: 'Liste de Courses',
          description:
              'Créez vos listes de courses. Les ingrédients manquants du Générateur IA peuvent être ajoutés ici, et après achat, ajoutez-les automatiquement à vos inventaires.',
          color: AppColors.accent,
          pageType: PageGuideType.shoppingList,
          keyPoints: [
            '🛒 Créez des listes manuelles ou via le Générateur IA',
            '✅ Cochez les articles achetés',
            '📦 Ajout automatique à l\'inventaire',
            '👁️ Aperçu du stockage (Frigo/Garde-manger/Épices)',
            '📤 Partage complet de la liste',
            '📅 Dates d\'expiration calculées',
            '📋 Organisation par catégories',
          ],
        );

      case PageGuideType.preferences:
        return const PageGuideData(
          icon: Icons.tune_rounded,
          title: 'Préférences Alimentaires',
          description:
              'Configurez vos préférences pour que le Générateur IA crée des recettes adaptées. Ces paramètres sont utilisés automatiquement lors de la génération.',
          color: AppColors.primaryDark,
          pageType: PageGuideType.preferences,
          keyPoints: [
            '🍽️ Définissez vos préférences alimentaires',
            '🚫 Ingrédients exclus (voir "Ingrédients Exclus")',
            '🌶️ Piquant, temps, nombre de personnes',
            '🤖 Appliqué automatiquement au Générateur IA',
            '⚙️ Complétez dans "Sélection de Régimes"',
            '💾 Sauvegarde automatique',
          ],
        );

      case PageGuideType.mealSelection:
        return const PageGuideData(
          icon: Icons.restaurant_menu_rounded,
          title: 'Sélection de Régimes',
          description:
              'Choisissez vos régimes alimentaires et préférences. Ces choix sont appliqués automatiquement au Générateur IA et au suivi nutritionnel.',
          color: AppColors.primaryDark,
          pageType: PageGuideType.mealSelection,
          keyPoints: [
            '🥗 Sélectionnez vos régimes alimentaires',
            '🚫 Définissez allergies et intolérances',
            '🌶️ Préférences de saveurs et textures',
            '🤖 Appliqué au Générateur IA',
            '📊 Impacte le suivi nutritionnel',
            '💾 Sauvegarde automatique',
          ],
        );

      case PageGuideType.settings:
        return const PageGuideData(
          icon: Icons.settings_rounded,
          title: 'Paramètres',
          description:
              'Personnalisez l\'application selon vos préférences. Configurez la langue et bien plus.',
          color: AppColors.textSecondary,
          pageType: PageGuideType.settings,
          keyPoints: [
            '🌐 Choisissez la langue de l\'application',
            '💾 Gestion des données',
            '🔐 Confidentialité et sécurité',
            'ℹ️ Informations sur l\'application',
            '🔄 Réinitialisation des données',
          ],
        );

      case PageGuideType.excludedIngredients:
        return const PageGuideData(
          icon: Icons.block_rounded,
          title: 'Ingrédients Exclus',
          description:
              'Listez les ingrédients que vous ne souhaitez jamais voir dans vos recettes. Le Générateur IA les évitera systématiquement, même en mode libre.',
          color: AppColors.error,
          pageType: PageGuideType.excludedIngredients,
          keyPoints: [
            '🚫 Ajoutez des ingrédients à exclure',
            '🤖 Toujours respecté par le Générateur IA',
            '⚠️ Les recettes ne contiendront pas ces ingrédients',
            '🔍 Recherche dans la liste',
            '💾 Sauvegarde automatique',
            '🔄 Modifiable à tout moment',
          ],
        );
    }
  }
}

/// Dialog simplifié pour afficher un guide (sans animations)
class _SimplePageGuideDialog extends StatelessWidget {
  final PageGuideData guideData;

  const _SimplePageGuideDialog({required this.guideData});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(16),
      child: Container(
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.zero,
          border: const Border.fromBorderSide(
            BorderSide(color: Colors.black87, width: 1),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // En-tête avec icône
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: colorScheme.primary,
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      guideData.icon,
                      size: 48,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    guideData.title,
                    style: textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            // Contenu
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      guideData.description,
                      style: textTheme.bodyMedium?.copyWith(
                        height: 1.5,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 24),
                    ...guideData.keyPoints.map((point) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              point,
                              style: textTheme.bodySmall?.copyWith(
                                height: 1.4,
                                color: colorScheme.onSurface.withOpacity(0.7),
                              ),
                            ),
                          ),
                        ],
                      ),
                    )),
                  ],
                ),
              ),
            ),
            // Bouton de fermeture
            Padding(
              padding: const EdgeInsets.all(16),
              child: ElevatedButton.icon(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.check_rounded),
                label: const Text('Compris'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
