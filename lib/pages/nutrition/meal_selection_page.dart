// food_preferences_page.dart - Gestion des préférences alimentaires multipages

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../app_localizations.dart';
import '../guides/page_guide_widget.dart';

// --- 1. MODÈLES DE DONNÉES ---

// Modèle pour les types de repas (avec couleur)
class MealType {
  final String id;
  final String name;
  final IconData icon;
  final String description;
  final Color color;

  MealType({
    required this.id,
    required this.name,
    required this.icon,
    required this.description,
    required this.color,
  });
}

// Widget personnalisé pour l'icône Flexitarien (viande + brocoli en équilibre yin-yang)
class FlexitarianIcon extends StatelessWidget {
  final Color color;
  final double size;

  const FlexitarianIcon({
    super.key,
    required this.color,
    this.size = 28,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _FlexitarianIconPainter(color: color),
    );
  }
}

class _FlexitarianIconPainter extends CustomPainter {
  final Color color;

  _FlexitarianIconPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // === VIANDE (côté gauche - rouge) ===
    paint.color = Colors.red.shade700;
    
    // Forme yin-yang : moitié gauche (viande)
    final meatPath = Path();
    // Arc principal (cercle extérieur, moitié gauche)
    meatPath.addArc(
      Rect.fromCircle(center: center, radius: radius),
      math.pi / 2, // Commence en haut (90°)
      math.pi, // 180 degrés vers le bas
    );
    
    // Courbe S interne (vers le bas à droite)
    meatPath.cubicTo(
      center.dx, center.dy + radius * 0.15,
      center.dx + radius * 0.2, center.dy + radius * 0.25,
      center.dx + radius * 0.4, center.dy + radius * 0.4,
    );
    
    // Petit cercle interne (partie du brocoli dans la viande - en haut)
    meatPath.arcTo(
      Rect.fromCircle(
        center: Offset(center.dx, center.dy - radius * 0.4),
        radius: radius * 0.4,
      ),
      -math.pi / 2,
      math.pi * 2,
      false,
    );
    
    meatPath.close();
    canvas.drawPath(meatPath, paint);

