// models/nutrition_model.dart

class NutritionData {
  final double calories;
  final double proteins; // grammes
  final double carbs; // grammes
  final double fats; // grammes
  final double fiber; // grammes
  final double sugar; // grammes
  final double sodium; // milligrammes

  const NutritionData({
    this.calories = 0.0,
    this.proteins = 0.0,
    this.carbs = 0.0,
    this.fats = 0.0,
    this.fiber = 0.0,
    this.sugar = 0.0,
    this.sodium = 0.0,
  });

  // Conversion depuis Map (pour SharedPreferences)
  factory NutritionData.fromMap(Map<String, dynamic> map) {
    return NutritionData(
      calories: (map['calories'] as num?)?.toDouble() ?? 0.0,
      proteins: (map['proteins'] as num?)?.toDouble() ?? 0.0,
      carbs: (map['carbs'] as num?)?.toDouble() ?? 0.0,
      fats: (map['fats'] as num?)?.toDouble() ?? 0.0,
      fiber: (map['fiber'] as num?)?.toDouble() ?? 0.0,
      sugar: (map['sugar'] as num?)?.toDouble() ?? 0.0,
      sodium: (map['sodium'] as num?)?.toDouble() ?? 0.0,
    );
  }

  // Conversion vers Map (pour SharedPreferences)
  Map<String, dynamic> toMap() {
    return {
      'calories': calories,
      'proteins': proteins,
      'carbs': carbs,
      'fats': fats,
      'fiber': fiber,
      'sugar': sugar,
      'sodium': sodium,
    };
  }

  // Opérateur + pour additionner les valeurs nutritionnelles
  NutritionData operator +(NutritionData other) {
    return NutritionData(
      calories: calories + other.calories,
      proteins: proteins + other.proteins,
      carbs: carbs + other.carbs,
      fats: fats + other.fats,
      fiber: fiber + other.fiber,
      sugar: sugar + other.sugar,
      sodium: sodium + other.sodium,
    );
  }

  // Multiplication par une quantité (pour les portions)
  NutritionData operator *(double multiplier) {
    return NutritionData(
      calories: calories * multiplier,
      proteins: proteins * multiplier,
      carbs: carbs * multiplier,
      fats: fats * multiplier,
      fiber: fiber * multiplier,
      sugar: sugar * multiplier,
      sodium: sodium * multiplier,
    );
  }
}

class FoodItem {
  final String name;
  final NutritionData nutritionPer100g;
  final String category;

  const FoodItem({
    required this.name,
    required this.nutritionPer100g,
    this.category = 'Autre',
  });

  factory FoodItem.fromMap(Map<String, dynamic> map) {
    return FoodItem(
      name: map['name'] ?? '',
      nutritionPer100g: NutritionData.fromMap(map['nutrition'] ?? {}),
      category: map['category'] ?? 'Autre',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'nutrition': nutritionPer100g.toMap(),
      'category': category,
    };
  }
}

class ConsumedFood {
  final String foodName;
  final double quantity; // en grammes
  final NutritionData nutrition;
  final DateTime consumedAt;
  final String mealType; // 'petit-déjeuner', 'déjeuner', 'dîner', 'collation'

  ConsumedFood({
    required this.foodName,
    required this.quantity,
    required this.nutrition,
    required this.consumedAt,
    required this.mealType,
  });

  factory ConsumedFood.fromMap(Map<String, dynamic> map) {
    return ConsumedFood(
      foodName: map['foodName'] ?? '',
      quantity: (map['quantity'] as num?)?.toDouble() ?? 0.0,
      nutrition: NutritionData.fromMap(map['nutrition'] ?? {}),
      consumedAt: DateTime.parse(
        map['consumedAt'] ?? DateTime.now().toIso8601String(),
      ),
      mealType: map['mealType'] ?? 'collation',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'foodName': foodName,
      'quantity': quantity,
      'nutrition': nutrition.toMap(),
      'consumedAt': consumedAt.toIso8601String(),
      'mealType': mealType,
    };
  }

  // Conversion vers format SQLite (colonnes plates)
  Map<String, dynamic> toSqliteMap() {
    return {
      'food_name': foodName,
      'quantity': quantity,
      'consumed_at': consumedAt.millisecondsSinceEpoch,
      'meal_type': mealType,
      'calories': nutrition.calories,
      'proteins': nutrition.proteins,
      'carbs': nutrition.carbs,
      'fats': nutrition.fats,
      'fiber': nutrition.fiber,
      'sugar': nutrition.sugar,
      'sodium': nutrition.sodium,
    };
  }

