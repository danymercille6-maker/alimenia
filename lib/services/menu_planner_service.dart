// menu_planner_service.dart - Service pour estimer les recettes/menus possibles et éviter les répétitions

import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Service pour planifier les menus et éviter les répétitions
class MenuPlannerService {
  static const String _historyKey = 'grocery_list_history';
  static const String _recipeHistoryKey = 'recipe_history';
  static const int _maxHistorySize = 50; // Garder les 50 dernières listes/recettes

  /// Estime le nombre de recettes/menus possibles avec une liste d'épicerie
  static int estimatePossibleMeals(List<String> groceryItems) {
    final items = groceryItems.map((i) => i.toLowerCase().trim()).toList();
    
    // Compter les catégories d'ingrédients
    int proteinCount = 0;
    int starchCount = 0;
    int vegetableCount = 0;
    int essentialCount = 0;

    // Protéines
    final proteins = ['poulet', 'boeuf', 'bœuf', 'porc', 'poisson', 'saumon', 'thon', 
                     'crevette', 'tofu', 'tempeh', 'oeuf', 'œuf', 'lentille', 
                     'haricot', 'pois chiche', 'edamame', 'dinde', 'volaille'];
    for (var item in items) {
      for (var protein in proteins) {
        if (item.contains(protein)) {
          proteinCount++;
          break;
        }
      }
    }

    // Féculents
    final starches = ['riz', 'pate', 'pâtes', 'pomme de terre', 'patate', 'pain', 
                     'nouille', 'quinoa', 'patate douce', 'orge', 'avoine', 
                     'farine', 'cereale', 'céréale'];
    for (var item in items) {
      for (var starch in starches) {
        if (item.contains(starch)) {
          starchCount++;
          break;
        }
      }
    }

    // Légumes
    final vegetables = ['tomate', 'carotte', 'brocoli', 'courgette', 'poivron', 
                       'oignon', 'laitue', 'epinard', 'épinard', 'champignon', 
                       'concombre', 'celeri', 'céleri', 'chou', 'asperge', 
                       'haricot vert', 'aubergine', 'courge', 'legume', 'légume'];
    for (var item in items) {
      for (var vegetable in vegetables) {
        if (item.contains(vegetable)) {
          vegetableCount++;
          break;
        }
      }
    }

    // Essentiels
    final essentials = ['huile', 'sel', 'poivre', 'ail', 'epice', 'épice', 
                      'aromate', 'vinaigre', 'moutarde', 'sauce', 'beurre', 
                      'fromage', 'lait', 'creme', 'crème'];
    for (var item in items) {
      for (var essential in essentials) {
        if (item.contains(essential)) {
          essentialCount++;
          break;
        }
      }
    }

    // Estimation basée sur les combinaisons possibles
    // Une recette complète nécessite généralement : 1 protéine + 1 féculent + 1-2 légumes + essentiels
    int possibleMeals = 0;
    
    if (proteinCount > 0 && starchCount > 0 && vegetableCount > 0) {
      // Base : nombre minimum de chaque catégorie
      final baseMeals = [proteinCount, starchCount, vegetableCount ~/ 2].reduce((a, b) => a < b ? a : b);
      
      // Ajuster selon les essentiels (nécessaires pour la plupart des recettes)
      if (essentialCount >= 2) {
        possibleMeals = baseMeals;
      } else if (essentialCount >= 1) {
        possibleMeals = (baseMeals * 0.8).round();
      } else {
        possibleMeals = (baseMeals * 0.5).round();
      }
      
      // Bonus si beaucoup d'ingrédients variés
      final totalItems = proteinCount + starchCount + vegetableCount;
      if (totalItems > 15) {
        possibleMeals += 2; // Plus de variété = plus de possibilités
      } else if (totalItems > 10) {
        possibleMeals += 1;
      }
    }

    // Minimum 1, maximum 14 (2 semaines)
    return possibleMeals.clamp(1, 14);
  }

