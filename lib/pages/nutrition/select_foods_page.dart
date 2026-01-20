// select_foods_page.dart - Version corrigée avec bouton de validation visible

import 'package:flutter/material.dart';

import '../../models/nutrition_model.dart';

class SelectFoodsPage extends StatefulWidget {
  final List<FoodItem> selectedFoods;
  final List<String> availableIngredients;

  const SelectFoodsPage({
    super.key,
    required this.selectedFoods,
    required this.availableIngredients,
  });

  @override
  State<SelectFoodsPage> createState() => _SelectFoodsPageState();
}

class _SelectFoodsPageState extends State<SelectFoodsPage> {
  final TextEditingController _searchController = TextEditingController();
  List<FoodItem> _currentSelection = [];
  List<FoodItem> _filteredFoods = [];
  List<FoodItem> _inventoryFoodItems = [];

  @override
  void initState() {
    super.initState();
    _currentSelection = List.from(widget.selectedFoods);

    // Convertir les ingrédients de l'inventaire en FoodItem
    _inventoryFoodItems = widget.availableIngredients
        .map((name) => FoodItem(
              name: name,
              nutritionPer100g: NutritionData(
                calories: 0,
                proteins: 0,
                carbs: 0,
                fats: 0,
                fiber: 0,
              ),
            ))
        .toList();

    _filteredFoods = List.from(_inventoryFoodItems);
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    _updateFilteredList(_searchController.text);
  }

  void _updateFilteredList(String searchText) {
    if (searchText.isEmpty) {
      setState(() {
        _filteredFoods = List.from(_inventoryFoodItems);
      });
      return;
    }

    final lowerCaseSearch = searchText.toLowerCase();
    final results = _inventoryFoodItems
        .where((food) => food.name.toLowerCase().contains(lowerCaseSearch))
        .toList();

    setState(() {
      _filteredFoods = results;
    });
  }

  void _toggleFoodSelection(FoodItem food) {
    setState(() {
      if (_currentSelection.any((f) => f.name == food.name)) {
        _currentSelection.removeWhere((f) => f.name == food.name);
      } else {
        _currentSelection.add(food);
      }
    });
  }

  void _confirmSelection() {
    Navigator.pop(context, _currentSelection);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sélectionner des aliments de base'),
        centerTitle: true,
        elevation: 0,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                labelText: 'Rechercher dans mes inventaires',
                hintText: 'Pommes, poulet, farine...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),

          // Affichage de la sélection actuelle avec compteur
          if (_currentSelection.isNotEmpty)
            Container(
              width: double.infinity,
              padding:
                  const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              color: colorScheme.primaryContainer.withOpacity(0.3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Sélectionnés (${_currentSelection.length})',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.primary,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8.0,
                    runSpacing: 8.0,
                    children: _currentSelection.map((food) {
                      return Chip(
                        label: Text(food.name),
                        deleteIcon: const Icon(Icons.close, size: 18),
                        onDeleted: () => _toggleFoodSelection(food),
                        backgroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                          side: BorderSide(
                            color: colorScheme.primary,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),

          const Divider(height: 1),

          // Liste des résultats
          Expanded(
            child: _filteredFoods.isEmpty && _searchController.text.isNotEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.search_off,
                            size: 64, color: Colors.grey[400]),
                        const SizedBox(height: 16),
                        Text(
                          'Aucun ingrédient trouvé pour\n"${_searchController.text}"',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Cherchez dans vos inventaires existants',
                          style: TextStyle(
                            color: Colors.grey[500],
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  )
                : _filteredFoods.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.inventory_2_outlined,
                                size: 64, color: Colors.grey[400]),
                            const SizedBox(height: 16),
                            Text(
                              'Aucun ingrédient dans vos inventaires',
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Ajoutez des ingrédients dans\nvotre frigo, garde-manger ou épices',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.grey[500],
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: _filteredFoods.length,
                        itemBuilder: (context, index) {
                          final food = _filteredFoods[index];
                          final isSelected =
                              _currentSelection.any((f) => f.name == food.name);

                          return ListTile(
                            title: Text(food.name),
                            trailing: isSelected
                                ? Icon(Icons.check_circle,
                                    color: colorScheme.primary, size: 28)
                                : Icon(Icons.circle_outlined,
                                    color: Colors.grey[400], size: 28),
                            onTap: () => _toggleFoodSelection(food),
                            tileColor: isSelected
                                ? colorScheme.primaryContainer.withOpacity(0.1)
                                : null,
                          );
                        },
                      ),
          ),
        ],
      ),

      // BOUTON DE VALIDATION BIEN VISIBLE EN BAS
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16.0),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 4,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: SafeArea(
          child: ElevatedButton.icon(
            onPressed: _confirmSelection,
            icon: const Icon(Icons.check, size: 24),
            label: Text(
              _currentSelection.isEmpty
                  ? 'Retour sans sélection'
                  : 'Valider (${_currentSelection.length} sélectionné${_currentSelection.length > 1 ? 's' : ''})',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