  // Conversion depuis format SQLite (colonnes plates)
  factory ConsumedFood.fromSqliteMap(Map<String, dynamic> map) {
    return ConsumedFood(
      foodName: map['food_name'] ?? '',
      quantity: (map['quantity'] as num?)?.toDouble() ?? 0.0,
      nutrition: NutritionData(
        calories: (map['calories'] as num?)?.toDouble() ?? 0.0,
        proteins: (map['proteins'] as num?)?.toDouble() ?? 0.0,
        carbs: (map['carbs'] as num?)?.toDouble() ?? 0.0,
        fats: (map['fats'] as num?)?.toDouble() ?? 0.0,
        fiber: (map['fiber'] as num?)?.toDouble() ?? 0.0,
        sugar: (map['sugar'] as num?)?.toDouble() ?? 0.0,
        sodium: (map['sodium'] as num?)?.toDouble() ?? 0.0,
      ),
      consumedAt: DateTime.fromMillisecondsSinceEpoch(
        (map['consumed_at'] as num?)?.toInt() ?? DateTime.now().millisecondsSinceEpoch,
      ),
      mealType: map['meal_type'] ?? 'collation',
    );
  }
}

class NutritionGoals {
  final double caloriesGoal;
  final double proteinsGoal;
  final double carbsGoal;
  final double fatsGoal;
  final double fiberGoal;
  final double sodiumLimit;

  const NutritionGoals({
    this.caloriesGoal = 2000.0,
    this.proteinsGoal = 150.0,
    this.carbsGoal = 250.0,
    this.fatsGoal = 67.0,
    this.fiberGoal = 25.0,
    this.sodiumLimit = 2300.0,
  });

  factory NutritionGoals.fromMap(Map<String, dynamic> map) {
    return NutritionGoals(
      caloriesGoal: (map['caloriesGoal'] as num?)?.toDouble() ?? 2000.0,
      proteinsGoal: (map['proteinsGoal'] as num?)?.toDouble() ?? 150.0,
      carbsGoal: (map['carbsGoal'] as num?)?.toDouble() ?? 250.0,
      fatsGoal: (map['fatsGoal'] as num?)?.toDouble() ?? 67.0,
      fiberGoal: (map['fiberGoal'] as num?)?.toDouble() ?? 25.0,
      sodiumLimit: (map['sodiumLimit'] as num?)?.toDouble() ?? 2300.0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'caloriesGoal': caloriesGoal,
      'proteinsGoal': proteinsGoal,
      'carbsGoal': carbsGoal,
      'fatsGoal': fatsGoal,
      'fiberGoal': fiberGoal,
      'sodiumLimit': sodiumLimit,
    };
  }

  // Calcul automatique basé sur l'âge, sexe, poids, taille, activité
  factory NutritionGoals.calculateForUser({
    required int age,
    required String gender, // 'M' ou 'F'
    required double weight, // kg
    required double height, // cm
    required String
    activityLevel, // 'sedentary', 'light', 'moderate', 'active', 'very_active'
  }) {
    // Calcul BMR (Basal Metabolic Rate) avec formule Mifflin-St Jeor
    double bmr;
    if (gender.toLowerCase() == 'm') {
      bmr = (10 * weight) + (6.25 * height) - (5 * age) + 5;
    } else {
      bmr = (10 * weight) + (6.25 * height) - (5 * age) - 161;
    }

    // Facteur d'activité
    double activityFactor;
    switch (activityLevel) {
      case 'sedentary':
        activityFactor = 1.2;
        break;
      case 'light':
        activityFactor = 1.375;
        break;
      case 'moderate':
        activityFactor = 1.55;
        break;
      case 'active':
        activityFactor = 1.725;
        break;
      case 'very_active':
        activityFactor = 1.9;
        break;
      default:
        activityFactor = 1.375;
    }

    double totalCalories = bmr * activityFactor;

    // Calcul des macronutriments (recommandations générales)
    double proteins = weight * 1.6; // 1.6g par kg de poids corporel
    double fats = totalCalories * 0.3 / 9; // 30% des calories en gras (9 cal/g)
    double carbs =
        (totalCalories - (proteins * 4) - (fats * 9)) /
        4; // Le reste en glucides (4 cal/g)

    return NutritionGoals(
      caloriesGoal: totalCalories,
      proteinsGoal: proteins,
      carbsGoal: carbs,
      fatsGoal: fats,
      fiberGoal: 14 * (totalCalories / 1000), // 14g pour 1000 calories
      sodiumLimit: 2300.0, // Recommandation standard
    );
  }
}
