// lib/nutrition_service.dart

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/nutrition_database.dart';
import '../models/nutrition_model.dart';

class NutritionService {
  static const String _consumedFoodsKey = 'consumed_foods';
  static const String _nutritionGoalsKey = 'nutrition_goals';
  static const String _userProfileKey = 'user_profile';

  // Notifier pour signaler quand des données nutritionnelles sont ajoutées
  static final ValueNotifier<bool> nutritionDataUpdated = ValueNotifier<bool>(false);

  // NOUVELLE MÉTHODE : Ajouter une recette complète avec ses valeurs nutritionnelles
  static Future<void> addRecipeNutrition({
    required String recipeName,
    required String mealType,
    required double calories,
    required double proteins,
    required double carbs,
    required double fats,
    DateTime? consumedAt,
  }) async {
    final nutrition = NutritionData(
      calories: calories,
      proteins: proteins,
      carbs: carbs,
      fats: fats,
      fiber: 0,
      sodium: 0,
    );

    final now = consumedAt ?? DateTime.now();
    // Normaliser la date à minuit pour éviter les problèmes de comparaison
    final normalizedDate = DateTime(now.year, now.month, now.day);

    final consumedFood = ConsumedFood(
      foodName: recipeName,
      quantity: 1.0,
      nutrition: nutrition,
      consumedAt: normalizedDate,
      mealType: mealType,
    );

    debugPrint('💾 NutritionService.addRecipeNutrition:');
    debugPrint('   - Aliment: $recipeName');
    debugPrint('   - Date: ${normalizedDate.toString()}');
    debugPrint('   - Repas: $mealType');
    debugPrint('   - Calories: $calories');

    await addConsumedFood(consumedFood);
    // La notification est déjà faite dans addConsumedFood
    
    debugPrint('✅ Aliment ajouté avec succès');
  }

  static Future<void> addConsumedFood(ConsumedFood food) async {
    final prefs = await SharedPreferences.getInstance();
    List<ConsumedFood> consumedFoods = await getConsumedFoods();
    
    debugPrint('💾 addConsumedFood - AVANT:');
    debugPrint('   - Nombre d\'aliments existants: ${consumedFoods.length}');
    debugPrint('   - Aliment à ajouter: ${food.foodName}');
    debugPrint('   - Date: ${food.consumedAt.toString()}');
    debugPrint('   - Calories: ${food.nutrition.calories}');
    
    consumedFoods.add(food);
    List<String> foodsJson =
        consumedFoods.map((food) => jsonEncode(food.toMap())).toList();
    await prefs.setStringList(_consumedFoodsKey, foodsJson);
    
    debugPrint('💾 addConsumedFood - APRÈS:');
    debugPrint('   - Nombre d\'aliments total: ${consumedFoods.length}');
    
    // Vérifier que c'est bien sauvegardé
    final verify = await getConsumedFoods();
    debugPrint('   - Vérification: ${verify.length} aliments dans SharedPreferences');
    
    // Notifier que les données ont été mises à jour
    nutritionDataUpdated.value = !nutritionDataUpdated.value;
    debugPrint('   - Notification envoyée: ${nutritionDataUpdated.value}');
  }

  static Future<List<ConsumedFood>> getConsumedFoods() async {
    final prefs = await SharedPreferences.getInstance();
    List<String>? foodsJson = prefs.getStringList(_consumedFoodsKey);
    if (foodsJson == null) return [];
    return foodsJson
        .map((json) => ConsumedFood.fromMap(jsonDecode(json)))
        .toList();
  }

  static Future<List<ConsumedFood>> getConsumedFoodsForDate(
    DateTime date,
  ) async {
    // Normaliser la date à minuit pour la comparaison
    final normalizedDate = DateTime(date.year, date.month, date.day);
    
    List<ConsumedFood> allFoods = await getConsumedFoods();
    final filtered = allFoods.where((food) {
      final foodDate = DateTime(
        food.consumedAt.year,
        food.consumedAt.month,
        food.consumedAt.day,
      );
      return foodDate.isAtSameMomentAs(normalizedDate);
    }).toList();
    
    debugPrint('📅 getConsumedFoodsForDate:');
    debugPrint('   - Date recherchée: ${normalizedDate.toString()}');
    debugPrint('   - Total aliments: ${allFoods.length}');
    debugPrint('   - Aliments trouvés: ${filtered.length}');
    
    return filtered;
  }