  /// Génère des suggestions de menus basées sur les ingrédients
  static List<String> generateMenuSuggestions(List<String> groceryItems, {bool isFrench = true}) {
    final items = groceryItems.map((i) => i.toLowerCase().trim()).toList();
    final suggestions = <String>[];
    bool containsAny(List<String> keywords) =>
        items.any((item) => keywords.any((keyword) => item.contains(keyword)));

    // Détecter les protéines disponibles
    final proteins = <String>[];
    if (containsAny(['poulet', 'volaille', 'dinde', 'chicken', 'turkey'])) {
      proteins.add(isFrench ? 'Poulet' : 'Chicken');
    }
    if (containsAny(['boeuf', 'bœuf', 'steak', 'beef', 'ground beef'])) {
      proteins.add(isFrench ? 'Bœuf' : 'Beef');
    }
    if (containsAny(['porc', 'pork'])) {
      proteins.add(isFrench ? 'Porc' : 'Pork');
    }
    if (containsAny(['poisson', 'saumon', 'thon', 'fish', 'salmon', 'tuna', 'cod'])) {
      proteins.add(isFrench ? 'Poisson' : 'Fish');
    }
    if (containsAny(['tofu', 'tempeh'])) {
      proteins.add(isFrench ? 'Tofu' : 'Tofu');
    }
    if (containsAny(['oeuf', 'œuf', 'egg', 'eggs'])) {
      proteins.add(isFrench ? 'Œufs' : 'Eggs');
    }
    if (containsAny([
      'lentille',
      'haricot',
      'pois chiche',
      'lentil',
      'bean',
      'beans',
      'chickpea',
      'chickpeas'
    ])) {
      proteins.add(isFrench ? 'Légumineuses' : 'Legumes');
    }

    // Détecter les féculents disponibles
    final starches = <String>[];
    if (containsAny(['riz', 'rice'])) {
      starches.add(isFrench ? 'Riz' : 'Rice');
    }
    if (containsAny(['pate', 'pâtes', 'pasta', 'noodle', 'noodles'])) {
      starches.add(isFrench ? 'Pâtes' : 'Pasta');
    }
    if (containsAny(['pomme de terre', 'patate', 'potato', 'potatoes'])) {
      starches.add(isFrench ? 'Pommes de terre' : 'Potatoes');
    }
    if (containsAny(['pain', 'bread'])) {
      starches.add(isFrench ? 'Pain' : 'Bread');
    }
    if (containsAny(['quinoa'])) {
      starches.add('Quinoa');
    }

    // Générer des suggestions de combinaisons
    if (proteins.isNotEmpty && starches.isNotEmpty) {
      for (var protein in proteins.take(3)) {
        for (var starch in starches.take(2)) {
          if (suggestions.length < 6) {
            suggestions.add('$protein + $starch');
          }
        }
      }
    }

    // Ajouter des suggestions génériques si pas assez
    if (suggestions.length < 3) {
      if (isFrench) {
        suggestions.addAll([
          'Salade composée',
          'Plat mijoté',
          'Sauté de légumes',
        ]);
      } else {
        suggestions.addAll([
          'Mixed salad',
          'Stewed dish',
          'Stir-fried vegetables',
        ]);
      }
    }

    return suggestions.take(6).toList();
  }

  /// Sauvegarde une liste d'épicerie dans l'historique
  static Future<void> saveGroceryListToHistory(String groceryList) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> history = prefs.getStringList(_historyKey) ?? [];
    
    // Ajouter la nouvelle liste
    final timestamp = DateTime.now().toIso8601String();
    final entry = jsonEncode({
      'timestamp': timestamp,
      'list': groceryList,
    });
    
    history.insert(0, entry);
    
    // Limiter la taille de l'historique
    if (history.length > _maxHistorySize) {
      history = history.take(_maxHistorySize).toList();
    }
    
