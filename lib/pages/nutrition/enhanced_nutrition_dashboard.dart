// enhanced_nutrition_dashboard.dart - Dashboard nutritionnel amélioré avec graphiques modernes

import 'package:flutter/material.dart';

import '../../theme/modern_theme.dart';
import '../../theme/app_theme.dart';
import '../../models/nutrition_model.dart';
import '../../services/nutrition_service.dart';

class EnhancedNutritionDashboard extends StatefulWidget {
  const EnhancedNutritionDashboard({super.key});

  @override
  State<EnhancedNutritionDashboard> createState() => _EnhancedNutritionDashboardState();
}

class _EnhancedNutritionDashboardState extends State<EnhancedNutritionDashboard>
    with TickerProviderStateMixin {
  DateTime selectedDate = DateTime.now();
  NutritionData todayNutrition = const NutritionData();
  NutritionGoals nutritionGoals = const NutritionGoals();
  Map<String, double> goalProgress = {};
  bool isLoading = true;
  
  late AnimationController _chartAnimationController;
  late Animation<double> _chartAnimation;

  @override
  void initState() {
    super.initState();
    _chartAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _chartAnimation = CurvedAnimation(
      parent: _chartAnimationController,
      curve: Curves.easeOutCubic,
    );
    _loadNutritionData();
  }

  @override
  void dispose() {
    _chartAnimationController.dispose();
    super.dispose();
  }

  Future<void> _loadNutritionData() async {
    if (!mounted) return;

    setState(() => isLoading = true);

    todayNutrition = await NutritionService.getDailyNutrition(selectedDate);
    nutritionGoals = await NutritionService.getNutritionGoals();
    goalProgress = await NutritionService.getDailyGoalProgress(selectedDate);

    if (mounted) {
      setState(() => isLoading = false);
      _chartAnimationController.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Analyse Nutritionnelle"),
        centerTitle: true, // Centrer le titre
      ),
      body: Container(
        color: Colors.white, // Fond blanc
        child: SafeArea(
          child: isLoading
              ? _buildLoadingState()
              : RefreshIndicator(
                  onRefresh: _loadNutritionData,
                  color: Theme.of(context).colorScheme.primary,
                  child: CustomScrollView(
                    physics: const BouncingScrollPhysics(),
                    slivers: [
                      // Carte calories principale
                      SliverToBoxAdapter(
                        child: _buildEnhancedCaloriesCard(),
                      ),
                      
                      // Graphiques macronutriments
                      SliverToBoxAdapter(
                        child: _buildMacronutrientsSection(),
                      ),
                      
                      // Section repas
                      SliverToBoxAdapter(
                        child: _buildMealsSection(),
                      ),
                      
                      const SliverToBoxAdapter(
                        child: SizedBox(height: 20),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ShimmerEffect(
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                gradient: ModernColors.primaryGradient,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.analytics_rounded,
                size: 40,
                color: ModernColors.background,
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Chargement des données...',
            style: TextStyle(
              fontSize: 16,
              color: ModernColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }


  Widget _buildEnhancedCaloriesCard() {
    final caloriesProgress = (todayNutrition.calories / nutritionGoals.caloriesGoal)
        .clamp(0.0, 1.0);
    final remainingCalories = nutritionGoals.caloriesGoal - todayNutrition.calories;
    // Orange pour Calories
    const caloriesColor = Color(0xFFFF9800); // Orange vibrant

    return Container(
      margin: const EdgeInsets.all(20),
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                caloriesColor.withOpacity(0.1),
                caloriesColor.withOpacity(0.05),
              ],
            ),
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: caloriesColor.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.local_fire_department_rounded,
                          color: Color(0xFFFF9800),
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'Calories',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: caloriesColor.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: caloriesColor.withOpacity(0.3),
                        width: 1,
                      ),
                    ),
                    child: Text(
                      '${todayNutrition.calories.round()} / ${nutritionGoals.caloriesGoal.round()}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFFF9800),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 30),
              // Graphique circulaire moderne
              AnimatedBuilder(
                animation: _chartAnimation,
                builder: (context, child) {
                  return ModernCircularProgress(
                    progress: caloriesProgress * _chartAnimation.value,
                    size: 150,
                    color: caloriesColor,
                    label: '${(caloriesProgress * 100).toInt()}%',
                    fontSize: 24,
                  );
                },
              ),
              const SizedBox(height: 20),
              Text(
                remainingCalories > 0
                    ? 'Reste ${remainingCalories.round()} calories'
                    : 'Objectif dépassé de ${(-remainingCalories).round()} calories',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMacronutrientsSection() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Macronutriments',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 20),
              _buildEnhancedMacroRow(
                'Protéines',
                todayNutrition.proteins,
                nutritionGoals.proteinsGoal,
                const Color(0xFF4CAF50), // Vert vibrant
                Icons.fitness_center_rounded,
              ),
              const SizedBox(height: 16),
              _buildEnhancedMacroRow(
                'Glucides',
                todayNutrition.carbs,
                nutritionGoals.carbsGoal,
                const Color(0xFF2196F3), // Bleu vibrant
                Icons.energy_savings_leaf_rounded,
              ),
              const SizedBox(height: 16),
              _buildEnhancedMacroRow(
                'Lipides',
                todayNutrition.fats,
                nutritionGoals.fatsGoal,
                const Color(0xFF9C27B0), // Violet vibrant
                Icons.water_drop_rounded,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEnhancedMacroRow(
    String name,
    double current,
    double goal,
    Color color,
    IconData icon,
  ) {
    final progress = (current / goal).clamp(0.0, 1.0);
    final progressColor = progress > 1.0 ? const Color(0xFFE91E63) : color; // Rose si dépassé

    return AnimatedBuilder(
      animation: _chartAnimation,
      builder: (context, child) {
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: progressColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: progressColor.withOpacity(0.3),
              width: 1.5,
            ),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: progressColor,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: progressColor.withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Icon(icon, color: Colors.white, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${current.round()}g / ${goal.round()}g',
                          style: TextStyle(
                            fontSize: 14,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${(progress * 100).toInt()}%',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: progressColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: progress * _chartAnimation.value,
                  minHeight: 10,
                  backgroundColor: progressColor.withOpacity(0.2),
                  valueColor: AlwaysStoppedAnimation<Color>(progressColor),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMealsSection() {
    // Cette section peut être améliorée avec les données réelles des repas
    return Container(
      margin: const EdgeInsets.all(20),
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Repas du jour',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              _buildMealItem('Petit-déjeuner', Icons.wb_sunny_rounded, const Color(0xFFFF9800)),
              const SizedBox(height: 12),
              _buildMealItem('Déjeuner', Icons.lunch_dining_rounded, const Color(0xFF2196F3)),
              const SizedBox(height: 12),
              _buildMealItem('Dîner', Icons.dinner_dining_rounded, const Color(0xFF9C27B0)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMealItem(String name, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              name,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
          ),
          Icon(
            Icons.arrow_forward_ios_rounded,
            size: 16,
            color: AppTheme.textSecondary,
          ),
        ],
      ),
    );
  }


}

