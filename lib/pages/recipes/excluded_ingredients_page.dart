// excluded_ingredients_page.dart - Gestion des ingrédients exclus

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../app_localizations.dart';
import '../../theme/modern_theme.dart';
import '../guides/page_guide_widget.dart';

class ExcludedIngredientsPage extends StatefulWidget {
  const ExcludedIngredientsPage({super.key});

  @override
  State<ExcludedIngredientsPage> createState() => _ExcludedIngredientsPageState();
}

class _ExcludedIngredientsPageState extends State<ExcludedIngredientsPage> {
  final TextEditingController _searchController = TextEditingController();
  List<String> _excludedIngredients = [];
  List<String> _filteredIngredients = [];
  final String _storageKey = 'excluded_ingredients';

  @override
  void initState() {
    super.initState();
    _loadExcludedIngredients();
    _searchController.addListener(_filterIngredients);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadExcludedIngredients() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _excludedIngredients = prefs.getStringList(_storageKey) ?? [];
      _filteredIngredients = List.from(_excludedIngredients);
    });
  }

  void _filterIngredients() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      if (query.isEmpty) {
        _filteredIngredients = List.from(_excludedIngredients);
      } else {
        _filteredIngredients = _excludedIngredients
            .where((ingredient) =>
                ingredient.toLowerCase().contains(query))
            .toList();
      }
    });
  }

  Future<void> _addIngredient(String ingredient) async {
    if (ingredient.trim().isEmpty) return;

    final trimmedIngredient = ingredient.trim().toLowerCase();
    
    // Vérifier si déjà présent
    if (_excludedIngredients.contains(trimmedIngredient)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.instance.isFrench
                  ? 'Cet ingrédient est déjà dans la liste'
                  : 'This ingredient is already in the list',
            ),
            backgroundColor: ModernColors.warning,
          ),
        );
      }
      return;
    }

    setState(() {
      _excludedIngredients.add(trimmedIngredient);
      _filteredIngredients = List.from(_excludedIngredients);
    });

    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_storageKey, _excludedIngredients);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.instance.ingredientAdded),
          backgroundColor: ModernColors.success,
        ),
      );
    }
  }

  Future<void> _removeIngredient(String ingredient) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppLocalizations.instance.delete),
        content: Text(AppLocalizations.instance.confirmDelete),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(AppLocalizations.instance.cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: ModernColors.error,
              foregroundColor: Colors.white,
            ),
            child: Text(AppLocalizations.instance.delete),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() {
      _excludedIngredients.remove(ingredient);
      _filteredIngredients.remove(ingredient);
    });

    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_storageKey, _excludedIngredients);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.instance.ingredientRemoved),
          backgroundColor: ModernColors.success,
        ),
      );
    }
  }

  void _showAddIngredientDialog() {
    final TextEditingController controller = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppLocalizations.instance.addExcludedIngredient),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
            labelText: AppLocalizations.instance.ingredientName,
            hintText: AppLocalizations.instance.searchIngredient,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          onSubmitted: (value) {
            _addIngredient(value);
            Navigator.pop(context);
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppLocalizations.instance.cancel),
          ),
          ElevatedButton(
            onPressed: () {
              _addIngredient(controller.text);
              Navigator.pop(context);
            },
            child: Text(AppLocalizations.instance.addIngredient),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.instance;
    
    return PageGuideWidget(
      pageType: PageGuideType.excludedIngredients,
      child: Scaffold(
      appBar: AppBar(
        title: Text(loc.excludedIngredients),
        elevation: 0,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: ModernColors.backgroundGradient,
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Barre de recherche
              Padding(
                padding: const EdgeInsets.all(20),
                child: GlassmorphismCard(
                  padding: const EdgeInsets.all(16),
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: loc.searchIngredient,
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear_rounded),
                              onPressed: () {
                                _searchController.clear();
                              },
                            )
                          : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ),
              
              // Liste des ingrédients exclus
              Expanded(
                child: _filteredIngredients.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.block_rounded,
                              size: 64,
                              color: ModernColors.textSecondary,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              loc.noExcludedIngredients,
                              style: TextStyle(
                                fontSize: 18,
                                color: ModernColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: _filteredIngredients.length,
                        itemBuilder: (context, index) {
                          final ingredient = _filteredIngredients[index];
                          return GlassmorphismCard(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.block_rounded,
                                  color: ModernColors.error,
                                  size: 24,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    ingredient,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      color: ModernColors.textPrimary,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_rounded,
                                    color: ModernColors.error,
                                  ),
                                  onPressed: () => _removeIngredient(ingredient),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddIngredientDialog,
        backgroundColor: ModernColors.primary,
        icon: const Icon(Icons.add_rounded),
        label: Text(loc.addIngredient),
      ),
      ),
    );
  }
}