    // Détail de la viande (zone claire pour os/gras - en haut à gauche)
    paint.color = Colors.pink.shade100;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx - radius * 0.3, center.dy - radius * 0.2),
        width: radius * 0.35,
        height: radius * 0.3,
      ),
      paint,
    );

    // === BROCOLI (côté droit - vert) ===
    paint.color = Colors.green.shade600;
    
    // Forme yin-yang : moitié droite (brocoli)
    final broccoliPath = Path();
    // Arc principal (cercle extérieur, moitié droite)
    broccoliPath.addArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2, // Commence en bas (-90°)
      math.pi, // 180 degrés vers le haut
    );
    
    // Courbe S interne (vers le haut à gauche)
    broccoliPath.cubicTo(
      center.dx, center.dy - radius * 0.15,
      center.dx - radius * 0.2, center.dy - radius * 0.25,
      center.dx - radius * 0.4, center.dy - radius * 0.4,
    );
    
    // Petit cercle interne (partie de la viande dans le brocoli - en bas)
    broccoliPath.arcTo(
      Rect.fromCircle(
        center: Offset(center.dx, center.dy + radius * 0.4),
        radius: radius * 0.4,
      ),
      math.pi / 2,
      math.pi * 2,
      false,
    );
    
    broccoliPath.close();
    canvas.drawPath(broccoliPath, paint);

    // Détails du brocoli (bosses arrondies caractéristiques - bien visibles)
    paint.color = Colors.green.shade700;
    // Rangée supérieure
    canvas.drawCircle(
      Offset(center.dx + radius * 0.6, center.dy - radius * 0.4),
      radius * 0.14,
      paint,
    );
    canvas.drawCircle(
      Offset(center.dx + radius * 0.75, center.dy - radius * 0.15),
      radius * 0.14,
      paint,
    );
    // Rangée centrale
    canvas.drawCircle(
      Offset(center.dx + radius * 0.8, center.dy + radius * 0.1),
      radius * 0.14,
      paint,
    );
    // Rangée inférieure
    canvas.drawCircle(
      Offset(center.dx + radius * 0.7, center.dy + radius * 0.3),
      radius * 0.14,
      paint,
    );
    canvas.drawCircle(
      Offset(center.dx + radius * 0.5, center.dy + radius * 0.4),
      radius * 0.14,
      paint,
    );
    
    // Tige du brocoli (épaisse et visible, vers le haut)
    paint.color = Colors.green.shade800;
    paint.strokeWidth = radius * 0.13;
    paint.style = PaintingStyle.stroke;
    paint.strokeCap = StrokeCap.round;
    paint.strokeJoin = StrokeJoin.round;
    final stemPath = Path();
    stemPath.moveTo(center.dx + radius * 0.48, center.dy + radius * 0.42);
    stemPath.quadraticBezierTo(
      center.dx + radius * 0.52,
      center.dy + radius * 0.52,
      center.dx + radius * 0.42,
      center.dy + radius * 0.62,
    );
    canvas.drawPath(stemPath, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// Modèle pour les autres préférences (Protéines, Lipides, Diètes, Complexité)
class PreferenceOption {
  final String id;
  final String name;
  final IconData? icon; // Icône optionnelle
  final Widget? customIcon; // Widget personnalisé optionnel
  final Color? color; // Couleur optionnelle pour les icônes
  final List<DoshaOption>? doshas; // Ajout pour gérer les sous-options

  PreferenceOption({
    required this.id,
    required this.name,
    this.icon,
    this.customIcon,
    this.color,
    this.doshas,
  }) : assert(icon != null || customIcon != null, 'Either icon or customIcon must be provided');
}

// Modèle spécifique pour les Doshas Ayurvédiques
class DoshaOption {
  final String id;
  final String name;
  final String description;

  DoshaOption(
      {required this.id, required this.name, required this.description});
}

// --- 2. DONNÉES SPÉCIFIQUES POUR LES ONGLES ---

final List<PreferenceOption> proteinOptions = [
  PreferenceOption(
      id: 'poulet', name: 'Poulet/Volaille', icon: Icons.lunch_dining_rounded),
  PreferenceOption(
      id: 'boeuf', name: 'Bœuf/Viande rouge', icon: Icons.ramen_dining_rounded),
  PreferenceOption(
      id: 'poisson',
      name: 'Poisson/Fruits de mer',
      icon: Icons.set_meal_rounded),
  PreferenceOption(id: 'oeufs', name: 'Œufs', icon: Icons.egg_rounded),
  PreferenceOption(id: 'tofu', name: 'Tofu/Soja', icon: Icons.eco_rounded),
  PreferenceOption(
      id: 'legumineuses',
      name: 'Légumineuses (lentilles, pois)',
      icon: Icons.energy_savings_leaf_rounded),
];

final List<PreferenceOption> fatOptions = [
  PreferenceOption(
      id: 'olive',
      name: 'Huile d\'Olive (Privilégier)',
      icon: Icons.opacity_rounded),
  PreferenceOption(
      id: 'avocat',
      name: 'Avocat/Noix (Bonnes graisses)',
      icon: Icons.filter_vintage_rounded),
  PreferenceOption(
      id: 'beurre',
      name: 'Beurre/Crème (Modération)',
      icon: Icons.bakery_dining_rounded),
  PreferenceOption(
      id: 'sature',
      name: 'Graisses Saturées (Modération)',
      icon: Icons.sentiment_neutral_rounded),
  PreferenceOption(
      id: 'fritures',
      name: 'Fritures/Graisses Trans (Éviter)',
      icon: Icons.warning_rounded),
];

// Options de Dosha Ayurvédique
final List<DoshaOption> doshas = [
  DoshaOption(
      id: 'vata',
      name: 'Vata',
      description: 'Nécessite des aliments chauds et hydratants'),
  DoshaOption(
      id: 'pitta',
      name: 'Pitta',
      description: 'Nécessite des aliments rafraîchissants et non épicés'),
  DoshaOption(
      id: 'kapha',
      name: 'Kapha',
      description: 'Nécessite des aliments légers et stimulants'),
];

final List<PreferenceOption> dietOptions = [
  PreferenceOption(
      id: 'standard',
      name: 'Standard (aucune restriction)',
      icon: Icons.restaurant_menu_rounded,
      color: Colors.grey.shade600),
  PreferenceOption(
      id: 'flexitarian',
      name: 'Flexitarien',
      customIcon: const FlexitarianIcon(color: Colors.green, size: 28),
      color: Colors.green.shade600),
  PreferenceOption(
      id: 'vegetarien',
      name: 'Végétarien (pas de viande/poisson)',
      icon: Icons.eco_rounded,
      color: Colors.lightGreen.shade600),
  PreferenceOption(
      id: 'vegan',
      name: 'Végane (aucun produit animal)',
      icon: Icons.energy_savings_leaf_rounded,
      color: Colors.teal.shade600),
  PreferenceOption(
      id: 'mediterranean',
      name: 'Méditerranéen',
      icon: Icons.wb_sunny_rounded,
      color: Colors.deepOrange.shade600),
  PreferenceOption(
      id: 'keto',
      name: 'Cétogène (Kéto)',
      icon: Icons.bolt_rounded,
      color: Colors.purple.shade600),
  PreferenceOption(
      id: 'sans_gluten',
      name: 'Sans Gluten',
      icon: Icons.block_rounded,
      color: Colors.amber.shade700),
  PreferenceOption(
      id: 'sans_laitier',
      name: 'Sans Produits Laitiers',
      icon: Icons.water_drop_outlined,
      color: Colors.lightBlue.shade600),
  // OPTION AYURVÉDIQUE AVEC LES DOSHAS EN SOUS-OPTIONS
  PreferenceOption(
    id: 'ayurvedic',
    name: 'Ayurvédique',
    icon: Icons.spa_rounded,
    color: Colors.deepPurple.shade600,
    doshas: doshas, // Passage des options de Dosha
  ),
];

// --- 3. CLASSE PRINCIPALE MULTIPAGES ---
class FoodPreferencesPage extends StatefulWidget {
  final int? initialTabIndex; // Index de l'onglet à ouvrir (0=Repas, 1=Protéines, 2=Lipides, 3=Diète, 4=Paramètres)
  
  const FoodPreferencesPage({super.key, this.initialTabIndex});

  @override
  _FoodPreferencesPageState createState() => _FoodPreferencesPageState();
}

class _FoodPreferencesPageState extends State<FoodPreferencesPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Ajout du nouvel onglet "Paramètres"
  final List<Tab> _tabs = <Tab>[
    Tab(text: AppLocalizations.instance.mealsTab, icon: const Icon(Icons.restaurant_menu_rounded)),
    Tab(text: AppLocalizations.instance.proteinsTab, icon: const Icon(Icons.kebab_dining_rounded)),
    Tab(text: AppLocalizations.instance.fatsTab, icon: const Icon(Icons.water_drop_rounded)),
    Tab(text: AppLocalizations.instance.dietTab, icon: const Icon(Icons.local_hospital_rounded)),
    Tab(text: AppLocalizations.instance.settingsTab, icon: const Icon(Icons.tune_rounded)), // NOUVEL ONGLETT
  ];

  @override
  void initState() {
    super.initState();
    // length devient 5
    _tabController = TabController(length: _tabs.length, vsync: this);
    // Si un index initial est fourni, naviguer vers cet onglet après le premier frame
    if (widget.initialTabIndex != null && widget.initialTabIndex! >= 0 && widget.initialTabIndex! < _tabs.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_tabController.index != widget.initialTabIndex) {
          _tabController.animateTo(widget.initialTabIndex!);
        }
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appBarTitleColor =
        Theme.of(context).appBarTheme.titleTextStyle?.color ??
            Theme.of(context).colorScheme.onPrimary;

    return PageGuideWidget(
      pageType: PageGuideType.mealSelection,
      child: Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('PRÉFÉRENCES ALIMENTAIRES'),
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          labelColor: appBarTitleColor,
          unselectedLabelColor: appBarTitleColor,
          indicatorColor: appBarTitleColor,
          tabs: _tabs.map((tab) => Tab(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                tab.text?.toUpperCase() ?? '',
                maxLines: 1,
                softWrap: false,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.8,
                ),
              ),
            ),
          )).toList(),
          indicatorWeight: 3,
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Page 1: Repas
          _MealSelectionTab(),

          // Page 2: Protéines
          _PreferenceSelectionTab(
            title: 'Sources de Protéines',
            description:
                'Choisissez les protéines que vous souhaitez privilégier (ou éviter).',
            icon: Icons.kebab_dining_rounded,
            preferenceKey: 'selected_proteins',
            options: proteinOptions,
          ),

          // Page 3: Lipides/Graisses
          _PreferenceSelectionTab(
            title: 'Types de Lipides/Graisses',
            description:
                'Indiquez les types de matières grasses à privilégier pour la cuisine.',
            icon: Icons.water_drop_rounded,
            preferenceKey: 'selected_fats',
            options: fatOptions,
          ),

          // Page 4: Diète/Régime (Utilise les Doshas)
          _PreferenceSelectionTab(
            title: AppLocalizations.instance.dietType,
            description:
                'Sélectionnez votre régime principal (pour les contraintes globales).',
            icon: Icons.local_hospital_rounded,
            preferenceKey: 'selected_diet',
            options: dietOptions,
          ),

          // Page 5: NOUVEAU - Paramètres Généraux
          const _GeneralSettingsTab(),
        ],
      ),
      ),
    );
  }
}

