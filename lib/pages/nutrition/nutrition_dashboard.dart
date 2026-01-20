// lib/nutrition_dashboard.dart

import 'package:flutter/material.dart';

import '../../theme/modern_theme.dart';
import 'nutrition_goals_page.dart';
import 'nutrition_history_page.dart';
import '../../app_localizations.dart';
import '../../models/nutrition_model.dart';
import '../../services/nutrition_service.dart';
import '../guides/page_guide_widget.dart';

class NutritionDashboard extends StatefulWidget {
  const NutritionDashboard({super.key});

  @override
  State<NutritionDashboard> createState() => _NutritionDashboardState();
}

class _NutritionDashboardState extends State<NutritionDashboard> with WidgetsBindingObserver {
  DateTime selectedDate = DateTime.now();
  NutritionData todayNutrition = const NutritionData();
  NutritionGoals nutritionGoals = const NutritionGoals();
  Map<String, double> goalProgress = {};
  bool isLoading = true;
  bool _hasInitialized = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadNutritionData();
    
    // Écouter les mises à jour des données nutritionnelles
    NutritionService.nutritionDataUpdated.addListener(_onNutritionDataUpdated);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // Retirer l'écouteur pour éviter les fuites mémoire
    NutritionService.nutritionDataUpdated.removeListener(_onNutritionDataUpdated);
    super.dispose();
  }

  // Callback appelé quand les données nutritionnelles sont mises à jour
  void _onNutritionDataUpdated() {
    if (mounted) {
      debugPrint('🔄 Notification reçue : données nutritionnelles mises à jour');
      debugPrint('   - Date actuelle: ${selectedDate.toString()}');
      _loadNutritionData();
    } else {
      debugPrint('⚠️ Page non montée, notification ignorée');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadNutritionData();
    }
  }


  Future<void> _loadNutritionData() async {
    if (!mounted) return;

    setState(() => isLoading = true);

    // Normaliser la date à minuit pour la recherche
    final normalizedDate = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
    );

    debugPrint('🔄 Chargement des données nutritionnelles pour: ${normalizedDate.toString()}');

    todayNutrition = await NutritionService.getDailyNutrition(normalizedDate);
    nutritionGoals = await NutritionService.getNutritionGoals();
    goalProgress = await NutritionService.getDailyGoalProgress(normalizedDate);

    debugPrint('📊 Données chargées:');
    debugPrint('   - Calories: ${todayNutrition.calories}');
    debugPrint('   - Protéines: ${todayNutrition.proteins}g');
    debugPrint('   - Glucides: ${todayNutrition.carbs}g');
    debugPrint('   - Lipides: ${todayNutrition.fats}g');

    if (mounted) {
      setState(() => isLoading = false);
    }
  }

  // Fonction de débogage pour vérifier toutes les données
  Future<void> _debugCheckAllData() async {
    try {
      final allFoods = await NutritionService.getConsumedFoods();
      debugPrint('🔍 DEBUG - Tous les aliments enregistrés: ${allFoods.length}');
      for (var food in allFoods) {
        debugPrint('   - ${food.foodName} (${food.consumedAt.toString()}): ${food.nutrition.calories} kcal');
      }
      
      final today = DateTime.now();
      final normalizedToday = DateTime(today.year, today.month, today.day);
      final todayFoods = await NutritionService.getConsumedFoodsForDate(normalizedToday);
      debugPrint('🔍 DEBUG - Aliments pour aujourd\'hui: ${todayFoods.length}');
      for (var food in todayFoods) {
        debugPrint('   - ${food.foodName}: ${food.nutrition.calories} kcal');
      }
    } catch (e) {
      debugPrint('❌ Erreur lors du débogage: $e');
    }
  }

  Future<void> _resetTodayData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppLocalizations.instance.confirmReset),
        content: Text(
          _isToday(selectedDate)
              ? 'Voulez-vous vraiment effacer toutes les données nutritionnelles d\'aujourd\'hui ?'
              : 'Voulez-vous vraiment effacer toutes les données nutritionnelles du ${_formatDate(selectedDate)} ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(AppLocalizations.instance.cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: Text(AppLocalizations.instance.delete),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await NutritionService.clearDataForDate(selectedDate);
      _loadNutritionData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.instance.dataCleared),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Rafraîchir automatiquement une seule fois après la première construction
    // (utile si la page était déjà ouverte quand les données ont été ajoutées)
    if (!_hasInitialized) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _hasInitialized = true;
        // Vérifier toutes les données sauvegardées pour déboguer
        _debugCheckAllData();
      });
    }

    return PageGuideWidget(
      pageType: PageGuideType.nutritionDashboard,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          automaticallyImplyLeading: true,
          elevation: 0,
          title: const Text("ANALYSE NUTRITIONNELLE"),
          actions: [
            _buildActionButton(
              icon: Icons.track_changes,
              tooltip: AppLocalizations.instance.manageNutritionGoals,
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const NutritionGoalsPage(),
                  ),
                ).then((_) => _loadNutritionData());
              },
            ),
            _buildActionButton(
              icon: Icons.history,
              tooltip: AppLocalizations.instance.history,
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const NutritionHistoryPage(),
                  ),
                ).then((_) => _loadNutritionData());
              },
            ),
            _buildActionButton(
              icon: Icons.refresh_rounded,
              tooltip: 'Rafraîchir',
              onPressed: _loadNutritionData,
            ),
            _buildActionButton(
              icon: Icons.restart_alt,
              tooltip: AppLocalizations.instance.reset,
              onPressed: _resetTodayData,
            ),
            const SizedBox(width: 6),
          ],
        ),
        body: SafeArea(
          child: isLoading
              ? Center(
                  child: ShimmerEffect(
                    child: Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        gradient: ModernColors.primaryGradient,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.analytics_rounded,
                        color: ModernColors.background,
                        size: 30,
                      ),
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadNutritionData,
                  color: ModernColors.primary,
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20.0,
                        vertical: 16.0,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildDateSelector().fadeIn(),
                          const SizedBox(height: 16),
                          _buildCaloriesCard().fadeIn(),
                          const SizedBox(height: 16),
                          _buildMacronutrientsCard().fadeIn(),
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  // Widget pour les boutons d'action dans le titre
  Widget _buildActionButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Icon(
              icon,
              size: 20,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDateSelector() {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(
          color: Colors.black87,
          width: 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 16.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            TextButton(
              onPressed: () {
                setState(() {
                  selectedDate = selectedDate.subtract(const Duration(days: 1));
                });
                _loadNutritionData();
              },
              child: const Text(
                '◀',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ),
            GestureDetector(
              onTap: () async {
                DateTime? picked = await showDatePicker(
                  context: context,
                  initialDate: selectedDate,
                  firstDate: DateTime(2023),
                  lastDate: DateTime.now(),
                );
                if (picked != null && picked != selectedDate) {
                  setState(() {
                    selectedDate = picked;
                  });
                  _loadNutritionData();
                }
              },
              child: Column(
                children: [
                  Text(
                    _formatDate(selectedDate).toUpperCase(),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: Colors.black87,
                      letterSpacing: 1.0,
                    ),
                  ),
                  if (_isToday(selectedDate))
                    const Text(
                      'AUJOURD\'HUI',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.black54,
                        letterSpacing: 0.8,
                      ),
                    ),
                ],
              ),
            ),
            TextButton(
              onPressed: _isToday(selectedDate)
                  ? null
                  : () {
                      setState(() {
                        selectedDate = selectedDate.add(
                          const Duration(days: 1),
                        );
                      });
                      _loadNutritionData();
                    },
              child: Text(
                '▶',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: _isToday(selectedDate) ? Colors.black26 : Colors.black87,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCaloriesCard() {
    // Éviter la division par zéro
    final caloriesProgress = nutritionGoals.caloriesGoal > 0
        ? (todayNutrition.calories / nutritionGoals.caloriesGoal).clamp(0.0, 1.0)
        : 0.0;
    final remainingCalories =
        nutritionGoals.caloriesGoal - todayNutrition.calories;
    // COULEUR FORCÉE : Orange pour Calories

    return Container(
      decoration: BoxDecoration(
        border: Border.all(
          color: Colors.black87,
          width: 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'CALORIES',
              style: TextStyle(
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
            const SizedBox(height: 20),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${todayNutrition.calories.isFinite ? todayNutrition.calories.round() : 0}',
                  style: const TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.w900,
                    color: Colors.black87,
                  ),
                ),
                Text(
                  '/ ${nutritionGoals.caloriesGoal.isFinite ? nutritionGoals.caloriesGoal.round() : 0}',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.black54,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              height: 4,
              decoration: BoxDecoration(
                color: Colors.black12,
              ),
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: caloriesProgress,
                child: Container(
                  color: Colors.black87,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${(caloriesProgress.isFinite ? (caloriesProgress * 100).toInt() : 0)}%',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                    letterSpacing: 0.8,
                  ),
                ),
                Text(
                  remainingCalories > 0
                      ? '${AppLocalizations.instance.remaining.toUpperCase()} ${remainingCalories.isFinite ? remainingCalories.round() : 0} ${AppLocalizations.instance.calories.toUpperCase()}' 
                      : '${AppLocalizations.instance.goalExceeded.toUpperCase()} ${remainingCalories.isFinite ? (-remainingCalories).round() : 0} ${AppLocalizations.instance.calories.toUpperCase()}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.black54,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMacronutrientsCard() {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(
          color: Colors.black87,
          width: 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'MACRONUTRIMENTS',
              style: TextStyle(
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
            const SizedBox(height: 20),
            const SizedBox(height: 20),
            _buildEnhancedMacroRow(
              AppLocalizations.instance.proteins,
              todayNutrition.proteins,
              nutritionGoals.proteinsGoal,
              Icons.fitness_center_rounded,
              Colors.green, // COULEUR FORCÉE : Vert
            ),
            const SizedBox(height: 16),
            _buildEnhancedMacroRow(
              AppLocalizations.instance.carbs,
              todayNutrition.carbs,
              nutritionGoals.carbsGoal,
              Icons.energy_savings_leaf_rounded,
              Colors.amber[800]!, // COULEUR FORCÉE : Jaune foncé/Ambre
            ),
            const SizedBox(height: 16),
            _buildEnhancedMacroRow(
              AppLocalizations.instance.fats,
              todayNutrition.fats,
              nutritionGoals.fatsGoal,
              Icons.water_drop_rounded,
              Colors.redAccent, // COULEUR FORCÉE : Rouge
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildEnhancedMacroRow(
    String name,
    double current,
    double goal,
    IconData icon,
    Color color, // COULEUR FORCÉE - toujours affichée
  ) {
    // Éviter la division par zéro
    final progress = goal > 0
        ? (current / goal).clamp(0.0, 1.0)
        : 0.0;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        border: Border.all(
          color: Colors.black87,
          width: 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name.toUpperCase(),
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
                letterSpacing: 1.0,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '${current.isFinite ? current.toStringAsFixed(1) : '0.0'} / ${goal.isFinite ? goal.toStringAsFixed(1) : '0.0'} G',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: Colors.black87,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              height: 4,
              decoration: BoxDecoration(
                color: Colors.black12,
              ),
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: progress,
                child: Container(
                  color: Colors.black87,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${(progress.isFinite ? (progress * 100).toInt() : 0)}%',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                    letterSpacing: 0.8,
                  ),
                ),
                Text(
                  '${((goal - current).isFinite ? (goal - current).toStringAsFixed(1) : '0.0')} G ${AppLocalizations.instance.remaining.toUpperCase()}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.black54,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Ancienne méthode (gardée pour compatibilité)
  // ignore: unused_element
  Widget _buildMacroRow(
    String name,
    double current,
    double goal,
    Color color,
  ) {
    // Éviter la division par zéro
    double progressValue = goal > 0 ? current / goal : 0.0;
    Color progressColor = (progressValue > 1.0) ? Colors.red : color;
    final colorScheme = Theme.of(context).colorScheme;

    return Row(
      children: [
        SizedBox(width: 90, child: Text(name, style: TextStyle(color: color))),
        Expanded(
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${current.round()}g',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text('${goal.round()}g',
                      style: TextStyle(
                          color: colorScheme.onSurface.withOpacity(0.6))),
                ],
              ),
              const SizedBox(height: 4),
              LinearProgressIndicator(
                value: progressValue.clamp(0.0, 1.0),
                minHeight: 6,
                backgroundColor: color.withOpacity(0.2),
                valueColor: AlwaysStoppedAnimation<Color>(progressColor),
                borderRadius: BorderRadius.circular(3),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Text(
          '${(progressValue.isFinite ? (progressValue * 100).round() : 0)}%',
          style: TextStyle(color: progressColor, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    List<String> weekdays = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];
    List<String> months = [
      'Jan',
      'Fév',
      'Mar',
      'Avr',
      'Mai',
      'Jun',
      'Jul',
      'Aoû',
      'Sep',
      'Oct',
      'Nov',
      'Déc',
    ];

    return '${weekdays[date.weekday - 1]} ${date.day} ${months[date.month - 1]}';
  }

  bool _isToday(DateTime date) {
    DateTime now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }
}