  static Future<List<ConsumedFood>> getConsumedFoodsForMeal(
    DateTime date,
    String mealType,
  ) async {
    List<ConsumedFood> dayFoods = await getConsumedFoodsForDate(date);
    return dayFoods.where((food) => food.mealType == mealType).toList();
  }

  static Future<NutritionData> getDailyNutrition(DateTime date) async {
    debugPrint('📊 getDailyNutrition appelé pour: ${date.toString()}');
    List<ConsumedFood> dayFoods = await getConsumedFoodsForDate(date);
    
    debugPrint('📊 getDailyNutrition:');
    debugPrint('   - Aliments trouvés pour cette date: ${dayFoods.length}');
    for (var food in dayFoods) {
      debugPrint('     • ${food.foodName}: ${food.nutrition.calories} kcal');
    }
    
    NutritionData total = const NutritionData();
    for (ConsumedFood food in dayFoods) {
      total = total + food.nutrition;
    }
    
    debugPrint('📊 Total calculé:');
    debugPrint('   - Calories: ${total.calories}');
    debugPrint('   - Protéines: ${total.proteins}g');
    debugPrint('   - Glucides: ${total.carbs}g');
    debugPrint('   - Lipides: ${total.fats}g');
    
    return total;
  }

  static Future<NutritionData> getMealNutrition(
    DateTime date,
    String mealType,
  ) async {
    List<ConsumedFood> mealFoods = await getConsumedFoodsForMeal(
      date,
      mealType,
    );
    NutritionData total = const NutritionData();
    for (ConsumedFood food in mealFoods) {
      total = total + food.nutrition;
    }
    return total;
  }

  static Future<void> removeConsumedFood(ConsumedFood foodToRemove) async {
    final prefs = await SharedPreferences.getInstance();
    List<ConsumedFood> consumedFoods = await getConsumedFoods();
    consumedFoods.removeWhere(
      (food) =>
          food.foodName == foodToRemove.foodName &&
          food.consumedAt == foodToRemove.consumedAt &&
          food.mealType == foodToRemove.mealType,
    );
    List<String> foodsJson =
        consumedFoods.map((food) => jsonEncode(food.toMap())).toList();
    await prefs.setStringList(_consumedFoodsKey, foodsJson);
  }

  static Future<void> saveNutritionGoals(NutritionGoals goals) async {
    final prefs = await SharedPreferences.getInstance();
    String goalsJson = jsonEncode(goals.toMap());
    await prefs.setString(_nutritionGoalsKey, goalsJson);
  }

  static Future<NutritionGoals> getNutritionGoals() async {
    final prefs = await SharedPreferences.getInstance();
    String? goalsJson = prefs.getString(_nutritionGoalsKey);
    if (goalsJson == null) return const NutritionGoals();
    return NutritionGoals.fromMap(jsonDecode(goalsJson));
  }

  static Future<void> saveUserProfile(Map<String, dynamic> profile) async {
    final prefs = await SharedPreferences.getInstance();
    String profileJson = jsonEncode(profile);
    await prefs.setString(_userProfileKey, profileJson);
  }

  static Future<Map<String, dynamic>?> getUserProfile() async {
    final prefs = await SharedPreferences.getInstance();
    String? profileJson = prefs.getString(_userProfileKey);
    if (profileJson == null) return null;
    return jsonDecode(profileJson);
  }

  static Future<void> addFoodFromInventory(
    String foodName,
    double grams,
    String mealType,
  ) async {
    FoodItem? food = NutritionDatabase.findFood(foodName);
    if (food != null) {
      NutritionData nutrition = NutritionDatabase.calculateNutritionForQuantity(
        food,
        grams,
      );
      ConsumedFood consumedFood = ConsumedFood(
        foodName: food.name,
        quantity: grams,
        nutrition: nutrition,
        consumedAt: DateTime.now(),
        mealType: mealType,
      );
      await addConsumedFood(consumedFood);
    }
  }

