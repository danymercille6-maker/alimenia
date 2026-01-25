class GeneratedRecipe {
  final String title;
  final String difficulty;
  final int prepTime;
  final int cookingTime;
  final int calories;
  final int healthScore;
  final String matchReason;
  final String chefTip;
  final List<RecipeStep> steps;
  final List<UsedIngredient> usedIngredients;
  final List<IgnoredIngredient> ignoredIngredients;

  GeneratedRecipe({
    required this.title,
    required this.difficulty,
    required this.prepTime,
    required this.cookingTime,
    required this.calories,
    required this.healthScore,
    required this.matchReason,
    required this.chefTip,
    required this.steps,
    required this.usedIngredients,
    required this.ignoredIngredients,
  });

  // Le Constructeur Blindé (Factory)
  factory GeneratedRecipe.fromJson(Map<String, dynamic> json) {
    return GeneratedRecipe(
      // Valeurs par défaut si l'IA oublie un champ
      title: json['recipe_name']?.toString() ?? 'Recette sans titre',
      difficulty: json['difficulty']?.toString() ?? 'Moyen',

      // Sécurité pour les nombres (gère "15" et 15)
      prepTime: _parseInt(json['prep_time_minutes']),
      cookingTime: _parseInt(json['cooking_time_minutes']),
      calories: _parseInt(json['calories_estimate']),
      healthScore: _parseInt(json['health_score']),

      matchReason: json['match_reason']?.toString() ??
          'Une recette adaptée à vos ingrédients.',
      chefTip: json['chef_tip']?.toString() ?? 'Bon appétit !',

      // Parsing des listes (Gère les nulls et les erreurs de type)
      steps: (json['steps'] as List<dynamic>?)
              ?.map((e) => RecipeStep(description: e.toString()))
              .toList() ??
          [],

      usedIngredients: (json['ingredients_used'] as List<dynamic>?)
              ?.map((e) => UsedIngredient.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],

      ignoredIngredients: (json['ingredients_ignored'] as List<dynamic>?)
              ?.map((e) => IgnoredIngredient.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  // Helper pour parser les int sans crasher
  static int _parseInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }
}

// --- SOUS-CLASSES ---

class UsedIngredient {
  final String name;
  final String quantity;
  final String modification; // ex: "coupé en dés"

  UsedIngredient({
    required this.name,
    required this.quantity,
    required this.modification,
  });

  factory UsedIngredient.fromJson(Map<String, dynamic> json) {
    return UsedIngredient(
      name: json['name']?.toString() ?? 'Inconnu',
      quantity: json['quantity']?.toString() ?? '',
      modification: json['state_modification']?.toString() ?? '',
    );
  }
}

class IgnoredIngredient {
  final String name;
  final String reason;

  IgnoredIngredient({required this.name, required this.reason});

  factory IgnoredIngredient.fromJson(Map<String, dynamic> json) {
    return IgnoredIngredient(
      name: json['name']?.toString() ?? 'Inconnu',
      reason: json['reason']?.toString() ?? 'Non utilisé',
    );
  }
}

class RecipeStep {
  final String description;

  RecipeStep({required this.description});
}

