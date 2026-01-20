// pages/nutrition_history_page.dart

import 'package:flutter/material.dart';

import '../../models/nutrition_database.dart';
import '../../models/nutrition_model.dart';
import '../../services/nutrition_service.dart';
import '../guides/page_guide_widget.dart';

class NutritionHistoryPage extends StatefulWidget {
  const NutritionHistoryPage({super.key});

  @override
  State<NutritionHistoryPage> createState() => _NutritionHistoryPageState();
}

class _NutritionHistoryPageState extends State<NutritionHistoryPage>
    with TickerProviderStateMixin {
  late TabController _tabController;
  DateTime selectedWeekStart = DateTime.now().subtract(
    Duration(days: DateTime.now().weekday - 1),
  );
  List<ConsumedFood> recentFoods = [];
  Map<String, dynamic> weekStats = {};
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      setState(() => isLoading = true);

      // Charger les aliments récents (7 derniers jours)
      DateTime now = DateTime.now();
      DateTime weekAgo = now.subtract(const Duration(days: 7));

      List<ConsumedFood> allFoods = await NutritionService.getConsumedFoods();
      recentFoods = allFoods
          .where(
            (food) =>
                food.consumedAt.isAfter(weekAgo) &&
                food.consumedAt.isBefore(now.add(const Duration(days: 1))),
          )
          .toList();

      // Trier par date décroissante
      recentFoods.sort((a, b) => b.consumedAt.compareTo(a.consumedAt));

      // Charger les statistiques de la semaine
      DateTime weekEnd = selectedWeekStart.add(const Duration(days: 6));
      weekStats = await NutritionService.getNutritionStats(
        selectedWeekStart,
        weekEnd,
      );

      setState(() => isLoading = false);
    } catch (e) {
      setState(() => isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors du chargement des données: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _deleteFood(ConsumedFood food) async {
    try {
      // Utiliser le singleton correctement
      final database = NutritionDatabase.instance;
      bool success = await database.deleteConsumedFood(
        foodName: food.foodName,
        consumedAt: food.consumedAt,
        mealType: food.mealType,
      );

      if (success) {
        await _loadData(); // Recharger les données
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Aliment supprimé avec succès'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Aliment non trouvé'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de la suppression: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showDeleteConfirmation(ConsumedFood food) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Confirmer la suppression'),
          content: Text(
            'Êtes-vous sûr de vouloir supprimer "${food.foodName}" ?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Annuler'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _deleteFood(food);
              },
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Supprimer'),
            ),
          ],
        );
      },
    );
  }

  String _formatDateKey(DateTime date) {
    const List<String> months = [
      'janvier',
      'février',
      'mars',
      'avril',
      'mai',
      'juin',
      'juillet',
      'août',
      'septembre',
      'octobre',
      'novembre',
      'décembre',
    ];
    const List<String> weekdays = [
      'lundi',
      'mardi',
      'mercredi',
      'jeudi',
      'vendredi',
      'samedi',
      'dimanche',
    ];

    return '${weekdays[date.weekday - 1]} ${date.day} ${months[date.month - 1]}';
  }

  String _formatDateShort(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return PageGuideWidget(
      pageType: PageGuideType.nutritionHistory,
      child: Scaffold(
      appBar: AppBar(
        title: const Text('Historique Nutritionnel'),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.timeline), text: 'Récent'),
            Tab(icon: Icon(Icons.bar_chart), text: 'Statistiques'),
            Tab(icon: Icon(Icons.calendar_view_week), text: 'Semaine'),
          ],
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildRecentTab(),
                _buildStatsTab(),
                _buildWeeklyTab(),
              ],
            ),
      ),
    );
  }

  Widget _buildRecentTab() {
    if (recentFoods.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.history, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'Aucun aliment consommé récemment',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(color: Colors.grey[600]),
            ),
            const SizedBox(height: 8),
            Text(
              'Commencez à enregistrer vos repas !',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: Colors.grey[500]),
            ),
          ],
        ),
      );
    }

    // Grouper par date
    Map<String, List<ConsumedFood>> groupedByDate = {};
    for (ConsumedFood food in recentFoods) {
      String dateKey = _formatDateKey(food.consumedAt);
      groupedByDate.putIfAbsent(dateKey, () => []).add(food);
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: groupedByDate.length,
        itemBuilder: (context, index) {
          String dateKey = groupedByDate.keys.toList()[index];
          List<ConsumedFood> dayFoods = groupedByDate[dateKey]!;

          return _buildDaySection(dateKey, dayFoods);
        },
      ),
    );
  }

  Widget _buildDaySection(String dateKey, List<ConsumedFood> dayFoods) {
    // Calculer le total nutritionnel du jour
    NutritionData dayTotal = const NutritionData();
    for (ConsumedFood food in dayFoods) {
      dayTotal = dayTotal + food.nutrition;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(12),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  dateKey,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${dayTotal.calories.isFinite ? dayTotal.calories.round() : 0} kcal',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          // Grouper par type de repas
          ...dayFoods
              .fold<Map<String, List<ConsumedFood>>>({}, (map, food) {
                map.putIfAbsent(food.mealType, () => []).add(food);
                return map;
              })
              .entries
              .map((entry) => _buildMealSection(entry.key, entry.value)),
        ],
      ),
    );
  }

  Widget _buildMealSection(String mealType, List<ConsumedFood> mealFoods) {
    final Map<String, IconData> mealIcons = {
      'petit-déjeuner': Icons.wb_sunny_outlined,
      'déjeuner': Icons.lunch_dining,
      'dîner': Icons.dinner_dining,
      'collation': Icons.cookie_outlined,
    };

    NutritionData mealTotal = const NutritionData();
    for (ConsumedFood food in mealFoods) {
      mealTotal = mealTotal + food.nutrition;
    }

    return ExpansionTile(
      leading: Icon(
        mealIcons[mealType] ?? Icons.restaurant,
        color: Theme.of(context).colorScheme.primary,
      ),
      title: Text(
        mealType
            .split('-')
            .map((word) => word[0].toUpperCase() + word.substring(1))
            .join(' '),
      ),
      subtitle: Text(
        '${mealTotal.calories.isFinite ? mealTotal.calories.round() : 0} kcal • ${mealFoods.length} aliment(s)',
      ),
      children: mealFoods.map((food) => _buildFoodTile(food)).toList(),
    );
  }

  Widget _buildFoodTile(ConsumedFood food) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 32, vertical: 4),
      leading: CircleAvatar(
        radius: 16,
        backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.1),
        child: Text(
          food.foodName.isNotEmpty ? food.foodName[0].toUpperCase() : '?',
          style: TextStyle(
            color: Theme.of(context).colorScheme.primary,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      title: Text(food.foodName, style: const TextStyle(fontSize: 14)),
      subtitle: Text(
        '${food.quantity.isFinite ? food.quantity.round() : 0}g • ${food.nutrition.calories.isFinite ? food.nutrition.calories.round() : 0} kcal',
        style: const TextStyle(fontSize: 12),
      ),
      trailing: IconButton(
        icon: const Icon(Icons.delete_outline, size: 18),
        onPressed: () => _showDeleteConfirmation(food),
      ),
    );
  }

  Widget _buildStatsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStatsCard(),
          const SizedBox(height: 16),
          _buildTopFoodsCard(),
          const SizedBox(height: 16),
          _buildNutrientBreakdownCard(),
        ],
      ),
    );
  }

  Widget _buildStatsCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Statistiques (7 derniers jours)',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: _buildStatItem(
                    'Jours actifs',
                    '${weekStats['totalDays'] ?? 0}',
                    Icons.calendar_today,
                    Colors.blue,
                  ),
                ),
                Expanded(
                  child: _buildStatItem(
                    'Calories moy.',
                    '${((weekStats['averageCalories'] ?? 0.0) as double).isFinite ? ((weekStats['averageCalories'] ?? 0.0) as double).round() : 0}',
                    Icons.local_fire_department,
                    Colors.orange,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildStatItem(
                    'Total calories',
                    '${((weekStats['totalCalories'] ?? 0.0) as double).isFinite ? ((weekStats['totalCalories'] ?? 0.0) as double).round() : 0}',
                    Icons.equalizer,
                    Colors.green,
                  ),
                ),
                Expanded(
                  child: _buildStatItem(
                    'Aliment favori',
                    weekStats['mostConsumedFood'] ?? 'Aucun',
                    Icons.star,
                    Colors.purple,
                    isText: true,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(
    String label,
    String value,
    IconData icon,
    Color color, {
    bool isText = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            isText
                ? (value.length > 10 ? '${value.substring(0, 10)}...' : value)
                : value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: color,
            ),
            textAlign: TextAlign.center,
          ),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildTopFoodsCard() {
    // Analyser les aliments les plus consommés
    Map<String, int> foodCounts = {};
    Map<String, double> foodCalories = {};

    for (ConsumedFood food in recentFoods) {
      foodCounts[food.foodName] = (foodCounts[food.foodName] ?? 0) + 1;
      foodCalories[food.foodName] =
          (foodCalories[food.foodName] ?? 0) + food.nutrition.calories;
    }

    List<MapEntry<String, int>> topFoods = foodCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Aliments les plus consommés',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            if (topFoods.isEmpty)
              const Text('Aucune donnée disponible')
            else
              ...topFoods
                  .take(5)
                  .map(
                    (entry) => ListTile(
                      dense: true,
                      leading: CircleAvatar(
                        radius: 16,
                        backgroundColor: Theme.of(
                          context,
                        ).colorScheme.primary.withOpacity(0.1),
                        child: Text(
                          entry.key.isNotEmpty
                              ? entry.key[0].toUpperCase()
                              : '?',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      title: Text(entry.key),
                      subtitle: Text(
                        '${((foodCalories[entry.key] ?? 0) as num).isFinite ? ((foodCalories[entry.key] ?? 0) as num).round() : 0} kcal total',
                      ),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primary,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${entry.value}x',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  Widget _buildNutrientBreakdownCard() {
    if (weekStats['nutritionBreakdown'] == null) {
      return const SizedBox.shrink();
    }

    NutritionData totalNutrition =
        weekStats['nutritionBreakdown'] as NutritionData;
    int totalDays = weekStats['totalDays'] ?? 1;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Répartition nutritionnelle moyenne',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildNutrientBar(
              'Protéines',
              totalDays > 0 ? totalNutrition.proteins / totalDays : 0.0,
              'g',
              Colors.red,
            ),
            const SizedBox(height: 12),
            _buildNutrientBar(
              'Glucides',
              totalDays > 0 ? totalNutrition.carbs / totalDays : 0.0,
              'g',
              Colors.brown,
            ),
            const SizedBox(height: 12),
            _buildNutrientBar(
              'Lipides',
              totalDays > 0 ? totalNutrition.fats / totalDays : 0.0,
              'g',
              Colors.yellow[700]!,
            ),
            const SizedBox(height: 12),
            _buildNutrientBar(
              'Fibres',
              totalDays > 0 ? totalNutrition.fiber / totalDays : 0.0,
              'g',
              Colors.green,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNutrientBar(
    String name,
    double value,
    String unit,
    Color color,
  ) {
    // Calculer la largeur de la barre (relative à une valeur maximale)
    double maxValue = name == 'Protéines'
        ? 150
        : name == 'Glucides'
        ? 300
        : name == 'Lipides'
        ? 100
        : 50;
    // Éviter la division par zéro
    double widthFactor = maxValue > 0 && value.isFinite
        ? (value / maxValue).clamp(0.0, 1.0)
        : 0.0;

    return Row(
      children: [
        SizedBox(
          width: 80,
          child: Text(name, style: const TextStyle(fontSize: 14)),
        ),
        Expanded(
          child: Container(
            height: 8,
            decoration: BoxDecoration(
              color: Colors.grey[200],
              borderRadius: BorderRadius.circular(4),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: widthFactor,
              child: Container(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 60,
          child: Text(
            '${value.isFinite ? value.round() : 0}$unit',
            textAlign: TextAlign.right,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
        ),
      ],
    );
  }

  Widget _buildWeeklyTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _buildWeekSelector(),
          const SizedBox(height: 16),
          _buildWeeklyChart(),
        ],
      ),
    );
  }

  Widget _buildWeekSelector() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              icon: const Icon(Icons.chevron_left),
              onPressed: () {
                setState(() {
                  selectedWeekStart = selectedWeekStart.subtract(
                    const Duration(days: 7),
                  );
                });
                _loadData();
              },
            ),
            Column(
              children: [
                Text(
                  'Semaine du ${_formatDateShort(selectedWeekStart)}',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'au ${_formatDateShort(selectedWeekStart.add(const Duration(days: 6)))}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            IconButton(
              icon: const Icon(Icons.chevron_right),
              onPressed:
                  selectedWeekStart
                      .add(const Duration(days: 7))
                      .isAfter(DateTime.now())
                  ? null
                  : () {
                      setState(() {
                        selectedWeekStart = selectedWeekStart.add(
                          const Duration(days: 7),
                        );
                      });
                      _loadData();
                    },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeeklyChart() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Calories par jour',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            FutureBuilder<List<NutritionData>>(
              future: NutritionService.getWeeklyNutrition(selectedWeekStart),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Erreur lors du chargement des données',
                      style: TextStyle(color: Colors.red[600]),
                    ),
                  );
                }

                if (!snapshot.hasData) {
                  return const Center(child: Text('Aucune donnée disponible'));
                }

                List<NutritionData> weekData = snapshot.data!;
                double maxCalories = weekData.fold(
                  0.0,
                  (max, day) => day.calories > max ? day.calories : max,
                );

                if (maxCalories == 0) {
                  maxCalories = 2000; // Valeur par défaut pour l'échelle
                }

                return SizedBox(
                  height: 300,
                  child: Column(
                    children: List.generate(7, (index) {
                      double calories = index < weekData.length
                          ? weekData[index].calories
                          : 0;
                      // Éviter la division par zéro (maxCalories est déjà protégé > 0)
                      double heightRatio = maxCalories > 0 && calories.isFinite
                          ? (calories / maxCalories).clamp(0.0, 1.0)
                          : 0.0;

                      const List<String> dayNames = [
                        'L',
                        'M',
                        'M',
                        'J',
                        'V',
                        'S',
                        'D',
                      ];

                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 20,
                                child: Text(
                                  dayNames[index],
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Container(
                                  height: 24,
                                  decoration: BoxDecoration(
                                    color: Colors.grey[200],
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: FractionallySizedBox(
                                    alignment: Alignment.centerLeft,
                                    widthFactor: heightRatio.clamp(0.0, 1.0),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.primary,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              SizedBox(
                                width: 60,
                                child: Text(
                                  '${calories.isFinite ? calories.round() : 0}',
                                  textAlign: TextAlign.right,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
