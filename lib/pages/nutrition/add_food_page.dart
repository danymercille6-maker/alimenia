// lib/add_food_page.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/nutrition_database.dart';
import '../../models/nutrition_model.dart';
import '../../services/nutrition_service.dart';
import '../guides/page_guide_widget.dart';

class AddFoodPage extends StatefulWidget {
  final DateTime selectedDate;
  final String? preselectedMealType;

  const AddFoodPage({
    super.key,
    required this.selectedDate,
    this.preselectedMealType,
  });

  @override
  State<AddFoodPage> createState() => _AddFoodPageState();
}

class _AddFoodPageState extends State<AddFoodPage> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _quantityController = TextEditingController(
    text: '100',
  );

  String selectedMealType = 'déjeuner';
  FoodItem? selectedFood;
  List<FoodItem> searchResults = [];
  bool isLoading = false;

  final List<String> mealTypes = [
    'petit-déjeuner',
    'déjeuner',
    'dîner',
    'collation',
  ];
  final Map<String, IconData> mealIcons = {
    'petit-déjeuner': Icons.wb_sunny_outlined,
    'déjeuner': Icons.lunch_dining,
    'dîner': Icons.dinner_dining,
    'collation': Icons.cookie_outlined,
  };

  @override
  void initState() {
    super.initState();
    if (widget.preselectedMealType != null) {
      selectedMealType = widget.preselectedMealType!;
    }
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _quantityController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    String query = _searchController.text;
    if (query.isNotEmpty) {
      setState(() {
        searchResults = NutritionDatabase.searchFoods(query);
      });
    } else {
      setState(() {
        searchResults = [];
        selectedFood = null;
      });
    }
  }

  Future<void> _addFood() async {
    if (selectedFood == null) {
      _showSnackBar('Veuillez sélectionner un aliment', isError: true);
      return;
    }

    double? quantity = double.tryParse(_quantityController.text);
    if (quantity == null || quantity <= 0) {
      _showSnackBar('Veuillez entrer une quantité valide', isError: true);
      return;
    }

    setState(() => isLoading = true);

    try {
      NutritionData nutrition = NutritionDatabase.calculateNutritionForQuantity(
        selectedFood!,
        quantity,
      );

      ConsumedFood consumedFood = ConsumedFood(
        foodName: selectedFood!.name,
        quantity: quantity,
        nutrition: nutrition,
        consumedAt: widget.selectedDate,
        mealType: selectedMealType,
      );

      await NutritionService.addConsumedFood(consumedFood);

      _showSnackBar('Aliment ajouté avec succès !');
      Navigator.pop(context);
    } catch (e) {
      _showSnackBar('Erreur lors de l\'ajout de l\'aliment', isError: true);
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
      pageType: PageGuideType.nutritionAddFood,
      child: Scaffold(
      appBar: AppBar(
        title: const Text('Ajouter un aliment'),
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildMealTypeSelector(),
            const SizedBox(height: 20),
            _buildFoodSearch(),
            const SizedBox(height: 20),
            if (selectedFood != null) ...[
              _buildFoodDetails(),
              const SizedBox(height: 20),
              _buildQuantityInput(),
              const SizedBox(height: 20),
              _buildNutritionPreview(),
            ],
            const Spacer(),
            _buildAddButton(),
          ],
        ),
      ),
      ),
    );
  }

  Widget _buildMealTypeSelector() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Type de repas',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: mealTypes.map((mealType) {
                bool isSelected = selectedMealType == mealType;
                return FilterChip(
                  label: Text(
                    mealType
                        .split('-')
                        .map(
                          (word) => word[0].toUpperCase() + word.substring(1),
                        )
                        .join(' '),
                  ),
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() {
                      selectedMealType = mealType;
                    });
                  },
                  selectedColor: Theme.of(context).colorScheme.primary,
                  checkmarkColor: Colors.white,
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFoodSearch() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Rechercher un aliment',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Tapez le nom d\'un aliment...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            searchResults = [];
                            selectedFood = null;
                          });
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            if (searchResults.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                constraints: const BoxConstraints(maxHeight: 200),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: searchResults.length,
                  itemBuilder: (context, index) {
                    FoodItem food = searchResults[index];
                    bool isSelected = selectedFood?.name == food.name;

                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Theme.of(
                          context,
                        ).colorScheme.primary.withOpacity(0.1),
                        child: Text(
                          food.name[0].toUpperCase(),
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      title: Text(food.name),
                      subtitle: Text(
                        '${food.category} • ${food.nutritionPer100g.calories.round()} cal/100g',
                      ),
                      selected: isSelected,
                      selectedTileColor: Theme.of(
                        context,
                      ).colorScheme.primary.withOpacity(0.1),
                      onTap: () {
                        setState(() {
                          selectedFood = food;
                        });
                      },
                      trailing: isSelected
                          ? Icon(
                              Icons.check_circle,
                              color: Theme.of(context).colorScheme.primary,
                            )
                          : null,
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFoodDetails() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  child: Text(
                    selectedFood!.name[0].toUpperCase(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        selectedFood!.name,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      Text(selectedFood!.category),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 8),
            Text('Valeurs nutritionnelles pour 100g'),
            const SizedBox(height: 8),
            _buildNutritionRow(
              'Calories',
              '${selectedFood!.nutritionPer100g.calories.round()} kcal',
            ),
            _buildNutritionRow(
              'Protéines',
              '${selectedFood!.nutritionPer100g.proteins.toStringAsFixed(1)} g',
            ),
            _buildNutritionRow(
              'Glucides',
              '${selectedFood!.nutritionPer100g.carbs.toStringAsFixed(1)} g',
            ),
            _buildNutritionRow(
              'Lipides',
              '${selectedFood!.nutritionPer100g.fats.toStringAsFixed(1)} g',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNutritionRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildQuantityInput() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Quantité consommée',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _quantityController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                        RegExp(r'^\d+\.?\d{0,2}'),
                      ),
                    ],
                    decoration: InputDecoration(
                      labelText: 'Quantité en grammes',
                      suffixText: 'g',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onChanged: (value) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  children: [
                    _buildQuantityButton('50g', 50),
                    const SizedBox(height: 4),
                    _buildQuantityButton('100g', 100),
                  ],
                ),
                const SizedBox(width: 8),
                Column(
                  children: [
                    _buildQuantityButton('150g', 150),
                    const SizedBox(height: 4),
                    _buildQuantityButton('200g', 200),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuantityButton(String label, double quantity) {
    return SizedBox(
      width: 50,
      height: 28,
      child: ElevatedButton(
        onPressed: () {
          _quantityController.text = quantity.round().toString();
          setState(() {});
        },
        style: ElevatedButton.styleFrom(
          padding: EdgeInsets.zero,
          textStyle: const TextStyle(fontSize: 10),
        ),
        child: Text(label),
      ),
    );
  }

  Widget _buildNutritionPreview() {
    double? quantity = double.tryParse(_quantityController.text);
    if (quantity == null || quantity <= 0) return const SizedBox.shrink();

    NutritionData nutrition = NutritionDatabase.calculateNutritionForQuantity(
      selectedFood!,
      quantity,
    );

    return Card(
      color: Theme.of(context).colorScheme.primary.withOpacity(0.05),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.preview,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Aperçu nutritionnel',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text('Pour ${quantity.round()}g de ${selectedFood!.name}'),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildNutritionStat(
                  'Calories',
                  '${nutrition.calories.round()}',
                  'kcal',
                ),
                _buildNutritionStat(
                  'Protéines',
                  '${nutrition.proteins.toStringAsFixed(1)}',
                  'g',
                ),
                _buildNutritionStat(
                  'Glucides',
                  '${nutrition.carbs.toStringAsFixed(1)}',
                  'g',
                ),
                _buildNutritionStat(
                  'Lipides',
                  '${nutrition.fats.toStringAsFixed(1)}',
                  'g',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNutritionStat(String label, String value, String unit) {
    return Column(
      children: [
        Text(
          value,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        Text(unit),
        Text(label),
      ],
    );
  }

  Widget _buildAddButton() {
    bool canAdd =
        selectedFood != null &&
        double.tryParse(_quantityController.text) != null &&
        double.parse(_quantityController.text) > 0;

    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: canAdd && !isLoading ? _addFood : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: Theme.of(context).colorScheme.primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: isLoading
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : Text(
                'Ajouter au ${selectedMealType.split('-').map((word) => word[0].toUpperCase() + word.substring(1)).join(' ')}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
      ),
    );
  }
}
