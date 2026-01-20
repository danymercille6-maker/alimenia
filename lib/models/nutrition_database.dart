// lib/nutrition_database.dart

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:sqflite/sqflite.dart' if (dart.library.html) '../utils/sqflite_stub.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'nutrition_model.dart';

class NutritionDatabase {
  static NutritionDatabase? _instance;
  static Database? _database;
  static SharedPreferences? _prefs;
  static const String _consumedFoodsKey = 'consumed_foods';

  // Constructeur privé
  NutritionDatabase._internal();

  // Singleton getter
  static NutritionDatabase get instance {
    _instance ??= NutritionDatabase._internal();
    return _instance!;
  }

  // Getter pour la base de données (mobile/desktop) ou SharedPreferences (web)
  Future<Database?> get database async {
    if (kIsWeb) return null;
    _database ??= await _initDatabase();
    return _database;
  }

  // Initialiser SharedPreferences pour le web
  Future<void> _initWebStorage() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  // Initialisation de la base de données SQLite (mobile/desktop uniquement)
  Future<Database> _initDatabase() async {
    if (kIsWeb) throw UnsupportedError('SQLite not available on web');
    // ignore: avoid_dynamic_calls
    final dbPath = await getDatabasesPath();
    final path = '$dbPath/nutrition.db';
    return await openDatabase(path, version: 1, onCreate: _onCreate);
  }

