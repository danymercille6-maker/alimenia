// app_guide_page.dart - Guide animé interactif du fonctionnement de l'application

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../main.dart';

class AppGuidePage extends StatefulWidget {
  const AppGuidePage({super.key});

  @override
  State<AppGuidePage> createState() => _AppGuidePageState();
}

class _AppGuidePageState extends State<AppGuidePage>
    with TickerProviderStateMixin {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  
  late AnimationController _fadeController;
  late AnimationController _slideController;
  late AnimationController _scaleController;
  late AnimationController _pulseController;
  
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<double> _pulseAnimation;

  final List<GuidePageData> _pages = [
    GuidePageData(
      icon: Icons.restaurant_menu_rounded,
      title: 'Bienvenue dans Alimenia !',
      description:
          'Votre assistant culinaire intelligent pour gérer vos ingrédients, créer des recettes personnalisées et suivre votre nutrition.',
      color: AppColors.primary,
      details: [
        '📱 Interface intuitive et moderne',
        '🤖 IA pour des recettes créatives',
        '📊 Suivi nutritionnel complet',
        '📦 Gestion intelligente des inventaires',
      ],
    ),
    GuidePageData(
      icon: Icons.inventory_2_rounded,
      title: 'Gestion des Inventaires',
      description:
          'Organisez vos ingrédients en trois catégories : garde-manger, frigo et épices. Le système apprend automatiquement vos préférences !',
      color: AppColors.primary,
      details: [
        '🏠 Garde-manger : pâtes, riz, conserves...',
        '🧊 Frigo : produits frais, laitages, viandes...',
        '🌶️ Épices : herbes, épices, condiments...',
        '✨ Catégorisation automatique intelligente',
      ],
    ),
    GuidePageData(
      icon: Icons.auto_awesome_rounded,
      title: 'Générateur IA de Recettes',
      description:
          'Créez des recettes personnalisées selon vos ingrédients disponibles. L\'IA sélectionne intelligemment des combinaisons savoureuses !',
      color: AppColors.primary,
      details: [
        '🎯 Mode strict : utilise uniquement vos ingrédients',
        '🆓 Mode libre : l\'IA choisit créativement',
        '⚖️ Mode flexible : équilibre entre les deux',
        '🍽️ Adapté à vos régimes et préférences',
        '📤 Partagez vos recettes complètes (titre, ingrédients, instructions)',
        '🔢 Générez jusqu\'à 2 recettes à la fois',
        '📋 Bouton de partage à côté de chaque titre de recette',
      ],
    ),
    GuidePageData(
      icon: Icons.fitness_center_rounded,
      title: 'Suivi Nutritionnel',
      description:
          'Enregistrez vos repas et suivez vos apports nutritionnels. Visualisez vos objectifs et votre progression !',
      color: AppColors.primary,
      details: [
        '📈 Tableau de bord nutritionnel',
        '🎯 Objectifs personnalisés',
        '📅 Historique des repas',
        '📊 Analyse détaillée des nutriments',
      ],
    ),
    GuidePageData(
      icon: Icons.psychology_rounded,
      title: 'Système d\'Apprentissage',
      description:
          'L\'application apprend de vos corrections ! Si vous reclassez un ingrédient, elle s\'en souviendra pour la prochaine fois.',
      color: AppColors.primary,
      details: [
        '🧠 Mémoire des catégories manuelles',
        '🔄 Détection automatique améliorée',
        '📚 Apprentissage continu',
        '✨ Expérience personnalisée',
      ],
    ),
    GuidePageData(
      icon: Icons.lightbulb_rounded,
      title: 'Astuces et Fonctionnalités',
      description:
          'Découvrez toutes les fonctionnalités avancées pour tirer le meilleur parti de l\'application !',
      color: AppColors.primary,
      details: [
        '📷 Scanner de codes-barres',
        '🛒 Liste de courses intelligente',
        '📤 Partagez recettes et listes d\'épicerie (contenu complet)',
        '📦 Ajoutez automatiquement les articles achetés à l\'inventaire',
        '🚫 Gestion des ingrédients exclus',
        '⚙️ Paramètres personnalisables',
      ],
    ),
  ];

  @override
  void initState() {
    super.initState();
    
    // Contrôleur d'animation fade
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    
    // Contrôleur d'animation slide
    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    
    // Contrôleur d'animation scale
    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    
    // Contrôleur d'animation pulse (pour l'icône)
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    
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
    
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    
    // Démarrer les animations initiales
    _fadeController.forward();
    _slideController.forward();
    _scaleController.forward();
    
    // Feedback haptique
    HapticFeedback.lightImpact();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _fadeController.dispose();
    _slideController.dispose();
    _scaleController.dispose();
    _pulseController.dispose();
    super.dispose();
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

    return Scaffold(
      backgroundColor: colorScheme.background,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Container(
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colorScheme.surface,
              borderRadius: BorderRadius.zero,
              border: const Border.fromBorderSide(
                BorderSide(color: Colors.black87, width: 1),
              ),
            ),
            child: Column(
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
                
                // Indicateurs de pages (dots)
                _buildPageIndicators(),
                
                // PageView avec les pages
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    onPageChanged: _onPageChanged,
                    itemCount: _pages.length,
                    itemBuilder: (context, index) {
                      return _buildPage(_pages[index]);
                    },
                  ),
                ),
                
                // Boutons de navigation
                _buildNavigationButtons(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPageIndicators() {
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
                  ? AppColors.primary
                  : AppColors.outline,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPage(GuidePageData pageData) {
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
                animation: _pulseAnimation,
                builder: (context, child) {
                  return Transform.scale(
                    scale: _scaleAnimation.value * _pulseAnimation.value,
                    child: Container(
                      width: 120,
                      height: 120,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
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
                          color: AppColors.primary,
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
            label:
                Text(_currentPage < _pages.length - 1 ? 'Suivant' : 'Terminer'),
          ),
        ],
      ),
    );
  }
}

class GuidePageData {
  final IconData icon;
  final String title;
  final String description;
  final Color color;
  final List<String> details;

  GuidePageData({
    required this.icon,
    required this.title,
    required this.description,
    required this.color,
    required this.details,
  });
}