    await prefs.setStringList(_historyKey, history);
  }

  /// Récupère l'historique des listes d'épicerie
  static Future<List<Map<String, dynamic>>> getGroceryListHistory() async {
    final prefs = await SharedPreferences.getInstance();
    List<String> history = prefs.getStringList(_historyKey) ?? [];
    
    return history.map((entry) {
      try {
        return jsonDecode(entry) as Map<String, dynamic>;
      } catch (e) {
        return {'timestamp': DateTime.now().toIso8601String(), 'list': entry};
      }
    }).toList();
  }

  /// Vérifie si une liste est similaire à une liste précédente
  static Future<bool> isSimilarToPreviousList(String groceryList) async {
    final history = await getGroceryListHistory();
    if (history.isEmpty) return false;

    final currentItems = extractItems(groceryList);
    
    for (var entry in history.take(10)) { // Vérifier les 10 dernières listes
      final previousList = entry['list'] as String? ?? '';
      final previousItems = extractItems(previousList);
      
      // Calculer la similarité (nombre d'items en commun)
      final commonItems = currentItems.intersection(previousItems).length;
      final totalItems = (currentItems.length + previousItems.length) / 2;
      
      if (totalItems > 0) {
        final similarity = commonItems / totalItems;
        if (similarity > 0.7) { // Plus de 70% de similarité
          return true;
        }
      }
    }
    
    return false;
  }

  /// Extrait les items d'une liste d'épicerie (méthode publique pour utilisation externe)
  static Set<String> extractItems(String groceryList) {
    final items = <String>{};
    final lines = groceryList.split('\n');
    
    for (var line in lines) {
      final trimmed = line.trim();
      if (trimmed.startsWith('-')) {
        final item = trimmed.substring(1).trim().toLowerCase();
        // Enlever les quantités et garder juste le nom
        final itemName = item.split(RegExp(r'\d+[.,]?\d*\s*(?:kg|g|ml|l|lb|oz|unite|unit|pièce|piece|tasse|cup|cas|cac|c\.à\.s|c\.à\.c|tbs|tsp)')).first.trim();
        if (itemName.isNotEmpty) {
          items.add(itemName);
        }
      }
    }
    
    return items;
  }

  /// Sauvegarde une recette dans l'historique
  static Future<void> saveRecipeToHistory(String recipeName) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> history = prefs.getStringList(_recipeHistoryKey) ?? [];
    
    final timestamp = DateTime.now().toIso8601String();
    final entry = jsonEncode({
      'timestamp': timestamp,
      'recipe': recipeName,
    });
    
    history.insert(0, entry);
    
    // Limiter la taille de l'historique
    if (history.length > _maxHistorySize) {
      history = history.take(_maxHistorySize).toList();
    }
    
    await prefs.setStringList(_recipeHistoryKey, history);
  }

  /// Récupère l'historique des recettes
  static Future<List<String>> getRecipeHistory() async {
    final prefs = await SharedPreferences.getInstance();
    List<String> history = prefs.getStringList(_recipeHistoryKey) ?? [];
    
    return history.map((entry) {
      try {
        final decoded = jsonDecode(entry) as Map<String, dynamic>;
        return decoded['recipe'] as String? ?? '';
      } catch (e) {
        return entry;
      }
    }).where((recipe) => recipe.isNotEmpty).toList();
  }

  /// Vérifie si une recette a déjà été générée récemment
  static Future<bool> isRecipeRecentlyGenerated(String recipeName) async {
    final history = await getRecipeHistory();
    final normalizedName = recipeName.toLowerCase().trim();
    
    // Vérifier les 20 dernières recettes
    for (var entry in history.take(20)) {
      if (entry.toLowerCase().trim() == normalizedName) {
        return true;
      }
    }
    
    return false;
  }

  /// Génère un message de suggestion pour la gestion de la semaine
  static String generateWeekPlanningMessage(int possibleMeals, List<String> menuSuggestions, {bool isFrench = true}) {
    if (isFrench) {
      if (possibleMeals >= 7) {
        return 'Avec cette liste, vous pouvez préparer environ $possibleMeals repas, ce qui couvre facilement une semaine complète !';
      } else if (possibleMeals >= 4) {
        return 'Cette liste vous permettra de préparer environ $possibleMeals repas, parfait pour quelques jours de la semaine.';
      } else {
        return 'Cette liste vous permettra de préparer environ $possibleMeals repas.';
      }
    } else {
      if (possibleMeals >= 7) {
        return 'With this list, you can prepare about $possibleMeals meals, which easily covers a full week!';
      } else if (possibleMeals >= 4) {
        return 'This list will allow you to prepare about $possibleMeals meals, perfect for a few days of the week.';
      } else {
        return 'This list will allow you to prepare about $possibleMeals meals.';
      }
    }
  }
}