// --- 4. WIDGET POUR L'ONGLET REPAS (Inchangé) ---
class _MealSelectionTab extends StatefulWidget {
  @override
  __MealSelectionTabState createState() => __MealSelectionTabState();
}

class __MealSelectionTabState extends State<_MealSelectionTab>
    with SingleTickerProviderStateMixin {
  final List<MealType> mealTypes = [
    MealType(
        id: 'dejeuner',
        name: 'Déjeuner',
        icon: Icons.free_breakfast_rounded,
        description: 'Petit-déjeuner et collations matinales',
        color: Colors.orange),
    MealType(
        id: 'diner',
        name: 'Dîner',
        icon: Icons.lunch_dining_rounded,
        description: 'Repas du midi, léger et énergisant',
        color: Colors.blue),
    MealType(
        id: 'souper',
        name: 'Souper',
        icon: Icons.dinner_dining_rounded,
        description: 'Repas du soir, copieux et réconfortant',
        color: Colors.purple),
    MealType(
        id: 'soupe',
        name: 'Soupe & Potage',
        icon: Icons.local_fire_department_rounded,
        description: 'Plats liquides, bouillons, et potages chauds ou froids',
        color: Colors.red),
    MealType(
        id: 'collation',
        name: 'Collation',
        icon: Icons.cookie_rounded,
        description: 'En-cas et petites faims',
        color: Colors.green),
    MealType(
        id: 'dessert',
        name: 'Dessert',
        icon: Icons.cake_rounded,
        description: 'Douceurs et desserts',
        color: Colors.pink),
  ];

  Map<String, bool> selectedMeals = {};
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _loadMeals();
    _animationController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 400));
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _animationController, curve: Curves.easeInOut));
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _loadMeals() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String>? savedMeals = prefs.getStringList('selected_meals');

    setState(() {
      for (var mealType in mealTypes) {
        selectedMeals[mealType.id] = savedMeals?.contains(mealType.id) ?? false;
      }
    });
  }

  void _saveSelections() async {
    final prefs = await SharedPreferences.getInstance();
    List<String> toSave = selectedMeals.entries
        .where((entry) => entry.value)
        .map((entry) => entry.key)
        .toList();
    await prefs.setStringList('selected_meals', toSave);

    if (mounted) {
      final selectedCount = toSave.length;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              '$selectedCount type${selectedCount > 1 ? 's' : ''} de repas sauvegardé${selectedCount > 1 ? 's' : ''}.'),
          backgroundColor: Theme.of(context).colorScheme.primary,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
    }
  }

  void _selectAll() {
    setState(() {
      for (var mealType in mealTypes) {
        selectedMeals[mealType.id] = true;
      }
    });
  }

  void _clearAll() {
    setState(() {
      for (var mealType in mealTypes) {
        selectedMeals[mealType.id] = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final selectedCount = selectedMeals.values.where((v) => v).length;

    return FadeTransition(
      opacity: _fadeAnimation,
      child: Column(
        children: [
          // Header avec informations
          Container(
            width: double.infinity,
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border.all(
                color: Colors.black87,
                width: 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  selectedCount > 0
                      ? '$selectedCount TYPE${selectedCount > 1 ? 'S' : ''} SÉLECTIONNÉ${selectedCount > 1 ? 'S' : ''}'
                      : 'SÉLECTIONNEZ LES REPAS',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 4),
                const Divider(
                  thickness: 1,
                  color: Colors.black87,
                  height: 1,
                ),
                const SizedBox(height: 8),
                Text(
                  'POUR ORIENTER LA GÉNÉRATION DE RECETTES.',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.black54,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
          ),

          // Liste des types de repas
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: mealTypes.length,
              itemBuilder: (context, index) {
                final mealType = mealTypes[index];
                final isSelected = selectedMeals[mealType.id] ?? false;

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: isSelected ? Colors.black87 : Colors.black54,
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        selectedMeals[mealType.id] = !isSelected;
                      });
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  mealType.name.toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: isSelected ? FontWeight.w900 : FontWeight.bold,
                                    color: Colors.black87,
                                    letterSpacing: 1.0,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  mealType.description.toUpperCase(),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.black54,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // Checkbox
                          Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: Colors.black87,
                                width: 2,
                              ),
                              color: isSelected ? Colors.black87 : Colors.transparent,
                            ),
                            child: isSelected
                                ? const Icon(
                                    Icons.check,
                                    size: 16,
                                    color: Colors.white,
                                  )
                                : null,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // Actions en bas
          SafeArea(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(
                    color: Colors.black87,
                    width: 2,
                  ),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          onPressed: _clearAll,
                          style: TextButton.styleFrom(
                            side: const BorderSide(color: Colors.black87, width: 1),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: const RoundedRectangleBorder(),
                          ),
                          child: const Text(
                            'TOUT DÉSÉLECTIONNER',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextButton(
                          onPressed: _selectAll,
                          style: TextButton.styleFrom(
                            side: const BorderSide(color: Colors.black87, width: 1),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: const RoundedRectangleBorder(),
                          ),
                          child: const Text(
                            'TOUT SÉLECTIONNER',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: TextButton(
                      onPressed: _saveSelections,
                      style: TextButton.styleFrom(
                        side: const BorderSide(color: Colors.black87, width: 2),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: const RoundedRectangleBorder(),
                      ),
                      child: Text(
                        selectedCount > 0
                            ? 'SAUVEGARDER LES SÉLECTIONS'
                            : 'SAUVEGARDER (AUCUNE SÉLECTION)',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// --- 5. WIDGET DE SÉLECTION GÉNÉRIQUE (utilisé pour Protéines, Lipides, Diètes) ---
class _PreferenceSelectionTab extends StatefulWidget {
  final String title;
  final String description;
  final IconData icon;
  final String preferenceKey;
  final List<PreferenceOption> options;

  const _PreferenceSelectionTab({
    required this.title,
    required this.description,
    required this.icon,
    required this.preferenceKey,
    required this.options,
  });

  @override
  __PreferenceSelectionTabState createState() =>
      __PreferenceSelectionTabState();
}

class __PreferenceSelectionTabState extends State<_PreferenceSelectionTab> {
  Map<String, bool> selectedOptions = {};
  String? selectedDosha; // Pour l'option Ayurvédique

  @override
  void initState() {
    super.initState();
    _loadOptions();
  }

  void _loadOptions() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String>? savedOptions =
        prefs.getStringList(widget.preferenceKey);
    // Charger le Dosha sélectionné séparément (un seul choix)
    final String? savedDosha = prefs.getString('selected_dosha');

    setState(() {
      for (var option in widget.options) {
        selectedOptions[option.id] = savedOptions?.contains(option.id) ?? false;
      }
      selectedDosha = savedDosha;
    });
  }

  void _saveOptions() async {
    final prefs = await SharedPreferences.getInstance();

    // Sauvegarde des options principales (Checkboxes)
    List<String> toSave = selectedOptions.entries
        .where((entry) => entry.value)
        .map((entry) => entry.key)
        .toList();
    await prefs.setStringList(widget.preferenceKey, toSave);

    // Sauvegarde du Dosha si Ayurvédique est sélectionné
    if (selectedOptions['ayurvedic'] == true) {
      if (selectedDosha != null) {
        await prefs.setString('selected_dosha', selectedDosha!);
      } else {
        // Option Ayurvédique cochée mais aucun Dosha choisi, on ne sauvegarde rien pour le Dosha.
        await prefs.remove('selected_dosha');
      }
    } else {
      await prefs.remove(
          'selected_dosha'); // Supprimer le Dosha si l'Ayurvéda n'est plus sélectionné
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${widget.title} sauvegardées.'),
          backgroundColor: Theme.of(context).colorScheme.primary,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedCount = selectedOptions.values.where((v) => v).length;

    final bool isAyurvedicSelected = selectedOptions['ayurvedic'] ?? false;

    // --- Correction: Recherche robuste de l'option Ayurvédique ---
    PreferenceOption? finalAyurvedicOption;
    for (var option in widget.options) {
      if (option.id == 'ayurvedic') {
        finalAyurvedicOption = option;
        break;
      }
    }

    return Column(
      children: [
        // Header
        Container(
          width: double.infinity,
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(
              color: Colors.black87,
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.title.toUpperCase(),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 4),
              const Divider(
                thickness: 1,
                color: Colors.black87,
                height: 1,
              ),
              const SizedBox(height: 8),
              Text(
                widget.description.toUpperCase(),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.black54,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
        ),

        // Liste des options
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              // Boucle sur les options de diète (Checkboxes)
              ...widget.options.map((option) {
                final isSelected = selectedOptions[option.id] ?? false;
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: isSelected ? Colors.black87 : Colors.black54,
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        selectedOptions[option.id] = !isSelected;
                        // Si l'utilisateur décoche Ayurvédique, on désélectionne le Dosha
                        if (option.id == 'ayurvedic' &&
                            !selectedOptions[option.id]!) {
                          selectedDosha = null;
                        }
                      });
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              option.name.toUpperCase(),
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: isSelected ? FontWeight.w900 : FontWeight.bold,
                                color: Colors.black87,
                                letterSpacing: 1.0,
                              ),
                            ),
                          ),
                          Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: Colors.black87,
                                width: 2,
                              ),
                              color: isSelected ? Colors.black87 : Colors.transparent,
                            ),
                            child: isSelected
                                ? const Icon(
                                    Icons.check,
                                    size: 16,
                                    color: Colors.white,
                                  )
                                : null,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),

              // --- Section Ayurvédique CORRIGÉE: Utilise finalAyurvedicOption en toute sécurité ---
              if (isAyurvedicSelected &&
                  finalAyurvedicOption != null &&
                  finalAyurvedicOption.doshas != null)
                Container(
                  margin: const EdgeInsets.only(top: 20, bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: Colors.black87,
                      width: 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'SÉLECTION DU DOSHA AYURVÉDIQUE',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Divider(
                        thickness: 1,
                        color: Colors.black87,
                        height: 1,
                      ),
                      const SizedBox(height: 16),
                      Container(
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: Colors.black87,
                            width: 1,
                          ),
                        ),
                        child: DropdownButtonFormField<String>(
                          decoration: const InputDecoration(
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            labelText: 'VOTRE DOSHA (VATA, PITTA OU KAPHA)',
                            labelStyle: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.black54,
                              letterSpacing: 0.8,
                            ),
                          ),
                          value: selectedDosha,
                          hint: const Text(
                            'SÉLECTIONNEZ VOTRE DOSHA',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.black54,
                              letterSpacing: 0.8,
                            ),
                          ),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                            letterSpacing: 0.8,
                          ),
                          items: finalAyurvedicOption.doshas!.map((dosha) {
                            return DropdownMenuItem(
                              value: dosha.id,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                child: Text('${dosha.name.toUpperCase()}: ${dosha.description.toUpperCase()}'),
                              ),
                            );
                          }).toList(),
                          onChanged: (String? newValue) {
                            setState(() {
                              selectedDosha = newValue;
                            });
                          },
                        ),
                      ),
                      const SizedBox(height: 12),
                      // Afficher un message si aucun Dosha n'est choisi
                      if (selectedDosha == null)
                        Text(
                          "VEUILLEZ SÉLECTIONNER UN DOSHA POUR DES RECETTES AYURVÉDIQUES PRÉCISES.",
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.black54,
                            letterSpacing: 0.8,
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),

        // Bouton de sauvegarde
        SafeArea(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: Colors.black87,
                  width: 2,
                ),
              ),
            ),
            width: double.infinity,
            child: TextButton(
              onPressed: _saveOptions,
              style: TextButton.styleFrom(
                side: const BorderSide(color: Colors.black87, width: 2),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: const RoundedRectangleBorder(),
              ),
              child: Text(
                selectedCount > 0
                    ? 'SAUVEGARDER LES $selectedCount SÉLECTIONS'
                    : 'SAUVEGARDER (AUCUNE SÉLECTION)',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                  letterSpacing: 1.0,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// --- 6. NOUVEAU WIDGET POUR L'ONGLET PARAMÈTRES GÉNÉRAUX ---

class _GeneralSettingsTab extends StatefulWidget {
  const _GeneralSettingsTab({Key? key}) : super(key: key);

  @override
  __GeneralSettingsTabState createState() => __GeneralSettingsTabState();
}

class __GeneralSettingsTabState extends State<_GeneralSettingsTab> {
  // Préférences
  int _selectedPeopleCount = 2; // Default à 2 personnes
  String? _selectedComplexityId; // Default à aucune complexité

  // DONNÉES DE COMPLEXITÉ
  final List<MealType> complexityOptions = [
    MealType(
        id: 'debutant',
        name: 'Débutant',
        icon: Icons.kitchen_rounded,
        description: 'Recettes simples, rapides et peu d\'ingrédients.',
        color: Colors.lightGreen),
    MealType(
        id: 'intermediaire',
        name: 'Intermédiaire',
        icon: Icons.restaurant_rounded,
        description:
            'Compétences de base requises, temps de préparation moyen.',
        color: Colors.deepOrange),
    MealType(
        id: 'expert',
        name: 'Expert',
        icon: Icons.star_rate_rounded,
        description: 'Techniques avancées, temps long ou ingrédients spéciaux.',
        color: Colors.deepPurple),
    MealType(
        id: 'expert_route',
        name: 'Expert sur la route',
        icon: Icons.directions_car_rounded,
        description: 'Recettes SANS CUISSON - Aliments prêts à consommer uniquement. Salades, wraps, sandwichs, repas froids. Micro-onde uniquement pour réchauffer (pas de cuisson).',
        color: Colors.blue),
  ];

  // DONNÉES DU NOMBRE DE PERSONNES (1 à 8)
  final List<int> personCounts = List<int>.generate(8, (i) => i + 1);

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  void _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      // Clé pour le nombre de personnes
      _selectedPeopleCount = prefs.getInt('recipe_persons_count') ?? 2;
      // Clé pour la complexité
      _selectedComplexityId = prefs.getString('recipe_complexity');
    });
  }

  void _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();

    // Sauvegarde du nombre de personnes
    await prefs.setInt('recipe_persons_count', _selectedPeopleCount);

    // Sauvegarde de la complexité
    if (_selectedComplexityId != null) {
      await prefs.setString('recipe_complexity', _selectedComplexityId!);
    } else {
      await prefs.remove('recipe_complexity');
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Paramètres de recette sauvegardés.'),
          backgroundColor: Theme.of(context).colorScheme.primary,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
    }
  }

  // Widget utilitaire pour l'en-tête de section
  Widget _buildHeader(
    BuildContext context,
    IconData icon,
    String title,
    String description,
    ColorScheme colorScheme,
    TextTheme textTheme,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colorScheme.surfaceVariant,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icon, color: colorScheme.onSurfaceVariant, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: textTheme.titleLarge?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600)),
                Text(description,
                    style: textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant.withOpacity(0.8))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // NOUVEAU WIDGET: Carte de sélection pour la complexité (Single-choice)
  Widget _buildComplexityCard(BuildContext context, MealType option) {
    final isSelected = _selectedComplexityId == option.id;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        border: Border.all(
          color: isSelected ? Colors.black87 : Colors.black54,
          width: isSelected ? 2 : 1,
        ),
      ),
      child: InkWell(
        onTap: () {
          setState(() {
            // Comportement de radio button : toggle off ou sélectionne la nouvelle
            _selectedComplexityId = isSelected ? null : option.id;
          });
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      option.name.toUpperCase(),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: isSelected ? FontWeight.w900 : FontWeight.bold,
                        color: Colors.black87,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      option.description.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.black54,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
              // Radio Button
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.black87,
                    width: 2,
                  ),
                  color: isSelected ? Colors.black87 : Colors.transparent,
                ),
                child: isSelected
                    ? const Icon(
                        Icons.check,
                        size: 16,
                        color: Colors.white,
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // --- 1. SÉLECTION DU NOMBRE DE PERSONNES (Dropdown) ---
              _buildHeader(
                context,
                Icons.people_alt_rounded,
                'Nombre de personnes',
                'Ajuste les quantités dans les recettes générées.',
                colorScheme,
                textTheme,
              ),
              const SizedBox(height: 16),

              Container(
                decoration: BoxDecoration(
                  border: Border.all(
                    color: Colors.black87,
                    width: 1,
                  ),
                ),
                child: DropdownButtonFormField<int>(
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    labelText: 'NOMBRE DE CONVIVES (1 À 8)',
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.black54,
                      letterSpacing: 0.8,
                    ),
                  ),
                  value: _selectedPeopleCount,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                    letterSpacing: 0.8,
                  ),
                  items: personCounts.map((count) {
                    return DropdownMenuItem<int>(
                      value: count,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text('$count PERSONNE${count > 1 ? 'S' : ''}'),
                      ),
                    );
                  }).toList(),
                  onChanged: (int? newValue) {
                    setState(() {
                      _selectedPeopleCount = newValue ?? 1;
                    });
                  },
                ),
              ),

              const SizedBox(height: 32),

              // --- 2. SÉLECTION DE LA COMPLEXITÉ (Cartes conservées) ---
              _buildHeader(
                context,
                Icons.psychology_rounded,
                'Complexité des recettes',
                'Choix du niveau de difficulté (temps, ingrédients, étapes).',
                colorScheme,
                textTheme,
              ),
              const SizedBox(height: 16),
              ...complexityOptions.map((option) {
                return _buildComplexityCard(context, option);
              }).toList(),
            ],
          ),
        ),

        // Bouton de sauvegarde
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(
                color: Colors.black87,
                width: 2,
              ),
            ),
          ),
          width: double.infinity,
          child: TextButton(
            onPressed: _saveSettings,
            style: TextButton.styleFrom(
              side: const BorderSide(color: Colors.black87, width: 2),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: const RoundedRectangleBorder(),
            ),
            child: const Text(
              'SAUVEGARDER LES PARAMÈTRES',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
                letterSpacing: 1.0,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