  // Création de la table SQLite
  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE consumed_foods(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        food_name TEXT NOT NULL,
        quantity REAL NOT NULL,
        consumed_at INTEGER NOT NULL,
        meal_type TEXT NOT NULL,
        calories REAL NOT NULL,
        proteins REAL NOT NULL,
        carbs REAL NOT NULL,
        fats REAL NOT NULL,
        fiber REAL NOT NULL,
        sugar REAL NOT NULL,
        sodium REAL NOT NULL
      )
    ''');
  }

  // Récupérer les aliments depuis SharedPreferences (web)
  Future<List<ConsumedFood>> _getFoodsFromPrefs() async {
    await _initWebStorage();
    final String? jsonString = _prefs!.getString(_consumedFoodsKey);
    if (jsonString == null || jsonString.isEmpty) return [];
    final List<dynamic> jsonList = jsonDecode(jsonString);
    return jsonList.map((json) => ConsumedFood.fromMap(json as Map<String, dynamic>)).toList();
  }

  // Sauvegarder les aliments dans SharedPreferences (web)
  Future<void> _saveFoodsToPrefs(List<ConsumedFood> foods) async {
    await _initWebStorage();
    final List<Map<String, dynamic>> jsonList = foods.map((f) => f.toMap()).toList();
    await _prefs!.setString(_consumedFoodsKey, jsonEncode(jsonList));
  }

  // Insérer un aliment consommé
  Future<int> insertConsumedFood(ConsumedFood food) async {
    if (kIsWeb) {
      final foods = await _getFoodsFromPrefs();
      foods.add(food);
      await _saveFoodsToPrefs(foods);
      return foods.length;
    } else {
      final db = await database;
      return await db!.insert('consumed_foods', food.toSqliteMap());
    }
  }

  // Récupérer tous les aliments consommés
  Future<List<ConsumedFood>> getConsumedFoods() async {
    if (kIsWeb) {
      final foods = await _getFoodsFromPrefs();
      foods.sort((a, b) => b.consumedAt.compareTo(a.consumedAt));
      return foods;
    } else {
      final db = await database;
      final List<Map<String, dynamic>> maps = await db!.query(
        'consumed_foods',
        orderBy: 'consumed_at DESC',
      );
      return List.generate(maps.length, (i) => ConsumedFood.fromSqliteMap(maps[i]));
    }
  }

  // Récupérer les aliments par plage de dates
  Future<List<ConsumedFood>> getConsumedFoodsByDateRange(
    DateTime start,
    DateTime end,
  ) async {
    if (kIsWeb) {
      final foods = await _getFoodsFromPrefs();
      return foods.where((food) {
        return food.consumedAt.isAfter(start.subtract(const Duration(seconds: 1))) &&
               food.consumedAt.isBefore(end.add(const Duration(seconds: 1)));
      }).toList()..sort((a, b) => b.consumedAt.compareTo(a.consumedAt));
    } else {
      final db = await database;
      final List<Map<String, dynamic>> maps = await db!.query(
        'consumed_foods',
        where: 'consumed_at >= ? AND consumed_at <= ?',
        whereArgs: [start.millisecondsSinceEpoch, end.millisecondsSinceEpoch],
        orderBy: 'consumed_at DESC',
      );
      return List.generate(maps.length, (i) => ConsumedFood.fromSqliteMap(maps[i]));
    }
  }

  // Supprimer un aliment consommé
  Future<bool> deleteConsumedFood({
    required String foodName,
    required DateTime consumedAt,
    required String mealType,
  }) async {
    try {
      if (kIsWeb) {
        final foods = await _getFoodsFromPrefs();
        final initialLength = foods.length;
        foods.removeWhere((food) =>
          food.foodName == foodName &&
          food.consumedAt.millisecondsSinceEpoch == consumedAt.millisecondsSinceEpoch &&
          food.mealType == mealType
        );
        if (foods.length < initialLength) {
          await _saveFoodsToPrefs(foods);
          return true;
        }
        return false;
      } else {
        final db = await database;
        final timestamp = consumedAt.millisecondsSinceEpoch;
        int result = await db!.delete(
          'consumed_foods',
          where: 'food_name = ? AND consumed_at = ? AND meal_type = ?',
          whereArgs: [foodName, timestamp, mealType],
        );
        return result > 0;
      }
    } catch (e) {
      print('Erreur lors de la suppression: $e');
      return false;
    }
  }

  // Supprimer par ID (web: utilise l'index de la liste)
  Future<bool> deleteConsumedFoodById(int id) async {
    try {
      if (kIsWeb) {
        final foods = await _getFoodsFromPrefs();
        if (id >= 0 && id < foods.length) {
          foods.removeAt(id);
          await _saveFoodsToPrefs(foods);
          return true;
        }
        return false;
      } else {
        final db = await database;
        int result = await db!.delete(
          'consumed_foods',
          where: 'id = ?',
          whereArgs: [id],
        );
        return result > 0;
      }
    } catch (e) {
      print('Erreur lors de la suppression par ID: $e');
      return false;
    }
  }

  // Calculer les statistiques nutritionnelles
  Future<Map<String, dynamic>> getNutritionStats(
    DateTime start,
    DateTime end,
  ) async {
    List<ConsumedFood> foods = await getConsumedFoodsByDateRange(start, end);

    if (foods.isEmpty) {
      return {
        'totalDays': 0,
        'totalCalories': 0.0,
        'averageCalories': 0.0,
        'mostConsumedFood': 'Aucun',
        'nutritionBreakdown': const NutritionData(),
      };
    }

    // Calculer les statistiques
    Map<String, int> foodCounts = {};
    NutritionData totalNutrition = const NutritionData();
    Set<String> activeDays = {};

    for (ConsumedFood food in foods) {
      foodCounts[food.foodName] = (foodCounts[food.foodName] ?? 0) + 1;
      totalNutrition = totalNutrition + food.nutrition;
      activeDays.add(
        '${food.consumedAt.year}-${food.consumedAt.month}-${food.consumedAt.day}',
      );
    }

    String mostConsumedFood = 'Aucun';
    if (foodCounts.isNotEmpty) {
      mostConsumedFood = foodCounts.entries
          .reduce((a, b) => a.value > b.value ? a : b)
          .key;
    }

    return {
      'totalDays': activeDays.length,
      'totalCalories': totalNutrition.calories,
      'averageCalories': activeDays.isNotEmpty
          ? totalNutrition.calories / activeDays.length
          : 0.0,
      'mostConsumedFood': mostConsumedFood,
      'nutritionBreakdown': totalNutrition,
    };
  }

  // Obtenir les données nutritionnelles hebdomadaires
  Future<List<NutritionData>> getWeeklyNutrition(DateTime weekStart) async {
    List<NutritionData> weekData = [];

    for (int i = 0; i < 7; i++) {
      DateTime day = weekStart.add(Duration(days: i));
      DateTime nextDay = day.add(const Duration(days: 1));

      List<ConsumedFood> dayFoods = await getConsumedFoodsByDateRange(
        day,
        nextDay,
      );

      NutritionData dayTotal = const NutritionData();
      for (ConsumedFood food in dayFoods) {
        dayTotal = dayTotal + food.nutrition;
      }

      weekData.add(dayTotal);
    }

    return weekData;
  }

  // Base de données statique des aliments
  static const Map<String, FoodItem> _foods = {
    'pomme': FoodItem(
      name: 'Pomme',
      category: 'Fruits',
      nutritionPer100g: NutritionData(
        calories: 52,
        proteins: 0.3,
        carbs: 14,
        fats: 0.2,
        fiber: 2.4,
        sugar: 10,
        sodium: 1,
      ),
    ),
    'banane': FoodItem(
      name: 'Banane',
      category: 'Fruits',
      nutritionPer100g: NutritionData(
        calories: 89,
        proteins: 1.1,
        carbs: 23,
        fats: 0.3,
        fiber: 2.6,
        sugar: 12,
        sodium: 1,
      ),
    ),
    'orange': FoodItem(
      name: 'Orange',
      category: 'Fruits',
      nutritionPer100g: NutritionData(
        calories: 47,
        proteins: 0.9,
        carbs: 12,
        fats: 0.1,
        fiber: 2.4,
        sugar: 9,
        sodium: 0,
      ),
    ),
    'carotte': FoodItem(
      name: 'Carotte',
      category: 'Légumes',
      nutritionPer100g: NutritionData(
        calories: 41,
        proteins: 0.9,
        carbs: 10,
        fats: 0.2,
        fiber: 2.8,
        sugar: 5,
        sodium: 69,
      ),
    ),
    'brocoli': FoodItem(
      name: 'Brocoli',
      category: 'Légumes',
      nutritionPer100g: NutritionData(
        calories: 34,
        proteins: 2.8,
        carbs: 7,
        fats: 0.4,
        fiber: 2.6,
        sugar: 1.5,
        sodium: 33,
      ),
    ),
    'poulet': FoodItem(
      name: 'Blanc de poulet',
      category: 'Viandes',
      nutritionPer100g: NutritionData(
        calories: 165,
        proteins: 31,
        carbs: 0,
        fats: 3.6,
        fiber: 0,
        sugar: 0,
        sodium: 74,
      ),
    ),
    'saumon': FoodItem(
      name: 'Saumon',
      category: 'Poissons',
      nutritionPer100g: NutritionData(
        calories: 208,
        proteins: 22,
        carbs: 0,
        fats: 13,
        fiber: 0,
        sugar: 0,
        sodium: 59,
      ),
    ),
    'oeuf': FoodItem(
      name: 'Œuf entier',
      category: 'Œufs',
      nutritionPer100g: NutritionData(
        calories: 155,
        proteins: 13,
        carbs: 1.1,
        fats: 11,
        fiber: 0,
        sugar: 1.1,
        sodium: 124,
      ),
    ),
    'riz': FoodItem(
      name: 'Riz blanc cuit',
      category: 'Céréales',
      nutritionPer100g: NutritionData(
        calories: 130,
        proteins: 2.7,
        carbs: 28,
        fats: 0.3,
        fiber: 0.4,
        sugar: 0.05,
        sodium: 1,
      ),
    ),
    'pates': FoodItem(
      name: 'Pâtes cuites',
      category: 'Céréales',
      nutritionPer100g: NutritionData(
        calories: 131,
        proteins: 5,
        carbs: 25,
        fats: 1.1,
        fiber: 1.8,
        sugar: 0.56,
        sodium: 1,
      ),
    ),
    'pain': FoodItem(
      name: 'Pain complet',
      category: 'Céréales',
      nutritionPer100g: NutritionData(
        calories: 247,
        proteins: 13,
        carbs: 41,
        fats: 4.2,
        fiber: 7,
        sugar: 6,
        sodium: 550,
      ),
    ),
    'lait': FoodItem(
      name: 'Lait entier',
      category: 'Laitiers',
      nutritionPer100g: NutritionData(
        calories: 61,
        proteins: 3.2,
        carbs: 4.8,
        fats: 3.3,
        fiber: 0,
        sugar: 4.8,
        sodium: 44,
      ),
    ),
    'yaourt': FoodItem(
      name: 'Yaourt nature',
      category: 'Laitiers',
      nutritionPer100g: NutritionData(
        calories: 61,
        proteins: 10,
        carbs: 4.7,
        fats: 0.4,
        fiber: 0,
        sugar: 4.7,
        sodium: 46,
      ),
    ),
    'fromage': FoodItem(
      name: 'Fromage cheddar',
      category: 'Laitiers',
      nutritionPer100g: NutritionData(
        calories: 403,
        proteins: 25,
        carbs: 1.3,
        fats: 33,
        fiber: 0,
        sugar: 0.5,
        sodium: 621,
      ),
    ),
    'haricots': FoodItem(
      name: 'Haricots rouges cuits',
      category: 'Légumineuses',
      nutritionPer100g: NutritionData(
        calories: 127,
        proteins: 8.7,
        carbs: 23,
        fats: 0.5,
        fiber: 6.4,
        sugar: 0.32,
        sodium: 2,
      ),
    ),
    'lentilles': FoodItem(
      name: 'Lentilles cuites',
      category: 'Légumineuses',
      nutritionPer100g: NutritionData(
        calories: 116,
        proteins: 9,
        carbs: 20,
        fats: 0.4,
        fiber: 7.9,
        sugar: 1.8,
        sodium: 2,
      ),
    ),
    'amandes': FoodItem(
      name: 'Amandes',
      category: 'Fruits à coque',
      nutritionPer100g: NutritionData(
        calories: 579,
        proteins: 21,
        carbs: 22,
        fats: 50,
        fiber: 12,
        sugar: 4.4,
        sodium: 1,
      ),
    ),
    'huile_olive': FoodItem(
      name: 'Huile d\'olive',
      category: 'Matières grasses',
      nutritionPer100g: NutritionData(
        calories: 884,
        proteins: 0,
        carbs: 0,
        fats: 100,
        fiber: 0,
        sugar: 0,
        sodium: 2,
      ),
    ),
  };

  static FoodItem? findFood(String name) {
    String normalizedName = _normalizeString(name);

    if (_foods.containsKey(normalizedName)) {
      return _foods[normalizedName];
    }

    for (String key in _foods.keys) {
      if (key.contains(normalizedName) || normalizedName.contains(key)) {
        return _foods[key];
      }
    }

    for (FoodItem food in _foods.values) {
      if (_normalizeString(food.name).contains(normalizedName)) {
        return food;
      }
    }

    return null;
  }

  static List<FoodItem> getFoodsByCategory(String category) {
    return _foods.values.where((food) => food.category == category).toList();
  }

  static List<String> getCategories() {
    return _foods.values.map((food) => food.category).toSet().toList()..sort();
  }

  static List<FoodItem> getAllFoods() {
    return _foods.values.toList()..sort((a, b) => a.name.compareTo(b.name));
  }

  static List<FoodItem> searchFoods(String query) {
    if (query.isEmpty) return [];

    String normalizedQuery = _normalizeString(query);
    List<FoodItem> results = [];

    for (FoodItem food in _foods.values) {
      String normalizedFoodName = _normalizeString(food.name);
      if (normalizedFoodName.contains(normalizedQuery)) {
        results.add(food);
      }
    }

    results.sort((a, b) {
      String normalizedA = _normalizeString(a.name);
      String normalizedB = _normalizeString(b.name);

      if (normalizedA.startsWith(normalizedQuery) &&
          !normalizedB.startsWith(normalizedQuery)) {
        return -1;
      } else if (!normalizedA.startsWith(normalizedQuery) &&
          normalizedB.startsWith(normalizedQuery)) {
        return 1;
      } else {
        return a.name.compareTo(b.name);
      }
    });

    return results;
  }

  static NutritionData calculateNutritionForQuantity(
    FoodItem food,
    double grams,
  ) {
    double multiplier = grams / 100.0;
    return food.nutritionPer100g * multiplier;
  }

  static String _normalizeString(String input) {
    return input
        .toLowerCase()
        .replaceAll(RegExp(r'[àáâãäå]'), 'a')
        .replaceAll(RegExp(r'[èéêë]'), 'e')
        .replaceAll(RegExp(r'[ìíîï]'), 'i')
        .replaceAll(RegExp(r'[òóôõö]'), 'o')
        .replaceAll(RegExp(r'[ùúûü]'), 'u')
        .replaceAll(RegExp(r'[ý]'), 'y')
        .replaceAll(RegExp(r'[ç]'), 'c')
        .replaceAll(RegExp(r'[ñ]'), 'n')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }
}
