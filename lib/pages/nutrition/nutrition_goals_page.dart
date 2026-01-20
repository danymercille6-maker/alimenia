// lib/nutrition_goals_page.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/nutrition_model.dart';
import '../../services/nutrition_service.dart';
import '../guides/page_guide_widget.dart';

class NutritionGoalsPage extends StatefulWidget {
  const NutritionGoalsPage({super.key});

  @override
  State<NutritionGoalsPage> createState() => _NutritionGoalsPageState();
}

class _NutritionGoalsPageState extends State<NutritionGoalsPage> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _caloriesController = TextEditingController();
  final TextEditingController _proteinsController = TextEditingController();
  final TextEditingController _carbsController = TextEditingController();
  final TextEditingController _fatsController = TextEditingController();
  final TextEditingController _fiberController = TextEditingController();
  final TextEditingController _sodiumController = TextEditingController();

  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadCurrentGoals();
  }

  @override
  void dispose() {
    _caloriesController.dispose();
    _proteinsController.dispose();
    _carbsController.dispose();
    _fatsController.dispose();
    _fiberController.dispose();
    _sodiumController.dispose();
    super.dispose();
  }

  Future<void> _loadCurrentGoals() async {
    NutritionGoals goals = await NutritionService.getNutritionGoals();

    setState(() {
      _caloriesController.text = goals.caloriesGoal.round().toString();
      _proteinsController.text = goals.proteinsGoal.round().toString();
      _carbsController.text = goals.carbsGoal.round().toString();
      _fatsController.text = goals.fatsGoal.round().toString();
      _fiberController.text = goals.fiberGoal.round().toString();
      _sodiumController.text = goals.sodiumLimit.round().toString();
    });
  }

  Future<void> _saveGoals() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => isLoading = true);

    try {
      NutritionGoals goals = NutritionGoals(
        caloriesGoal: double.parse(_caloriesController.text),
        proteinsGoal: double.parse(_proteinsController.text),
        carbsGoal: double.parse(_carbsController.text),
        fatsGoal: double.parse(_fatsController.text),
        fiberGoal: double.parse(_fiberController.text),
        sodiumLimit: double.parse(_sodiumController.text),
      );

      await NutritionService.saveNutritionGoals(goals);

      _showSnackBar('Objectifs sauvegardés avec succès !');
      Navigator.pop(context);
    } catch (e) {
      _showSnackBar('Erreur lors de la sauvegarde', isError: true);
    }

    setState(() => isLoading = false);
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PageGuideWidget(
      pageType: PageGuideType.nutritionGoals,
      child: Scaffold(
      appBar: AppBar(
        title: const Text('Objectifs Nutritionnels'),
        actions: [
          TextButton(
            onPressed: isLoading ? null : _saveGoals,
            child: const Text(
              'Sauvegarder',
              style: TextStyle(
                color: Colors.black87,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildGoalsSection(),
              const SizedBox(height: 20),
              _buildMacroBreakdown(),
            ],
          ),
        ),
      ),
      ),
    );
  }

  Widget _buildGoalsSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Objectifs nutritionnels',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildGoalField(
              controller: _caloriesController,
              label: 'Calories quotidiennes',
              suffix: 'kcal',
              icon: Icons.local_fire_department,
              color: Colors.orange,
            ),
            const SizedBox(height: 12),
            _buildGoalField(
              controller: _proteinsController,
              label: 'Protéines',
              suffix: 'g',
              icon: Icons.fitness_center,
              color: Colors.red,
            ),
            const SizedBox(height: 12),
            _buildGoalField(
              controller: _carbsController,
              label: 'Glucides',
              suffix: 'g',
              icon: Icons.grain,
              color: Colors.brown,
            ),
            const SizedBox(height: 12),
            _buildGoalField(
              controller: _fatsController,
              label: 'Lipides',
              suffix: 'g',
              icon: Icons.opacity,
              color: Colors.yellow[700]!,
            ),
            const SizedBox(height: 12),
            _buildGoalField(
              controller: _fiberController,
              label: 'Fibres',
              suffix: 'g',
              icon: Icons.eco,
              color: Colors.green,
            ),
            const SizedBox(height: 12),
            _buildGoalField(
              controller: _sodiumController,
              label: 'Sodium (limite)',
              suffix: 'mg',
              icon: Icons.warning,
              color: Colors.orange[800]!,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGoalField({
    required TextEditingController controller,
    required String label,
    required String suffix,
    required IconData icon,
    required Color color,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: TextFormField(
            controller: controller,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,1}')),
            ],
            decoration: InputDecoration(
              labelText: label,
              suffixText: suffix,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) return 'Requis';
              double? val = double.tryParse(value);
              if (val == null || val <= 0) return 'Valeur invalide';
              return null;
            },
          ),
        ),
      ],
    );
  }

  Widget _buildMacroBreakdown() {
    double calories = double.tryParse(_caloriesController.text) ?? 2000;
    double proteins = double.tryParse(_proteinsController.text) ?? 150;
    double carbs = double.tryParse(_carbsController.text) ?? 250;
    double fats = double.tryParse(_fatsController.text) ?? 67;

    double proteinCalories = proteins * 4;
    double carbCalories = carbs * 4;
    double fatCalories = fats * 9;
    double totalMacroCalories = proteinCalories + carbCalories + fatCalories;

    double proteinPercent = totalMacroCalories > 0
        ? (proteinCalories / totalMacroCalories) * 100
        : 0;
    double carbPercent = totalMacroCalories > 0
        ? (carbCalories / totalMacroCalories) * 100
        : 0;
    double fatPercent = totalMacroCalories > 0
        ? (fatCalories / totalMacroCalories) * 100
        : 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Répartition des macronutriments',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildMacroBreakdownRow(
              'Protéines',
              proteinPercent,
              Colors.red,
              '${proteinCalories.round()} kcal',
            ),
            const SizedBox(height: 8),
            _buildMacroBreakdownRow(
              'Glucides',
              carbPercent,
              Colors.brown,
              '${carbCalories.round()} kcal',
            ),
            const SizedBox(height: 8),
            _buildMacroBreakdownRow(
              'Lipides',
              fatPercent,
              Colors.yellow[700]!,
              '${fatCalories.round()} kcal',
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Total des macronutriments'),
                  Text(
                    '${totalMacroCalories.round()} kcal',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ],
              ),
            ),
            if ((calories - totalMacroCalories).abs() > 50)
              Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: Colors.orange[700],
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Différence avec l\'objectif calories: ${(calories - totalMacroCalories).round()} kcal',
                        style: TextStyle(
                          color: Colors.orange[700],
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMacroBreakdownRow(
    String name,
    double percent,
    Color color,
    String calories,
  ) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [Text(name), Text('${percent.round()}% ($calories)')],
        ),
        const SizedBox(height: 4),
        LinearProgressIndicator(
          value: percent / 100,
          backgroundColor: Colors.grey[200],
          valueColor: AlwaysStoppedAnimation<Color>(color),
        ),
      ],
    );
  }
}
