import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/generated_recipe.dart'; // Assure-toi que le chemin est bon
import '../../services/nutrition_service.dart';

class RecipeResultPage extends StatelessWidget {
  final GeneratedRecipe recipe;
  final int peopleCount;

  const RecipeResultPage({
    super.key,
    required this.recipe,
    required this.peopleCount,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Recette Alimenia")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. HEADER (Titre + Score Santé)
            _buildHeader(),
            const SizedBox(height: 20),

            // 2. INFO RAPIDE (Temps / Calories)
            _buildInfoRow(),
            const Divider(height: 30),

            // 4. INGRÉDIENTS UTILISÉS
            const Text(
              "Ingrédients",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            ...recipe.usedIngredients.map((ing) => _buildIngredientTile(ing)),
            const SizedBox(height: 20),

            // 5. ÉTAPES
            const Text(
              "Préparation",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            ...recipe.steps
                .asMap()
                .entries
                .map((entry) => _buildStep(entry.key + 1, entry.value)),

            const SizedBox(height: 30),
            // 6. ASTUCE DU CHEF
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: Row(
                children: [
                  Icon(Icons.lightbulb, color: Colors.green[700]),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      "Chef : ${recipe.chefTip}",
                      style: const TextStyle(fontStyle: FontStyle.italic),
                    ),
                  ),
                ],
              ),
            )
          ],
        ),
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _saveRecipe(context),
                icon: const Icon(Icons.bookmark_add),
                label: const Text('Sauvegarder'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => _addToNutrition(context),
                icon: const Icon(Icons.insights),
                label: const Text('Comptabiliser'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          recipe.title,
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.blue.shade100,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                "Santé : ${recipe.healthScore}/10",
                style: TextStyle(
                  color: Colors.blue.shade900,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                recipe.matchReason,
                style: TextStyle(color: Colors.grey[600], fontSize: 13),
              ),
            ),
          ],
        )
      ],
    );
  }

  Widget _buildInfoRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _iconText(Icons.timer, "${recipe.prepTime + recipe.cookingTime} min"),
        _iconText(Icons.bar_chart, recipe.difficulty),
        _iconText(Icons.local_fire_department, "${recipe.calories} kcal"),
        _iconText(Icons.people, "$peopleCount"),
      ],
    );
  }

  Widget _iconText(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.grey),
        const SizedBox(width: 5),
        Text(text),
      ],
    );
  }

  Widget _buildIngredientTile(UsedIngredient ing) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          const Icon(Icons.check_circle_outline,
              size: 20, color: Colors.green),
          const SizedBox(width: 10),
          Expanded(
            child: Text(ing.name,
                style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
          Text(
            "${ing.quantity} ${ing.modification}".trim(),
            style: TextStyle(color: Colors.grey[700]),
          ),
        ],
      ),
    );
  }

  Widget _buildStep(int index, RecipeStep step) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 12,
            backgroundColor: Colors.black12,
            child: Text(
              "$index",
              style: const TextStyle(fontSize: 12, color: Colors.black),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(step.description, style: const TextStyle(height: 1.4)),
          ),
        ],
      ),
    );
  }

  Future<void> _saveRecipe(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    final savedRecipes =
        prefs.getStringList('recettes_enregistrees') ?? [];
    final content = _formatRecipeForSaving();
    if (content.trim().isEmpty) return;
    savedRecipes.add(content);
    await prefs.setStringList('recettes_enregistrees', savedRecipes);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Recette sauvegardée !')),
      );
    }
  }

  String _formatRecipeForSaving() {
    final lines = <String>[
      '**${recipe.title}**',
      'Calories : ${recipe.calories} kcal',
      'Difficulté : ${recipe.difficulty}',
      'Préparation : ${recipe.prepTime} min',
      'Cuisson : ${recipe.cookingTime} min',
      'Raison : ${recipe.matchReason}',
      'Astuce : ${recipe.chefTip}',
      '',
      'Ingrédients :',
      ...recipe.usedIngredients.map((ing) {
        final mod =
            ing.modification.isNotEmpty ? ' (${ing.modification})' : '';
        return '- ${ing.name} : ${ing.quantity}$mod';
      }),
      '',
      'Étapes :',
      ...recipe.steps.asMap().entries.map(
            (entry) => '${entry.key + 1}. ${entry.value.description}',
          ),
    ];
    return lines.join('\n');
  }

  Future<void> _addToNutrition(BuildContext context) async {
    final mealType = await _showMealTypeDialog(context);
    if (mealType == null) return;

    double calories = recipe.calories.toDouble();
    if (calories <= 0) {
      calories = recipe.usedIngredients.length * 75.0;
    }

    final proteins = calories * 0.15;
    final carbs = calories * 0.50;
    final fats = calories * 0.35;

    await NutritionService.addRecipeNutrition(
      recipeName: recipe.title,
      mealType: mealType,
      calories: calories,
      proteins: proteins,
      carbs: carbs,
      fats: fats,
    );

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Calories comptabilisées !')),
      );
    }
  }

  Future<String?> _showMealTypeDialog(BuildContext context) {
    final mealTypes = [
      {'name': 'petit-déjeuner', 'icon': Icons.wb_sunny_outlined},
      {'name': 'déjeuner', 'icon': Icons.lunch_dining},
      {'name': 'dîner', 'icon': Icons.dinner_dining},
      {'name': 'collation', 'icon': Icons.cookie_outlined},
    ];

    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sélectionner le repas'),
        content: const Text(
          'Pour quel repas souhaitez-vous comptabiliser cette recette ?',
        ),
        actions: [
          ...mealTypes.map(
            (meal) => ListTile(
              leading: Icon(meal['icon'] as IconData),
              title: Text(
                (meal['name'] as String)[0].toUpperCase() +
                    (meal['name'] as String).substring(1),
              ),
              onTap: () =>
                  Navigator.of(context).pop(meal['name'] as String),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Annuler'),
          ),
        ],
      ),
    );
  }
}