  static Future<List<NutritionData>> getWeeklyNutrition(
    DateTime startDate,
  ) async {
    List<NutritionData> weekData = [];
    for (int i = 0; i < 7; i++) {
      DateTime date = startDate.add(Duration(days: i));
      NutritionData dayNutrition = await getDailyNutrition(date);
      weekData.add(dayNutrition);
    }
    return weekData;
  }

  static Future<NutritionData> getWeeklyAverage(DateTime startDate) async {
    List<NutritionData> weekData = await getWeeklyNutrition(startDate);
    if (weekData.isEmpty) return const NutritionData();
    NutritionData total = const NutritionData();
    for (NutritionData day in weekData) {
      total = total + day;
    }
    return total * (1.0 / weekData.length);
  }

  static Future<Map<String, double>> getDailyGoalProgress(DateTime date) async {
    NutritionData consumed = await getDailyNutrition(date);
    NutritionGoals goals = await getNutritionGoals();
    return {
      'calories': (consumed.calories / goals.caloriesGoal) * 100,
      'proteins': (consumed.proteins / goals.proteinsGoal) * 100,
      'carbs': (consumed.carbs / goals.carbsGoal) * 100,
      'fats': (consumed.fats / goals.fatsGoal) * 100,
      'fiber': (consumed.fiber / goals.fiberGoal) * 100,
      'sodium': (consumed.sodium / goals.sodiumLimit) * 100,
    };
  }

  static Future<double> getRemainingCalories(DateTime date) async {
    NutritionData consumed = await getDailyNutrition(date);
    NutritionGoals goals = await getNutritionGoals();
    return goals.caloriesGoal - consumed.calories;
  }

  static Future<void> clearDataForDate(DateTime date) async {
    final prefs = await SharedPreferences.getInstance();
    List<ConsumedFood> allFoods = await getConsumedFoods();
    allFoods.removeWhere(
      (food) =>
          food.consumedAt.year == date.year &&
          food.consumedAt.month == date.month &&
          food.consumedAt.day == date.day,
    );
    List<String> foodsJson =
        allFoods.map((food) => jsonEncode(food.toMap())).toList();
    await prefs.setStringList(_consumedFoodsKey, foodsJson);
  }

  static Future<Map<String, dynamic>> getNutritionStats(
    DateTime startDate,
    DateTime endDate,
  ) async {
    List<ConsumedFood> allFoods = await getConsumedFoods();
    List<ConsumedFood> periodFoods = allFoods
        .where(
          (food) =>
              food.consumedAt.isAfter(
                startDate.subtract(const Duration(days: 1)),
              ) &&
              food.consumedAt.isBefore(endDate.add(const Duration(days: 1))),
        )
        .toList();

    if (periodFoods.isEmpty) {
      return {
        'totalDays': 0,
        'averageCalories': 0.0,
        'totalCalories': 0.0,
        'mostConsumedFood': 'Aucun',
        'nutritionBreakdown': const NutritionData(),
      };
    }

    NutritionData totalNutrition = const NutritionData();
    Map<String, int> foodCounts = {};

    for (ConsumedFood food in periodFoods) {
      totalNutrition = totalNutrition + food.nutrition;
      foodCounts[food.foodName] = (foodCounts[food.foodName] ?? 0) + 1;
    }

    Set<String> uniqueDays = periodFoods
        .map(
          (food) =>
              '${food.consumedAt.year}-${food.consumedAt.month}-${food.consumedAt.day}',
        )
        .toSet();

    String mostConsumedFood = 'Aucun';
    int maxCount = 0;
    foodCounts.forEach((food, count) {
      if (count > maxCount) {
        maxCount = count;
        mostConsumedFood = food;
      }
    });

    return {
      'totalDays': uniqueDays.length,
      'averageCalories': uniqueDays.isNotEmpty
          ? totalNutrition.calories / uniqueDays.length
          : 0.0,
      'totalCalories': totalNutrition.calories,
      'mostConsumedFood': mostConsumedFood,
      'nutritionBreakdown': totalNutrition,
    };
  }
}
