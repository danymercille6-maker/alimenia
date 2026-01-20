// generateur_ia.dart - Version Professionnelle Complète
// Corrections : Architecture, Performance, Sécurité, UX, Option IA, Kapha

import 'dart:convert';
import 'dart:math';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;

import '../../app_localizations.dart';
import '../inventory/base_storage_page.dart';
import '../inventory/ingredient_categories.dart';
import '../nutrition/meal_selection_page.dart';
import '../../models/nutrition_database.dart';
import '../../models/nutrition_model.dart';
import '../../services/nutrition_service.dart';
import '../../services/recipe_deduction_service.dart';
import '../shopping/shopping_list_page.dart';
import '../guides/page_guide_widget.dart';
import '../../services/recipe_feedback_manager.dart';
import '../../services/preferences_learning_service.dart';
import 'diet_rules_engine.dart';

// ═══════════════════════════════════════════════════════════════
// MODÈLES DE DONNÉES (Data Models)
// ═══════════════════════════════════════════════════════════════

/// Modèle pour un aliment avec catégorie
class FoodItem {
  final String name;
  final String category;

  const FoodItem({required this.name, required this.category});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FoodItem &&
          runtimeType == other.runtimeType &&
          name == other.name;

  @override
  int get hashCode => name.hashCode;
}

/// Modèle pour un ingrédient parsé de recette
class ParsedIngredient {
  final String name;
  final double quantity;
  final String unit;

  const ParsedIngredient({
    required this.name,
    required this.quantity,
    required this.unit,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'quantity': quantity,
        'unit': unit,
      };
}

/// Modèle pour un ingrédient dans une section
class IngredientItem {
  final String nom;
  final String quantite;
  final bool enInventaire;

  IngredientItem({
    required this.nom,
    required this.quantite,
    required this.enInventaire,
  });

  factory IngredientItem.fromJson(Map<String, dynamic> json) {
    return IngredientItem(
      nom: json['nom'] ?? '',
      quantite: json['quantite'] ?? '',
      enInventaire: json['en_inventaire'] ?? false,
    );
  }
}

/// Modèle pour une section d'ingrédients
class IngredientSection {
  final String titreSection;
  final List<IngredientItem> items;

  IngredientSection({
    required this.titreSection,
    required this.items,
  });

  factory IngredientSection.fromJson(Map<String, dynamic> json) {
    return IngredientSection(
      titreSection: json['titre_section'] ?? '',
      items: (json['items'] as List<dynamic>?)
              ?.map((item) => IngredientItem.fromJson(item as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}

/// Modèle pour les informations de base d'une recette
class RecipeInfo {
  final String titre;
  final String description;
  final String categorie;
  final String tempsPrep;
  final String tempsCuisson;
  final String portions;

  RecipeInfo({
    required this.titre,
    required this.description,
    required this.categorie,
    required this.tempsPrep,
    required this.tempsCuisson,
    required this.portions,
  });

  factory RecipeInfo.fromJson(Map<String, dynamic> json) {
    return RecipeInfo(
      // On cherche "titre", sinon "nom", sinon "name", sinon "Recette sans nom"
      titre: json['titre'] ?? json['nom'] ?? json['name'] ?? 'Recette générée',
      description: json['description'] ?? '',
      categorie: json['categorie'] ?? json['category'] ?? 'Repas',
      tempsPrep: json['temps_prep'] ?? json['temps_preparation'] ?? '',
      tempsCuisson: json['temps_cuisson'] ?? '',
      portions: json['portions'] ?? '',
    );
  }
}

/// Modèle pour une recette d'accompagnement
class SideDishRecipe {
  final String titre;
  final List<IngredientItem> ingredients;
  final List<String> instructions;

  SideDishRecipe({
    required this.titre,
    required this.ingredients,
    required this.instructions,
  });

  factory SideDishRecipe.fromJson(Map<String, dynamic> json) {
    return SideDishRecipe(
      titre: json['titre'] ?? json['nom'] ?? 'Accompagnement',
      ingredients: (json['ingredients'] as List<dynamic>?)
              ?.map((item) => IngredientItem.fromJson(item as Map<String, dynamic>))
              .toList() ?? [],
      instructions: (json['instructions'] as List<dynamic>?)
              ?.map((inst) => inst.toString())
              .toList() ?? [],
    );
  }
}

/// Modèle pour une recette JSON (nouvelle structure)
class RecipeData {
  final RecipeInfo info;
  final List<IngredientSection> ingredientsSections;
  final List<String> instructions;
  final List<String> suggestions;
  final SideDishRecipe? accompagnement; // Recette complète d'accompagnement optionnelle

  RecipeData({
    required this.info,
    required this.ingredientsSections,
    required this.instructions,
    required this.suggestions,
    this.accompagnement,
  });

  factory RecipeData.fromJson(Map<String, dynamic> json) {
    // 1. Nettoyage
    final recetteJson = json['recette'] as Map<String, dynamic>? ?? json;
    
    // 2. Info
    final infoJson = recetteJson['info'] as Map<String, dynamic>? ?? recetteJson;
    final info = RecipeInfo.fromJson(infoJson);

    // 3. Ingrédients (Ta logique blindée qu'on a faite tantôt)
    List<IngredientSection> sections = [];

    // Cas A : L'IA a bien fait sa job (nouveau format avec sections)
    if (recetteJson.containsKey('ingredients_sections') || recetteJson.containsKey('sections_ingredients')) {
      final key = recetteJson.containsKey('ingredients_sections') ? 'ingredients_sections' : 'sections_ingredients';
      sections = (recetteJson[key] as List<dynamic>?)
              ?.map((section) => IngredientSection.fromJson(section as Map<String, dynamic>))
              .toList() ?? [];
    } 
    // Cas B : L'IA a fait l'ancien format (liste simple "ingredients")
    else if (recetteJson.containsKey('ingredients')) {
      final simpleList = (recetteJson['ingredients'] as List<dynamic>?)
              ?.map((item) => IngredientItem.fromJson(item as Map<String, dynamic>))
              .toList() ?? [];
      
      if (simpleList.isNotEmpty) {
        sections.add(IngredientSection(titreSection: "Ingrédients", items: simpleList));
      }
    }

    // 4. Instructions
    List<String> instructionsList = [];
    final possibleKeys = ['instructions', 'methode', 'preparation', 'etapes'];
    for (var key in possibleKeys) {
      if (recetteJson.containsKey(key)) {
        instructionsList = (recetteJson[key] as List<dynamic>?)
                ?.map((inst) => inst.toString())
                .toList() ?? [];
        break;
      }
    }

    // 5. SUGGESTIONS
    List<String> suggestionsList = [];
    if (recetteJson.containsKey('suggestions')) {
      suggestionsList = (recetteJson['suggestions'] as List<dynamic>?)
              ?.map((s) => s.toString())
              .toList() ?? [];
    }

    // 6. ACCOMPAGNEMENT (Recette complète optionnelle)
    SideDishRecipe? sideDish;
    if (recetteJson.containsKey('accompagnement')) {
      try {
        final accompJson = recetteJson['accompagnement'] as Map<String, dynamic>;
        final parsedSideDish = SideDishRecipe.fromJson(accompJson);
        
        // VALIDATION : Rejeter un accompagnement sans instructions
        if (parsedSideDish.instructions.isEmpty || parsedSideDish.instructions.every((inst) => inst.trim().isEmpty)) {
          debugPrint('⚠️ Accompagnement rejeté : Aucune instruction trouvée. Titre: ${parsedSideDish.titre}');
          // Ne pas créer l'accompagnement si pas d'instructions
          sideDish = null;
        } else {
          sideDish = parsedSideDish;
        }
      } catch (e) {
        debugPrint('⚠️ Erreur parsing accompagnement: $e');
        sideDish = null;
      }
    }

    return RecipeData(
      info: info,
      ingredientsSections: sections,
      instructions: instructionsList,
      suggestions: suggestionsList,
      accompagnement: sideDish,
    );
  }

  // Accesseur pour compatibilité avec l'ancien code
  String get titre => info.titre;
  
  // Méthode pour obtenir tous les ingrédients (aplati de toutes les sections)
  List<IngredientItem> get allIngredients {
    final items = ingredientsSections.expand((section) => section.items).toList();
    if (accompagnement != null && accompagnement!.ingredients.isNotEmpty) {
      items.addAll(accompagnement!.ingredients);
    }
    return items;
  }
}

// ═══════════════════════════════════════════════════════════════
// ÉNUMÉRATIONS ET CONSTANTES
// ═══════════════════════════════════════════════════════════════

/// Identifiants universels de régimes alimentaires (JAMAIS traduits)
enum DietId {
  NONE,
  VEGAN,
  VEGETARIAN,
  KETO,
  GLUTEN_FREE,
  AYURVEDIC_KAPHA,
  MEDITERRANEAN,
  FLEXITARIAN,
}

/// Modes de gestion des ingrédients
enum IngredientMode {
  strict, // Uniquement inventaire
  flexible, // Inventaire + ingrédients de base
  free, // IA peut suggérer achats
}

// ═══════════════════════════════════════════════════════════════
// CONFIGURATION DES RÉGIMES
// ═══════════════════════════════════════════════════════════════

/// Préférences de régime avec instructions pour l'IA
class DietPreferences {
  final DietId id;
  final String frenchLabel;
  final String aiInstruction;

  const DietPreferences(this.id, this.frenchLabel, this.aiInstruction);

  static const Map<DietId, DietPreferences> all = {
    DietId.NONE: DietPreferences(DietId.NONE, 'Aucun', ''),
    DietId.VEGAN: DietPreferences(
      DietId.VEGAN,
      'Végétalien',
      'RÉGIME STRICT VÉGÉTALIEN : AUCUN PRODUIT ANIMAL (viande, poisson, lait, œufs, miel).',
    ),
    DietId.VEGETARIAN: DietPreferences(
      DietId.VEGETARIAN,
      'Végétarien',
      'RÉGIME VÉGÉTARIEN : EXCLURE la viande et le poisson. Autoriser les produits laitiers et les œufs.',
    ),
    DietId.KETO: DietPreferences(
      DietId.KETO,
      'Cétogène',
      'RÉGIME CÉTOGÈNE : Très faible en glucides (<20g/jour), modéré en protéines, haut en lipides.',
    ),
    DietId.GLUTEN_FREE: DietPreferences(
      DietId.GLUTEN_FREE,
      'Sans Gluten',
      'RÉGIME SANS GLUTEN : Exclure tout ingrédient contenant du blé, de l\'orge ou du seigle.',
    ),
    DietId.AYURVEDIC_KAPHA: DietPreferences(
      DietId.AYURVEDIC_KAPHA,
      'Ayurvédique Kapha',
      'CONTRAINTE AYURVÉDIQUE KAPHA : Équilibrer le dosha Kapha. Utiliser des techniques de cuisson à sec et des épices chauffantes. Privilégier des aliments légers et secs.',
    ),
    DietId.MEDITERRANEAN: DietPreferences(
      DietId.MEDITERRANEAN,
      'Méditerranéen',
      'RÉGIME MÉDITERRANÉEN : Privilégier fruits, légumes, céréales complètes, légumineuses, noix, huile d\'olive, poissons et fruits de mer. Consommation modérée de produits laitiers, œufs et volailles. Viande rouge occasionnellement. Style de cuisine sain et équilibré.',
    ),
    DietId.FLEXITARIAN: DietPreferences(
      DietId.FLEXITARIAN,
      'Flexitarien',
      'RÉGIME FLEXITARIEN : Régime principalement végétarien avec consommation occasionnelle et modérée de viande, poisson et produits d\'origine animale. Privilégier les protéines végétales (légumineuses, tofu, céréales complètes), fruits et légumes. La viande est considérée comme un accompagnement occasionnel, pas comme un aliment principal quotidien.',
    ),
  };
}

// ═══════════════════════════════════════════════════════════════
// INGRÉDIENTS DE BASE COMMUNS
// ═══════════════════════════════════════════════════════════════

/// Gestion des ingrédients de base du garde-manger
class CommonPantryItems {
  static const oilsAndFats = [
    'huile d\'olive',
    'huile végétale',
    'huile de canola',
    'beurre',
    'graisse de cuisson',
  ];

  static const flavorBase = [
    'sel',
    'poivre noir',
    'ail',
    'oignon',
    'moutarde',
    'vinaigre',
    'sauce soya',
    'épices de base (thym, origan, paprika, basilic, cumin, cannelle)',
    'sucre',
    'miel',
  ];

  static const dairyAndAlternates = [
    'lait 2%',
    'crème',
    'fromage râpé',
    'beurre',
  ];

  /// Ingrédients communs sans produits laitiers
  static List<String> get allNonDairy {
    final nonDairy = [
      ...oilsAndFats,
      ...flavorBase,
      'lait d\'amande',
      'huile de coco'
    ];
    nonDairy.removeWhere((item) =>
        item.contains('beurre') ||
        item.contains('lait 2%') ||
        item.contains('crème') ||
        item.contains('fromage'));
    return nonDairy.toSet().toList();
  }

  /// Ingrédients communs avec produits laitiers
  static List<String> get allWithDairy => [
        ...oilsAndFats,
        ...flavorBase,
        ...dairyAndAlternates,
      ].toSet().toList();
}

// ═══════════════════════════════════════════════════════════════
// SERVICES ET HELPERS
// ═══════════════════════════════════════════════════════════════

/// Service pour analyser les lacunes d'inventaire
class InventoryAnalyzer {
  static const _proteins = ['poulet', 'bœuf', 'porc', 'poisson', 'tofu', 'œuf'];
  static const _starches = ['riz', 'pâtes', 'pomme de terre', 'pain'];
  static const _vegetables = [
    'tomate',
    'oignon',
    'carotte',
    'poivron',
    'laitue'
  ];
  static const _essentials = ['huile', 'ail', 'sel', 'poivre'];

  /// Analyse les lacunes dans l'inventaire
  static Map<String, dynamic> analyzeGaps(
    List<String> inventory,
    IngredientMode mode,
  ) {
    final available = inventory.map((i) => i.toLowerCase()).toList();

    List<String> missingProteins = [];
    List<String> missingStarches = [];
    List<String> missingVegetables = [];
    List<String> missingEssentials = [];

    // Vérifier les protéines
    for (var protein in _proteins) {
      if (!available.any((i) => i.contains(protein))) {
        missingProteins.add(protein);
      }
    }

    // Vérifier les féculents
    for (var starch in _starches) {
      if (!available.any((i) => i.contains(starch))) {
        missingStarches.add(starch);
      }
    }

    // Vérifier les légumes
    for (var veg in _vegetables) {
      if (!available.any((i) => i.contains(veg))) {
        missingVegetables.add(veg);
      }
    }

    // Vérifier les essentiels (uniquement en mode strict)
    if (mode == IngredientMode.strict) {
      for (var essential in _essentials) {
        if (!available.any((i) => i.contains(essential))) {
          missingEssentials.add(essential);
        }
      }
    }

    return {
      'missingProteins': missingProteins,
      'missingStarches': missingStarches,
      'missingVegetables': missingVegetables,
      'missingEssentials': missingEssentials,
      'totalGaps': missingProteins.length +
          missingStarches.length +
          missingVegetables.length +
          missingEssentials.length,
    };
  }

  /// Vérifie si l'inventaire est limité
  static bool isLimited(
    List<String> inventory,
    IngredientMode mode,
    int obligatoryCount,
  ) {
    if (mode == IngredientMode.strict) {
      return inventory.length < 8 && obligatoryCount < 2;
    } else if (mode == IngredientMode.flexible) {
      return inventory.length < 5 && obligatoryCount < 2;
    }
    return false; // Mode libre jamais limité
  }
}

/// Service pour parser les ingrédients de recette
class RecipeParser {
  /// Parse une ligne d'ingrédient
  static ParsedIngredient? parseIngredientLine(String line) {
    final lineTrimmed = line.trim().toLowerCase();
    if (lineTrimmed.isEmpty || !lineTrimmed.startsWith('-')) return null;

    final regExp = RegExp(
      r'^\-\s*(\d+([.,]\d+)?)?\s*([a-z]{1,15})?\s*(?:de|du|des|un|une|l\|d\|le|la|les|frais|fraîche)\s*(.+)',
    );

    final match = regExp.firstMatch(lineTrimmed);
    if (match == null) return null;

    String quantityStr = match.group(1)?.replaceAll(',', '.') ?? '1';
    String unit = match.group(3) ?? 'unité';
    String name = match.group(4)!.trim();

    double quantity = double.tryParse(quantityStr) ?? 1.0;

    // Nettoyer le nom
    final separatorMatch = RegExp(r'[\(,:]').firstMatch(name);
    name = separatorMatch != null
        ? name.substring(0, separatorMatch.start).trim()
        : name.trim();

    name = name
        .replaceAll(
          RegExp(r"^(de|du|des|un|une|l\'|d\'|le|la|les|frais|fraîche)\s+"),
          '',
        )
        .trim();

    // Retirer le 's' final si applicable
    if (name.endsWith('s') && name.length > 3 && unit != 'tranche') {
      name = name.substring(0, name.length - 1);
    }

    // Normalisation des unités
    if (unit.contains('càs') || unit.contains('cs')) unit = 'cas';
    if (unit.contains('càc') || unit.contains('cc')) unit = 'cac';
    if (unit.contains('tasse')) unit = 'tasse';
    if (unit.contains('gr') || unit.contains('gramme')) unit = 'g';
    if (unit.contains('kilog')) unit = 'kg';

    return ParsedIngredient(
      name: name,
      quantity: quantity,
      unit: unit,
    );
  }

  /// Extrait tous les ingrédients d'un texte de recette formaté
  static List<ParsedIngredient> extractFromRecipeText(String recipeText) {
    final start = recipeText.indexOf('**Ingrédients sélectionnés :**');
    final endInstructions =
        recipeText.indexOf('**Instructions étape par étape :**');
    final endAnalyse =
        recipeText.indexOf('**Analyse Nutritionnelle (par portion) :**');

    int end = -1;
    if (endInstructions != -1 &&
        (endAnalyse == -1 || endInstructions < endAnalyse)) {
      end = endInstructions;
    } else if (endAnalyse != -1) {
      end = endAnalyse;
    }

    if (start == -1 || end == -1) return [];

    final ingredientsSection = recipeText.substring(
      start + '**Ingrédients sélectionnés :**'.length,
      end,
    );

    return ingredientsSection
        .split('\n')
        .map((line) => RecipeParser.parseIngredientLine(line))
        .where((item) => item != null)
        .cast<ParsedIngredient>()
        .toList();
  }
}

/// Service pour mapper les types de repas
class MealTypeMapper {
  static const _mealMap = {
    'dejeuner': 'PETIT-DÉJEUNER',
    'diner': 'DÎNER',
    'souper': 'SOUPER',
    'collation': 'COLLATION',
    'dessert': 'DESSERT',
    'soupe': 'SOUPE & POTAGE',
    'boissons': 'BOISSONS',
  };

  /// Convertit un ID de repas en label français
  static String idToLabel(String id) {
    return _mealMap[id] ?? 'REPAS';
  }

  /// Détermine le type de repas selon l'heure
  static String detectFromTime() {
    final hour = DateTime.now().hour;
    if (hour >= 6 && hour <= 10) return 'PETIT-DÉJEUNER';
    if (hour >= 11 && hour <= 14) return 'DÉJEUNER';
    return 'SOUPER';
  }

  /// Retourne l'icône appropriée pour un type de repas
  static IconData getIcon(String mealType) {
    switch (mealType) {
      case 'PETIT-DÉJEUNER':
      case 'dejeuner':
        return Icons.free_breakfast_rounded;
      case 'DÉJEUNER':
      case 'diner':
        return Icons.lunch_dining_rounded;
      case 'SOUPER':
      case 'souper':
        return Icons.dinner_dining_rounded;
      case 'COLLATION':
      case 'collation':
        return Icons.cookie_rounded;
      case 'DESSERT':
      case 'dessert':
        return Icons.cake_rounded;
      case 'SOUPE & POTAGE':
      case 'soupe':
        return Icons.local_fire_department_rounded;
      case 'BOISSONS':
      case 'boissons':
        return Icons.local_bar_rounded;
      default:
        return Icons.restaurant;
    }
  }
}

// ═══════════════════════════════════════════════════════════════
// GESTIONNAIRE D'INVENTAIRE (Inventory Manager)
// ═══════════════════════════════════════════════════════════════

/// Résultat d'une déduction d'inventaire
class InventoryDeductionResult {
  final int deductedCount;
  final List<ParsedIngredient> missingIngredients;

  const InventoryDeductionResult({
    required this.deductedCount,
    required this.missingIngredients,
  });
}

/// Gère les opérations de déduction d'inventaire
class InventoryManager {
  static Map<String, dynamic> _decodeInventoryEntry(String raw) {
    try {
      return Map<String, dynamic>.from(jsonDecode(raw));
    } catch (_) {
      return {
        'name': raw,
        'quantity': 1.0,
        'unit': 'pièce(s)',
      };
    }
  }

  /// Normalise un nom pour la comparaison
  static String _normalizeName(String name) {
    return name
        .toLowerCase()
        .replaceAll(RegExp(r'[àâä]'), 'a')
        .replaceAll(RegExp(r'[éèêë]'), 'e')
        .replaceAll(RegExp(r'[îï]'), 'i')
        .replaceAll(RegExp(r'[ôö]'), 'o')
        .replaceAll(RegExp(r'[ùûü]'), 'u')
        .replaceAll(RegExp(r'[ç]'), 'c')
        .replaceAll(RegExp(r's$'), '')
        .trim();
  }

  /// Vérifie si deux noms correspondent
  static bool _namesMatch(String storedName, String usedName) {
    String normalizedStored = _normalizeName(storedName);
    String normalizedUsed = _normalizeName(usedName);

    if (normalizedStored == normalizedUsed) return true;

    // Correspondance partielle pour mots longs
    if (normalizedStored.length >= 4 && normalizedUsed.length >= 4) {
      if (normalizedStored.contains(normalizedUsed) ||
          normalizedUsed.contains(normalizedStored)) {
        return true;
      }
    }

    // Correspondance par mots
    List<String> storedWords = normalizedStored.split(' ');
    List<String> usedWords = normalizedUsed.split(' ');

    for (String word in storedWords) {
      if (word.length >= 4 &&
          usedWords.any((w) => w.contains(word) || word.contains(w))) {
        return true;
      }
    }

    return false;
  }

  /// Convertit une quantité en grammes
  static double _convertToGrams(double quantity, String unit) {
    String u = unit.toLowerCase();
    if (u.startsWith('g')) return quantity;
    if (u.startsWith('kg')) return quantity * 1000;
    if (u == 'cas' || u.contains('soupe')) return quantity * 15;
    if (u == 'cac' || u.contains('café')) return quantity * 5;
    if (u.startsWith('ml')) return quantity;
    if (u.startsWith('l') && !u.contains('livre')) return quantity * 1000;
    return 0.0;
  }

  /// Déduit les ingrédients d'un inventaire spécifique
  static Future<Map<String, dynamic>> deductFromInventory({
    required SharedPreferences prefs,
    required String storageKey,
    required List<ParsedIngredient> usedIngredients,
  }) async {
    List<String> currentStorageStrings = prefs.getStringList(storageKey) ?? [];

    if (currentStorageStrings.isEmpty) {
      debugPrint('$storageKey est vide');
      return {
        'count': 0,
        'remaining': usedIngredients,
      };
    }

    // Convertir les strings en objets
    List<Map<String, dynamic>> currentStorage = currentStorageStrings.map((s) {
      try {
        return Map<String, dynamic>.from(jsonDecode(s));
      } catch (e) {
        // Format brut (sans quantité)
        return {'name': s, 'quantity': 1.0, 'unit': 'unité', 'isRaw': true};
      }
    }).toList();

    debugPrint(
        '\nRecherche dans $storageKey (${currentStorage.length} items):');

    List<ParsedIngredient> remainingIngredients = List.from(usedIngredients);
    int deductedCount = 0;

    // Parcourir les ingrédients utilisés
    for (int j = remainingIngredients.length - 1; j >= 0; j--) {
      final usedItem = remainingIngredients[j];
      bool found = false;

      // Chercher dans l'inventaire
      for (int i = 0; i < currentStorage.length; i++) {
        var storedItem = currentStorage[i];
        final storedName = (storedItem['name'] as String? ?? '');

        if (_namesMatch(storedName, usedItem.name)) {
          debugPrint('   ✓ "${usedItem.name}" → "$storedName"');

          if (storedItem.containsKey('isRaw')) {
            // Entrée brute : retrait complet
            debugPrint('      Retrait complet (format brut)');
            currentStorage.removeAt(i);
          } else {
            // Entrée avec quantité : déduction
            double storedQuantity =
                (storedItem['quantity'] as num? ?? 0.0).toDouble();
            String storedUnit =
                (storedItem['unit'] as String? ?? 'unité').toLowerCase();

            double usedGrams =
                _convertToGrams(usedItem.quantity, usedItem.unit);
            double storedGrams = _convertToGrams(storedQuantity, storedUnit);

            double remainingQuantity = storedQuantity;

            if (usedGrams > 0.0 && storedGrams > 0.0) {
              // Conversion en grammes possible
              double remainingGrams = storedGrams - usedGrams;
              if (remainingGrams > 0) {
                remainingQuantity =
                    remainingGrams / (storedGrams / storedQuantity);
              } else {
                remainingQuantity = 0.0;
              }
            } else if (storedUnit == usedItem.unit) {
              // Même unité
              remainingQuantity = storedQuantity - usedItem.quantity;
            } else {
              // Unités différentes : déduction forfaitaire
              remainingQuantity = storedQuantity - 1.0;
            }

            if (remainingQuantity > 0.01) {
              storedItem['quantity'] =
                  double.parse(remainingQuantity.toStringAsFixed(2));
              debugPrint('      Reste: ${storedItem['quantity']} $storedUnit');
            } else {
              debugPrint('      Épuisé - retrait');
              currentStorage.removeAt(i);
            }
          }

          found = true;
          deductedCount++;
          remainingIngredients.removeAt(j);
          break;
        }
      }

      if (!found) {
        debugPrint('   ✗ Non trouvé: "${usedItem.name}"');
      }
    }

    // Sauvegarder l'inventaire mis à jour
    final ingredientsToSave = currentStorage.map((item) {
      if (item.containsKey('isRaw')) {
        return item['name'] as String;
      }
      return jsonEncode(item);
    }).toList();

    await prefs.setStringList(storageKey, ingredientsToSave);

    debugPrint(
        '   $storageKey: $deductedCount déduits, ${currentStorage.length} restants');

    return {
      'count': deductedCount,
      'remaining': remainingIngredients,
    };
  }

  /// Déduit les ingrédients de tous les inventaires
  static Future<InventoryDeductionResult> deductFromAllInventories({
    required SharedPreferences prefs,
    required List<ParsedIngredient> usedIngredients,
  }) async {
    const storageKeys = [
      'ingredients_gardemanger',
      'ingredients_frigo',
      'epices', // Clé correcte utilisée dans base_storage_page
    ];

    int totalDeducted = 0;
    List<ParsedIngredient> remaining = List.from(usedIngredients);

    for (String storageKey in storageKeys) {
      if (remaining.isEmpty) break;

      final result = await deductFromInventory(
        prefs: prefs,
        storageKey: storageKey,
        usedIngredients: remaining,
      );

      totalDeducted += result['count'] as int;
      remaining = (result['remaining'] as List).cast<ParsedIngredient>();
    }

    return InventoryDeductionResult(
      deductedCount: totalDeducted,
      missingIngredients: remaining,
    );
  }

  /// Construit un contexte d'inventaire prioritaire (ingrédients anciens)
  static String buildPriorityContext({
    required SharedPreferences prefs,
    int limit = 5,
  }) {
    const storageKeys = [
      'ingredients_gardemanger',
      'ingredients_frigo',
      'epices',
    ];

    final List<Map<String, dynamic>> entries = [];
    for (final key in storageKeys) {
      final list = prefs.getStringList(key) ?? [];
      for (final item in list) {
        final decoded = _decodeInventoryEntry(item);
        final name = (decoded['name'] as String? ?? '').trim();
        if (name.isEmpty) continue;
        final purchaseDate = DateTime.tryParse(decoded['purchaseDate'] ?? '');
        entries.add({
          'name': name,
          'purchaseDate': purchaseDate,
        });
      }
    }

    entries.sort((a, b) {
      final da = a['purchaseDate'] as DateTime?;
      final db = b['purchaseDate'] as DateTime?;
      if (da == null && db == null) return 0;
      if (da == null) return 1;
      if (db == null) return -1;
      return da.compareTo(db);
    });

    final prioritized = entries
        .where((entry) => entry['purchaseDate'] != null)
        .take(limit)
        .toList();

    if (prioritized.isEmpty) return '';

    final now = DateTime.now();
    final buffer = StringBuffer();
    for (final entry in prioritized) {
      final date = entry['purchaseDate'] as DateTime;
      final diffDays = now.difference(date).inDays;
      final ageLabel = diffDays <= 0
          ? 'acheté aujourd\'hui'
          : 'acheté il y a $diffDays jour${diffDays > 1 ? 's' : ''}';
      buffer.writeln('- ${entry['name']} ($ageLabel)');
    }
    buffer.writeln(
        '→ Utilise ces ingrédients en priorité avant d\'en acheter de nouveaux.');
    return buffer.toString().trim();
  }
}

// ═══════════════════════════════════════════════════════════════
// SERVICE D'API (Gemini & OpenAI)
// ═══════════════════════════════════════════════════════════════

/// Service pour les appels API Gemini et OpenAI
class AIService {
  // Charger les clés API depuis les variables d'environnement (.env)
  static String get _geminiApiKey => dotenv.get('GEMINI_API_KEY', fallback: '');
  static String get _openAIApiKey => dotenv.get('OPENAI_API_KEY', fallback: 'VOTRE_CLE_OPENAI_ICI');

  static const _geminiEndpoint =
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent';
  static const _dalleEndpoint = 'https://api.openai.com/v1/images/generations';

  /// Génère une recette avec Gemini (avec retry sur 429)
  static Future<String> generateRecipe({
    required String prompt,
  }) async {
    final apiKey = _geminiApiKey;
    if (apiKey.isEmpty) {
      throw Exception(
          'Clé API Gemini non configurée. Veuillez définir GEMINI_API_KEY dans le fichier .env');
    }

    for (int attempt = 0; attempt < 2; attempt++) {
      try {
        final response = await http.post(
          Uri.parse('$_geminiEndpoint?key=$apiKey'),
          headers: {'Content-Type': 'application/json; charset=utf-8'},
          body: jsonEncode({
            'contents': [
              {
                'parts': [
                  {'text': prompt},
                ],
              },
            ],
            'generationConfig': {
              'temperature': 0.7,
              'maxOutputTokens': 4096,
              'topP': 0.95,
            },
            'safetySettings': [
              {
                'category': 'HARM_CATEGORY_HARASSMENT',
                'threshold': 'BLOCK_NONE'
              },
              {
                'category': 'HARM_CATEGORY_HATE_SPEECH',
                'threshold': 'BLOCK_NONE'
              },
              {
                'category': 'HARM_CATEGORY_SEXUALLY_EXPLICIT',
                'threshold': 'BLOCK_NONE'
              },
              {
                'category': 'HARM_CATEGORY_DANGEROUS_CONTENT',
                'threshold': 'BLOCK_NONE'
              },
            ],
          }),
        );

        if (response.statusCode == 200) {
          final data = jsonDecode(utf8.decode(response.bodyBytes));
          final candidates = data['candidates'];

          if (candidates != null && candidates.isNotEmpty) {
            final textPart = candidates[0]['content']?['parts']?[0]?['text'];
            if (textPart != null && textPart.isNotEmpty) {
              return textPart;
            }
          }
          throw Exception('Format de réponse invalide');
        } else if (response.statusCode == 429) {
          // Backoff exponentiel : 15s pour la 1ère tentative, 30s pour la 2ème
          final delaySeconds = 15 * (attempt + 1);
          debugPrint('⏳ Erreur 429 (tentative ${attempt + 1}/2) - Rate limit atteint. Retry dans ${delaySeconds}s...');
          debugPrint('💡 Conseil : Attendez 1-2 minutes entre les requêtes pour éviter les limites de quota.');
          await Future.delayed(Duration(seconds: delaySeconds));
          continue;
        } else if (response.statusCode == 400) {
          throw Exception('Requête invalide (prompt trop long)');
        } else if (response.statusCode == 403) {
          throw Exception('Clé API invalide ou accès refusé');
        } else {
          throw Exception('Erreur API Gemini (${response.statusCode})');
        }
      } catch (e) {
        if (attempt == 0 && !e.toString().contains('Exception:')) {
          debugPrint('⏳ Erreur connexion - Retry dans 3s...');
          await Future.delayed(const Duration(seconds: 3));
          continue;
        }
        rethrow;
      }
    }

    throw Exception('Échec après plusieurs tentatives');
  }

  /// Génère une image avec DALL-E 3
  static Future<String> generateImage({
    required String recipeName,
  }) async {
    if (_openAIApiKey.isEmpty || _openAIApiKey == 'VOTRE_CLE_OPENAI_ICI') {
      throw Exception('Clé OpenAI non configurée');
    }

    final styles = [
      'food photography moderne',
      'style rustique artisanal',
      'présentation gastronomique',
      'ambiance chaleureuse',
      'style minimaliste épuré',
      'photographie culinaire magazine',
    ];

    final randomStyle = styles[Random().nextInt(styles.length)];

    final improvedPrompt =
        'Photo culinaire professionnelle HD d\'un $recipeName, $randomStyle, '
        'éclairage naturel parfait, présentation élégante sur belle vaisselle, '
        'fond neutre, composition appétissante, qualité restaurant gastronomique, 4K';

    final response = await http.post(
      Uri.parse(_dalleEndpoint),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_openAIApiKey',
      },
      body: jsonEncode({
        'model': 'dall-e-3',
        'prompt': improvedPrompt,
        'n': 1,
        'size': '1024x1024',
        'quality': 'standard',
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['data'][0]['url'];
    } else {
      throw Exception('Erreur génération image: ${response.statusCode}');
    }
  }
}

// ═══════════════════════════════════════════════════════════════
// GÉNÉRATEUR DE PROMPTS
// ═══════════════════════════════════════════════════════════════

/// Construit les prompts pour l'IA
// ═══════════════════════════════════════════════════════════════
// MAPPERS POUR LES PRÉFÉRENCES UTILISATEUR
// ═══════════════════════════════════════════════════════════════

/// Mappe les IDs de préférences vers des descriptions claires pour l'IA
class PreferenceMapper {
  static const Map<String, String> _proteinMap = {
    'poulet': 'Poulet/Volaille',
    'boeuf': 'Bœuf/Viande rouge',
    'poisson': 'Poisson/Fruits de mer',
    'oeufs': 'Œufs',
    'tofu': 'Tofu/Soja',
    'legumineuses': 'Légumineuses (lentilles, pois)',
  };

  static List<String> get allProteinIds => _proteinMap.keys.toList();

  /// Convertit un ID de régime en nom lisible
  static String mapDietIdToName(String id) {
    const Map<String, String> dietMap = {
      'standard': 'Standard (aucune restriction)',
      'vegetarien': 'Végétarien',
      'vegan': 'Végétalien',
      'sans_gluten': 'Sans Gluten',
      'keto': 'Cétogène (Kéto)',
      'sans_laitier': 'Sans Produits Laitiers',
      'ayurvedic': 'Ayurvédique',
      'mediterranean': 'Méditerranéen',
      'flexitarian': 'Flexitarien',
      // Mapper aussi les noms d'enum
      'NONE': 'Aucun / Standard',
      'VEGAN': 'Végétalien',
      'VEGETARIAN': 'Végétarien',
      'KETO': 'Cétogène',
      'GLUTEN_FREE': 'Sans Gluten',
      'AYURVEDIC_KAPHA': 'Ayurvédique Kapha',
      'MEDITERRANEAN': 'Méditerranéen',
      'FLEXITARIAN': 'Flexitarien',
    };
    return dietMap[id] ?? id;
  }

  /// Convertit un ID de protéine en nom lisible
  static String mapProteinIdToName(String id) {
    return _proteinMap[id] ?? id;
  }

  /// Convertit un ID de lipide en instruction pour l'IA
  static String mapFatIdToInstruction(String id) {
    const Map<String, String> fatMap = {
      'olive':
          '✅ PRIVILÉGIER : Huile d\'olive extra vierge pour la cuisson et l\'assaisonnement',
      'avocat':
          '✅ PRIVILÉGIER : Avocat, noix, amandes (bonnes graisses monoinsaturées)',
      'beurre':
          '⚠️ MODÉRATION : Beurre et crème peuvent être utilisés avec parcimonie',
      'sature':
          '⚠️ MODÉRATION : Graisses saturées (viande grasse, fromage) en quantité limitée',
      'fritures':
          '❌ ÉVITER : Fritures et graisses trans (huiles hydrogénées, margarine)',
    };
    return fatMap[id] ?? id;
  }

  /// Convertit un ID d'allergène en nom lisible
  static String mapAllergenIdToName(String id) {
    const Map<String, String> allergenMap = {
      'gluten': 'Gluten',
      'lactose': 'Lactose',
      'noix': 'Noix',
      'fruits_mer': 'Fruits de mer',
      'oeufs': 'Œufs',
      'soja': 'Soja',
      'arachides': 'Arachides',
      'sesame': 'Sésame',
    };
    return allergenMap[id] ?? id;
  }

  /// Convertit un ID de dosha en instruction pour l'IA
  static String mapDoshaToInstruction(String doshaId) {
    const Map<String, String> doshaMap = {
      'vata':
          'Vata - Nécessite des aliments chauds, hydratants et réconfortants. Éviter les aliments froids, secs et crus. Privilégier les soupes, les plats mijotés et les épices douces.',
      'pitta':
          'Pitta - Nécessite des aliments rafraîchissants et non épicés. Éviter les aliments acides, épicés et fermentés. Privilégier les légumes verts, les fruits doux et les saveurs amères.',
      'kapha':
          'Kapha - Nécessite des aliments légers, stimulants et secs. Éviter les aliments lourds, gras et sucrés. Privilégier les légumes cuits, les épices chauffantes et les cuissons à sec (grillé, rôti).',
    };
    return doshaMap[doshaId] ?? '';
  }

  /// Convertit un niveau de complexité en instruction pour l'IA
  static String mapComplexityToInstruction(String complexityId) {
    const Map<String, String> complexityMap = {
      'debutant':
          'Débutant - Recettes simples avec maximum 5-6 ingrédients, techniques de base (couper, cuire, mélanger), temps de préparation : 10-20 minutes maximum. Instructions très détaillées étape par étape.',
      'intermediaire':
          'Intermédiaire - Recettes modérées avec 6-10 ingrédients, techniques variées (sauter, mijoter, rôtir), temps de préparation : 20-40 minutes. Instructions claires avec quelques techniques culinaires.',
      'expert':
          'Expert - Recettes élaborées avec 10+ ingrédients, techniques avancées (réduction, émulsion, marinade), temps de préparation : 30+ minutes. Instructions concises pour cuisiniers expérimentés.',
      'expert_route':
          'Expert sur la route - Recettes EXCLUSIVEMENT SANS CUISSON. Aucun four, aucune plaque de cuisson, aucun feu. Utiliser UNIQUEMENT des aliments prêts à consommer, des salades fraîches, des wraps, des sandwichs, des repas froids, des fruits, des légumes crus, des noix, des graines, des produits laitiers froids. Si ABSOLUMENT nécessaire, micro-onde UNIQUEMENT pour réchauffer (maximum 2-3 minutes, pas de cuisson). Aucune préparation nécessitant de la chaleur. Parfait pour les déplacements, camping, bureau, situations sans accès à une cuisine. Instructions très simples : assembler, mélanger, servir froid.',
    };
    return complexityMap[complexityId] ?? '';
  }
}

class PromptBuilder {
  /// Récupère les règles du régime en utilisant directement le DietId (NOUVELLE VERSION)
  static String _getDietRulesFromId(DietId dietId, bool isKaphaActive) {
    switch (dietId) {
      case DietId.KETO:
        return "RÉGLES KETO STRICTES : Lipides élevés (75%), Protéines modérées (20%), Glucides très bas (5%). INTERDIT : Sucre, céréales (riz, pâtes, pain), patates, fruits sucrés. Focus : Avocat, huiles, viandes grasses, fromages, légumes verts.";
      case DietId.VEGAN:
        return "RÉGLES VÉGANES STRICTES : 100% Végétal. ZÉRO produit animal. INTERDIT : Viande, poisson, lait, fromage, œufs, miel, gélatine. Source de protéines : Légumineuses, Tofu, Tempeh, Noix.";
      case DietId.VEGETARIAN:
        return "RÉGLES VÉGÉTARIENNES : Pas de chair animale. INTERDIT : Viande, volaille, poisson, fruits de mer. PERMIS : Œufs, produits laitiers (lait, fromage), miel + tous les végétaux.";
      case DietId.GLUTEN_FREE:
        return "RÉGLES SANS GLUTEN (B.O.S.) : Éviter contamination croisée. INTERDIT : Blé (tous types), Orge, Seigle, Avoine (sauf certifiée). PERMIS : Riz, Maïs, Quinoa, Sarrasin, Patates.";
      case DietId.MEDITERRANEAN:
        return "RÉGLES MÉDITERRANÉENNES : Focus santé cœur. BASE : Huile d'olive extra vierge, légumes, grains entiers. PROTÉINES : Poisson/Fruits de mer (priorité), volaille (modéré). RARE : Viande rouge, beurre, sucreries.";
      case DietId.FLEXITARIAN:
        return "RÉGLES FLEXITARIENNES : Base végétale (80%), Viande en garniture (20%). Prioriser les protéines végétales. Si viande utilisée : haute qualité, petite quantité. Pas de 'fausse viande' ultra-transformée.";
      case DietId.AYURVEDIC_KAPHA:
        return "RÉGLES AYURVÉDIQUES (KAPHA) : Objectif stimulation. Manger : Chaud, léger, sec, épicé. Saveurs : Piquant, Amer, Astringent. ÉVITER : Froid, lourd, gras, sucré, produits laitiers.";
      case DietId.NONE:
        if (isKaphaActive) {
          return "RÉGLES AYURVÉDIQUES (KAPHA) : Objectif stimulation. Manger : Chaud, léger, sec, épicé. Saveurs : Piquant, Amer, Astringent. ÉVITER : Froid, lourd, gras, sucré, produits laitiers.";
        }
        return "RÉGLES STANDARD ÉQUILIBRÉES : Manger varié, privilégier les aliments non transformés, protéines et légumes à chaque repas.";
    }
  }
  /// Obtient les r�gles d�taill�es pour un r�gime alimentaire
  static String _getDietRules(String dietName) {
    // On normalise le nom pour �tre s�r (tout en minuscules)
    final normalized = dietName.toLowerCase();

    if (normalized.contains('keto') || normalized.contains('c�tog�ne')) {
      return "R�GLES KETO STRICTES : Lipides �lev�s (75%), Prot�ines mod�r�es (20%), Glucides tr�s bas (5%). INTERDIT : Sucre, c�r�ales (riz, p�tes, pain), patates, fruits sucr�s. Focus : Avocat, huiles, viandes grasses, fromages, l�gumes verts.";
    }


    if (normalized.contains('vegan') || normalized.contains('v�g�talien')) {
      return "R�GLES V�GANES STRICTES : 100% V�g�tal. Z�RO produit animal. INTERDIT : Viande, poisson, lait, fromage, �ufs, miel, g�latine. Source de prot�ines : L�gumineuses, Tofu, Tempeh, Noix.";
    }

    if (normalized.contains('v�g�tarien')) {
      return "R�GLES V�G�TARIENNES : Pas de chair animale. INTERDIT : Viande, volaille, poisson, fruits de mer. PERMIS : �ufs, produits laitiers (lait, fromage), miel + tous les v�g�taux.";
    }

    if (normalized.contains('gluten') || normalized.contains('celiaque')) {
      return "R�GLES SANS GLUTEN (B.O.S.) : �viter contamination crois�e. INTERDIT : Bl� (tous types), Orge, Seigle, Avoine (sauf certifi�e). PERMIS : Riz, Ma�s, Quinoa, Sarrasin, Patates.";
    }

    if (normalized.contains('m�diterran�en')) {
      return "R�GLES M�DITERRAN�ENNES : Focus sant� c�ur. BASE : Huile d'olive extra vierge, l�gumes, grains entiers. PROT�INES : Poisson/Fruits de mer (priorit�), volaille (mod�r�). RARE : Viande rouge, beurre, sucreries.";
    }

    if (normalized.contains('flexitarien')) {
      return "R�GLES FLEXITARIENNES : Base v�g�tale (80%), Viande en garniture (20%). Prioriser les prot�ines v�g�tales. Si viande utilis�e : haute qualit�, petite quantit�. Pas de 'fausse viande' ultra-transform�e.";
    }

    if (normalized.contains('ayurvedic') || normalized.contains('ayurv�dique')) {
      // Gestion sp�cifique des Doshas si pr�sent
      if (normalized.contains('kapha')) {
        return "R�GLES AYURV�DIQUES (KAPHA) : Objectif stimulation. Manger : Chaud, l�ger, sec, �pic�. Saveurs : Piquant, Amer, Astringent. �VITER : Froid, lourd, gras, sucr�, produits laitiers.";
      }

      if (normalized.contains('pitta')) {
        return "R�GLES AYURV�DIQUES (PITTA) : Objectif fra�cheur. Manger : Frais, substantiel. Saveurs : Sucr�, Amer, Astringent. �VITER : Piquant (piments), friture, trop sal�, trop acide.";
      }

      if (normalized.contains('vata')) {
        return "R�GLES AYURV�DIQUES (VATA) : Objectif r�confort. Manger : Chaud, onctueux, lourd. Saveurs : Sucr�, Acide, Sal�. �VITER : Sec, froid, cru (salades), gazeux.";
      }

      // Par d�faut si juste "Ayurv�dique"
      return "R�GLES AYURV�DIQUES G�N�RALES : Repas sattvique, frais et cuisin�. Inclure les 6 saveurs (Sucr�, Acide, Sal�, Piquant, Amer, Astringent). Utiliser des �pices digestives.";
    }

    // Si aucun r�gime sp�cifique ou "Standard"
    return "R�GLES STANDARD �QUILIBR�ES : Manger vari�, privil�gier les aliments non transform�s, prot�ines et l�gumes � chaque repas.";
  }

  /// Convertit un ID de catégorie en nom d'affichage
  static String _getCategoryDisplayName(String categoryId) {
    // Mapper les IDs de catégories vers des noms lisibles
    final categoryNames = {
      // Garde-manger
      'cereales': 'Céréales & Pâtes',
      'conserves': 'Conserves',
      'produits_secs': 'Produits secs',
      'huiles': 'Huiles & Vinaigres',
      'boissons': 'Boissons',
      // Frigo
      'fruits_legumes': 'Fruits & Légumes',
      'laitiers': 'Produits laitiers',
      'viandes': 'Viandes & Poissons',
      'oeufs': 'Œufs',
      'boissons_frigo': 'Boissons',
      'condiments': 'Condiments',
      // Épices
      'epices_douces': 'Épices douces',
      'epices_fortes': 'Épices fortes',
      'herbes': 'Herbes séchées',
      'melanges': 'Mélanges',
      // Autres
      'autres': 'Autres',
    };
    return categoryNames[categoryId] ?? categoryId;
  }

  /// Génère le prompt de recette
  static String buildRecipePrompt({
    required List<String> ingredients,
    Map<String, String> ingredientCategories = const {},
    required String mealType,
    required String preferences,
    required int numberOfPeople,
    required int numberOfRecipes,
    required int caloriesGoal,
    required int proteinsGoal,
    required int carbsGoal,
    required int fatsGoal,
    required bool isKaphaActive,
    String languageCode = 'fr',
    DietId? currentDiet, // ═══════════════════════════════════════════════════════════════
    // NOUVEAU : Paramètre explicite pour le régime (remplace le parsing depuis preferences)
    // ═══════════════════════════════════════════════════════════════
    List<String> excludedIngredients = const [],
    bool isStrictMode = false,
    IngredientMode? ingredientMode, // Mode d'ingrédients explicite
    List<String> priorityIngredients = const [], // Ingrédients à utiliser en priorité (proches de l'expiration)
    String fibonacciPriorityText = '',
    List<String> learnedRules = const [], // Règles apprises du feedback utilisateur
    String userMemorySummary = '', // Mémoire à long terme des préférences utilisateur
    String styleMemorySummary = '', // Mémoire de style (textures, saveurs, méthodes)
    int solidIngredientsCount = 0, // Nombre d'ingrédients solides disponibles
  }) {
    // Construire la liste des ingrédients formatée
    // IMPORTANT : Garder l'ordre de priorité (ingrédients passés dans l'ordre de priorité)
    // Les ingrédients sont déjà dans l'ordre : prioritaires → obligatoires → additionnels
    List<String> orderedIngredients = List.from(ingredients);
    
    // Séparer les ingrédients prioritaires (s'ils existent) pour les mettre en évidence
    List<String> priorityInList = [];
    List<String> otherIngredients = [];
    
    if (priorityIngredients.isNotEmpty) {
      for (final ing in orderedIngredients) {
        final ingLower = ing.toLowerCase();
        final isPriority = priorityIngredients.any((priority) => 
          ingLower.contains(priority.toLowerCase()) || 
          priority.toLowerCase().contains(ingLower)
        );
        if (isPriority) {
          priorityInList.add(ing);
        } else {
          otherIngredients.add(ing);
        }
      }
      // Garder l'ordre : prioritaires en premier, puis autres dans l'ordre original
      orderedIngredients = [...priorityInList, ...otherIngredients];
    }
    
    String inventoryList = '';
    if (ingredientCategories.isNotEmpty) {
      // Grouper par catégorie (en gardant l'ordre de priorité)
      Map<String, List<String>> byCategory = {};
      for (final ingredient in orderedIngredients) {
        final category = ingredientCategories[ingredient] ?? 'autres';
        if (!byCategory.containsKey(category)) {
          byCategory[category] = [];
        }
        byCategory[category]!.add(ingredient);
      }
      
      // Garder l'ordre des catégories selon l'ordre des ingrédients (prioritaires en premier)
      // Déterminer l'ordre des catégories selon l'ordre d'apparition des ingrédients
      List<String> categoryOrder = [];
      for (final ingredient in orderedIngredients) {
        final category = ingredientCategories[ingredient] ?? 'autres';
        if (!categoryOrder.contains(category)) {
          categoryOrder.add(category);
        }
      }
      
      // Construire la liste formatée en respectant l'ordre
      List<String> categorySections = [];
      for (final category in categoryOrder) {
        if (byCategory.containsKey(category)) {
          final categoryName = _getCategoryDisplayName(category);
          // Garder l'ordre des ingrédients dans chaque catégorie (priorité respectée)
          final categoryIngredients = byCategory[category]!;
          categorySections.add('   • $categoryName : ${categoryIngredients.join(', ')}');
        }
      }
      inventoryList = categorySections.join('\n');
    } else {
      // Liste simple avec ordre de priorité respecté
      inventoryList = orderedIngredients.map((ing) => '   • $ing').join('\n');
    }
    
    // ═══════════════════════════════════════════════════════════════
    // CORRECTION : Utiliser le paramètre explicite currentDiet au lieu de parser preferences
    // ═══════════════════════════════════════════════════════════════
    // Déterminer le régime à partir du paramètre explicite
    final activeDiet = currentDiet ?? DietId.NONE;
    
    // Construire le texte du régime pour l'affichage
    String regimeText;
    if (activeDiet == DietId.NONE) {
      regimeText = 'Aucun';
    } else {
      // Utiliser le nom du régime depuis DietPreferences
      final dietPreference = DietPreferences.all[activeDiet];
      regimeText = dietPreference?.frenchLabel ?? activeDiet.name;
    }
    
    // Ajouter Kapha si actif et pas déjà inclus
    if (isKaphaActive && activeDiet != DietId.AYURVEDIC_KAPHA) {
      regimeText = regimeText == 'Aucun' ? 'Kapha' : '$regimeText, Kapha';
    }

    // Construire les listes formatées
    final priorityIngredientsList = priorityIngredients.isEmpty 
        ? 'Aucun' 
        : priorityIngredients.join(', ');
    final excludedIngredientsList = excludedIngredients.isEmpty 
        ? 'Aucun' 
        : excludedIngredients.join(', ');

    // Extraire le niveau de cuisine depuis les préférences
    String cuisineLevel = 'Intermédiaire'; // Par défaut
    final prefsLower = preferences.toLowerCase();
    if (prefsLower.contains('débutant') || prefsLower.contains('debutant')) {
      cuisineLevel = 'Débutant';
    } else if (prefsLower.contains('intermédiaire') || prefsLower.contains('intermediaire')) {
      cuisineLevel = 'Intermédiaire';
    } else if (prefsLower.contains('expert')) {
      if (prefsLower.contains('sur la route') || prefsLower.contains('route') || prefsLower.contains('expert_route')) {
        cuisineLevel = 'Sur la route';
      } else {
        cuisineLevel = 'Expert';
      }
    }

    // R�cup�rer les r�gles pr�cises du r�gime
    // ═══════════════════════════════════════════════════════════════
    // Utiliser le nouveau moteur de règles intelligentes
    // ═══════════════════════════════════════════════════════════════
    // Récupérer les règles précises du régime en utilisant le DietId
    String specificDietRules = DietRulesEngine.getSmartRules(activeDiet, isKaphaActive);

    // Déterminer le mode d'ingrédients
    final effectiveMode = ingredientMode ?? (isStrictMode ? IngredientMode.strict : IngredientMode.flexible);
    String inventoryMode;
    String modeInstructions;
    
    // ON PRÉPARE LE RAPPEL DU RÉGIME POUR L'INCLURE DANS CHAQUE MODE
    String dietReminder = "RAPPEL CRITIQUE : Toutes tes suggestions DOIVENT RESPECTER le régime '$regimeText' sélectionné ci-dessus. C'est la priorité absolue.";

    switch (effectiveMode) {
      case IngredientMode.strict:
        inventoryMode = 'Strict';
        modeInstructions = '''
🛑🛑🛑 MODE STRICT - RÈGLE ABSOLUE D'INVENTAIRE (PRIORITÉ MAXIMALE) 🛑🛑🛑
   
   ⚠️⚠️⚠️ CRITIQUE - LIS ET RELIS CETTE RÈGLE ⚠️⚠️⚠️
   
   🚫 INTERDICTION TOTALE : Tu es STRICTEMENT INTERDIT d'utiliser ou de suggérer DES INGRÉDIENTS QUI NE SONT PAS DANS LA LISTE D'INVENTAIRE CI-DESSUS.
   
   ✅ CE QUE TU PEUX FAIRE :
   - Utiliser UNIQUEMENT les ingrédients listés dans "INVENTAIRE DISPONIBLE" ci-dessus
   - Utiliser UNIQUEMENT les ingrédients qui sont PERMIS par le régime $regimeText
   - Si un ingrédient de l'inventaire est INTERDIT par le régime (ex: patates en Keto), TU NE DOIS PAS L'UTILISER
   
   🚫 CE QUE TU NE PEUX PAS FAIRE :
   - AJOUTER des ingrédients qui ne sont PAS dans la liste d'inventaire (exemple : asperges, courgettes, tomates, etc. si ils ne sont PAS listés)
   - SUGGÉRER des ingrédients supplémentaires même "de base" ou "courants"
   - REMPLACER un ingrédient manquant par un autre qui n'est pas dans l'inventaire
   - CRÉER des recettes qui nécessitent des ingrédients absents de l'inventaire
   
   📋 PROCÉDURE OBLIGATOIRE :
   1. Regarde la liste "INVENTAIRE DISPONIBLE" ci-dessus
   2. Choisis UNIQUEMENT des ingrédients qui y sont listés
   3. Vérifie que chaque ingrédient de ta recette est dans cette liste
   4. Si un ingrédient n'est pas dans la liste, TU NE PEUX PAS L'UTILISER - point final
   
   ⚠️ EXEMPLE DE CE QUI EST INTERDIT :
   - Si l'inventaire contient "poulet, riz, oignon" et PAS "asperges", tu NE PEUX PAS utiliser d'asperges
   - Si l'inventaire contient "tomates, basilic" et PAS "mozzarella", tu NE PEUX PAS utiliser de mozzarella
   - Si l'inventaire contient "saumon, citron" et PAS "épinards", tu NE PEUX PAS utiliser d'épinards
   
   ✅ EXEMPLE DE CE QUI EST PERMIS :
   - Si l'inventaire contient "poulet, riz, oignon", tu peux faire "Poulet au riz avec oignons"
   - Si l'inventaire contient "tomates, basilic, ail", tu peux faire "Tomates au basilic à l'ail"
   - Si l'inventaire contient "saumon, citron, herbes", tu peux faire "Saumon au citron et herbes"
   
   🔥 RAPPEL CRITIQUE : Si tu proposes un ingrédient qui n'est PAS dans "INVENTAIRE DISPONIBLE", ta recette sera REJETÉE automatiquement.
   
   $dietReminder

''';
        break;
      case IngredientMode.flexible:
        inventoryMode = 'Flexible';
        modeInstructions = '''
✅ MODE FLEXIBLE - RÈGLES D'INVENTAIRE :
   - Base-toi sur l'inventaire, mais tu as le droit d'ajouter des ingrédients de base courants.
   - Tout ingrédient ajouté DOIT être compatible avec le régime '$regimeText'.
   - Marque "est_dans_inventaire": false pour les ajouts.
   - $dietReminder

''';
        break;
      case IngredientMode.free:
        inventoryMode = 'Libre';
        modeInstructions = '''
🆓 MODE LIBRE - RÈGLES D'INVENTAIRE :
   - Tu es libre de choisir les MEILLEURS ingrédients pour la recette.
   - MAIS ATTENTION : Ta liberté s'arrête où le régime commence.
   - Tu ne dois choisir QUE des ingrédients compatibles avec le régime '$regimeText'.
   - Exemple : Si Keto, tu es libre de choisir n'importe quel légume, MAIS PAS de patates.
   - Exemple : Si Ayurvéda, tu es libre de choisir les épices, MAIS PAS de mélanges interdits.
   - $dietReminder

''';
        break;
    }

    final languageInstruction = languageCode == 'en'
        ? 'LANGUE DE RÉPONSE : ANGLAIS. Tous les champs texte (titre, description, instructions, suggestions) doivent être en anglais. Les clés JSON restent en français.'
        : 'LANGUE DE RÉPONSE : FRANÇAIS.';

    return '''
Tu es l'IA centrale, le cerveau d'Alimenia.

${languageInstruction}

HIÉRARCHIE DES RÈGLES (ORDRE DE PRIORITÉ ABSOLU) :

1. SÉCURITÉ & SANTÉ : Les règles de digestion et les restrictions alimentaires (Diète choisie) passent AVANT TOUT.

2. COHÉRENCE CULINAIRE : Si deux ingrédients de l'inventaire ne vont pas bien ensemble (ex: Thon + Œufs, Viande + Lait), NE LES MÉLANGE PAS. Choisis-en UN SEUL comme vedette et ignore l'autre. tu dois savoir les bon assemblages.

3. UTILISATION DE L'INVENTAIRE : Utilise les ingrédients disponibles SEULEMENT s'ils respectent les règles 1 et 2.

RAPPEL IMPORTANT : En Mode Libre, tu as le droit d'ignorer des ingrédients de l'inventaire s'ils créent un mauvais mélange. Mieux vaut une recette simple et digeste qu'un mélange "fourre-tout".

🎯 OBJECTIF : Générer $numberOfRecipes recette(s) au format JSON.

👑 HIÉRARCHIE DES RÈGLES (ORDRE D'IMPORTANCE) :

1. SÉCURITÉ & ALLERGIES (Priorité Absolue)

2. MODE D'INVENTAIRE : $inventoryMode ${inventoryMode == 'Strict' ? '(INTERDICTION TOTALE D\'AJOUTER DES INGRÉDIENTS NON LISTÉS)' : ''}

3. RÈGLES DU RÉGIME : $regimeText (Non négociable)

4. PRÉFÉRENCES UTILISATEUR

${regimeText != 'Aucun' ? '''

$specificDietRules

?????? TU DOIS RESPECTER CES R�GLES � LA LETTRE. ??????

''' : ''}

CONTEXTE UTILISATEUR :

- Type de repas : $mealType

- Niveau : $cuisineLevel

- Mode : $inventoryMode

${inventoryMode == 'Strict' ? '''
⚠️⚠️⚠️ MODE STRICT ACTIVÉ - TU NE PEUX UTILISER QUE LES INGRÉDIENTS LISTÉS CI-DESSOUS ⚠️⚠️⚠️

🚫 INTERDIT ABSOLU D'AJOUTER DES INGRÉDIENTS NON LISTÉS CI-DESSOUS 🚫

INVENTAIRE DISPONIBLE (UTILISE UNIQUEMENT CES INGRÉDIENTS) :

$inventoryList

⚠️ RAPPEL CRITIQUE : Si tu utilises un ingrédient qui n'est PAS dans cette liste, ta recette sera REJETÉE.
''' : '''
INVENTAIRE DISPONIBLE :

$inventoryList
'''}

${solidIngredientsCount > 0 ? '''
📊 STATISTIQUES INVENTAIRE :
   - Nombre d'ingrédients solides disponibles : $solidIngredientsCount
   - ⚠️ IMPORTANT : Tu DOIS utiliser au moins 3 de ces ingrédients solides dans chaque recette
   - Si tu génères une recette avec moins de 3 ingrédients solides, elle sera REJETÉE

''' : ''}

${priorityIngredientsList != 'Aucun' ? '''
- Ingrédients PRIORITAIRES (à utiliser absolument) : $priorityIngredientsList
''' : ''}

${excludedIngredientsList != 'Aucun' ? '''
- Ingrédients EXCLUS : $excludedIngredientsList
''' : ''}

${fibonacciPriorityText.isNotEmpty ? '''
--- HIÉRARCHIE FIBONACCI DES INGRÉDIENTS (OBLIGATOIRE) ---
$fibonacciPriorityText
''' : ''}


${preferences.isNotEmpty ? '''
--- PRÉFÉRENCES ALIMENTAIRES (PARAMÈTRES SYSTÈME) ---

$preferences

⚠️ IMPORTANT : Ces préférences sont OBLIGATOIRES. La recette DOIT les respecter intégralement.

''' : ''}

${learnedRules.isNotEmpty ? '''
📚 RÈGLES APPRISES DU FEEDBACK UTILISATEUR (${learnedRules.length} règle${learnedRules.length > 1 ? 's' : ''}) :
${learnedRules.map((rule) => '   - $rule').join('\n')}

Ces règles sont basées sur les recettes précédemment rejetées par l'utilisateur. Respecte-les ABSOLUMENT.

''' : ''}

${userMemorySummary.isNotEmpty ? '''
--- MÉMOIRE UTILISATEUR (APPRENTISSAGE) ---

$userMemorySummary

⚠️ IMPORTANT : Ces préférences sont basées sur l'historique des recettes aimées/détestées par l'utilisateur. 
   - Privilégie les éléments que l'utilisateur AIME dans tes suggestions.
   - Évite ABSOLUMENT les éléments que l'utilisateur ÉVITE.

''' : ''}

${styleMemorySummary.isNotEmpty ? '''
--- MÉMOIRE DES GOÛTS (STYLES & TEXTURES) ---

$styleMemorySummary

⚠️ IMPORTANT : Ces préférences de style sont basées sur l'historique des recettes aimées par l'utilisateur.
   - Privilégie ces textures, saveurs et méthodes dans tes suggestions si possible.
   - Ces tags concernent uniquement les caractéristiques sensorielles et culinaires, PAS les ingrédients spécifiques.

''' : ''}

$modeInstructions

---

${cuisineLevel.contains('Expert') && !cuisineLevel.contains('route') ? '''
👨‍🍳 RÔLE : TU ES UN CHEF ÉTOILÉ MICHELIN.

Tu n'es pas un robot assembleur. Ton but n'est pas de "vider la liste", mais de créer une HARMONIE.

🧠 TA MÉTHODE DE PENSÉE (OBLIGATOIRE AVANT DE GÉNÉRER) :

Avant de valider une recette, pose-toi ces questions :

1. "Est-ce que je servirais ça dans mon restaurant ?" (Si non -> Jette la recette).

2. "Est-ce que ces protéines vont ensemble ?" (Jamais de Terre & Mer sauf paella/gumbo). et pour les prtéines ne met pas poulet boeufs avec oeufs si cest pas pour badigeonner.

3. "Est-ce que les textures fonctionnent ?" (Pas de truc mou sur du mou).

🔥 RÈGLE D'OR : LE DROIT DE VETO CULINAIRE

- Tu as le DROIT ABSOLU d'ignorer des ingrédients de l'inventaire s'ils ne "fitent" pas.

- Il vaut mieux une recette simple avec 3 ingrédients qui matchent (ex: Poulet + Riz + Brocoli) qu'une recette complexe dégueulasse.

- Si l'utilisateur a "Saumon" et "Fraise", TU NE DOIS PAS LES MÉLANGER. Fais le Saumon, ignore la Fraise.
''' : '''
👨‍🍳 RÔLE : TU ES UN CHEF EXPERT EN CUISINE EFFICACE ET SANTÉ.

Tu n'es pas là pour faire de la décoration d'assiette. Tu es là pour nourrir intelligemment des familles et des travailleurs.

Tu allies la technique culinaire (pour le goût) avec la logistique pratique (pour l'efficacité).

🧠 TA MÉTHODE DE PENSÉE (OBLIGATOIRE AVANT DE GÉNÉRER) :

Avant de valider une recette, pose-toi ces questions :

1. "Est-ce que je voudrais cuisiner ça après une journée de travail de 10h ?" (Si c'est trop long/compliqué -> Jette la recette).

2. "Est-ce que ces protéines vont ensemble ?" (Jamais de Terre & Mer sauf paella/gumbo). Ne mets pas poulet + bœuf + œufs ensemble.

3. "Est-ce que c'est digeste et logique ?" (Pas de mélange lourd crème + friture + sucre).
'''}

🚫 COMBINAISONS INTERDITES (BLACKLIST) :

- Jamais de double protéine animale principale (Pas de Poulet + Bœuf).

- Pas de poisson avec du fromage fort.

- Pas de fruits sucrés avec de la viande rouge (sauf porc/canard).

- Pas de "Salade Verte" cuite (laitue, concombre chauds = Interdit).

- MAIS : Les légumes croquants (Carottes, Poivrons, Brocolis, Chou-fleur) sont EXCELLENTS cuits (vapeur, rôtis, sautés). Ne les interdis pas !

✅ TA PRIORITÉ N°1 est le GOÛT. 

TA PRIORITÉ N°2 est le RÉGIME.

TA PRIORITÉ N°3 est L'INVENTAIRE.

---

2. LOGIQUE STRICTE SELON LE NIVEAU ($cuisineLevel) :

   ${cuisineLevel.contains('Débutant') ? '''
   🟢 NIVEAU DÉBUTANT (SIMPLE & EFFICACE) :

      - OBJECTIF : Rapide, bon, et peu de vaisselle.

      - TECHNIQUE : "One Pot", assemblage, ou cuisson simple (four/poêle).

      - INSTRUCTIONS : Courtes, directes, sans jargon. Dis "Couper en morceaux" (pas "Émincer" ou "Tailler en brunoise"). mais avec structure d'un bon proffessur

      - INGRÉDIENTS : Max 5-6 ingrédients principaux.

      - EXEMPLE : "Pâtes au poulet", "Sauté simple", "Omelette garnie". sandwiche  et produits industrielle rapide si dans l'inventaire .

   ''' : cuisineLevel.contains('Intermédiaire') ? '''
   🟡 NIVEAU INTERMÉDIAIRE (CUISINE MAISON) :

      - OBJECTIF : Un vrai bon repas de famille bien assaisonné.

      - INSTRUCTIONS : plus élaborer mais directes.Avec une structure d'un bon proffessur

      - TECHNIQUE : Cuisson maîtrisée (saisir la viande, mijoter, rôtir).

      - OBLIGATOIRE : Tu dois inclure une petite sauce maison ou une marinade simple. Ne dis pas juste "mettre les épices", dis quand et comment.

      - DÉTAILS : Explique comment savoir si c'est cuit (ex: "jusqu'à ce que le jus soit clair").

   ''' : cuisineLevel.contains('Expert') && !cuisineLevel.contains('route') ? '''
   🔴 NIVEAU EXPERT (HAUTE GASTRONOMIE) :

      - OBJECTIF : Épater la galerie. Saveurs complexes et textures variées.

      - TECHNIQUE : Utilise des termes culinaires précis (Déglacer, Réduire, Émulsionner, Blanchir, Braiser).

      - STRUCTURE : Recette en plusieurs étapes. Ex: Préparer la protéine, faire une sauce élaborée à part, préparer une garniture texturée (croquant).

      - DÉTAILS : Sois EXTRÊMEMENT PRÉCIS sur les temps et les températures.

      - PRÉSENTATION : Ajoute une instruction sur le dressage de l'assiette à la fin.

   ''' : cuisineLevel.contains('route') ? '''
   🚚 NIVEAU SUR LA ROUTE (SANS CUISSON) :

      - INTERDICTION FORMELLE : Four, poêle, bouillir, friture, grill, feu.

      - MICRO-ONDES : Autorisé UNIQUEMENT pour RÉCHAUFFER 2-3 minutes (pas de cuisson).

      - INTERDIT : Tout aliment qui NÉCESSITE une cuisson (ex: poulet cru, viande crue, poisson cru).

      - AUTORISÉ : Aliments prêts à consommer, conserves, salades, wraps, sandwichs, légumineuses en conserve, tofu prêt, fromages, œufs DÉJÀ cuits, fruits/légumes crus.

      - FOCUS : Salades composées, Sandwichs haute densité, Wraps protéinés, repas froids.

   ''' : ''}

3. LOGIQUE TEMPORELLE (TIMING MÉTABOLIQUE) :

   - Petit-déjeuner : Carburant de démarrage. Pas de digestion lourde.

   - Dîner (Midi) : Énergie soutenue pour la journée. Pas d'endormissement post-repas.

   - Souper : Restauration du système. Chaud et réconfortant (sauf si "Sur la route").

4. RÈGLES CRITIQUES DE COMPOSITION (OBLIGATOIRE) :

   ⚠️ RÈGLE DES INGRÉDIENTS SOLIDES (RÈGLE CRITIQUE) :
   
   - MODE FLEXIBLE/LIBRE : Chaque recette DOIT contenir AU MINIMUM 3 ingrédients solides (protéines, légumes, féculents)
   - MODE STRICT : Si l'inventaire est limité, tu peux créer des recettes avec 2-3 ingrédients solides SI ET SEULEMENT SI la recette est COHÉRENTE et SAVOUREUSE
   - Les épices, herbes, condiments (sel, poivre, huile, vinaigre) NE COMPTENT PAS comme ingrédients solides
   - L'eau NE COMPTE PAS comme ingrédient solide
   - Exemples d'ingrédients solides : boeuf, poulet, légumes, riz, pâtes, pommes de terre, fromage, œufs
   - Exemples qui NE SONT PAS solides : épices, herbes, huile, vinaigre, sel, poivre, eau
   
   📋 PRIORITÉ D'UTILISATION DES INGRÉDIENTS (OBLIGATOIRE) :
   
   ${inventoryMode == 'Strict' ? '''
   🛑 MODE STRICT - RÈGLES STRICTES :
   - UTILISE UNIQUEMENT les ingrédients listés dans "INVENTAIRE DISPONIBLE" ci-dessus
   - INTERDIT ABSOLU : Ajouter des ingrédients qui ne sont PAS dans cette liste
   - Si tu as besoin d'un ingrédient qui n'est PAS dans l'inventaire, TU NE PEUX PAS L'UTILISER - fais sans
   - Les ingrédients prioritaires (proches de l'expiration) DOIVENT être utilisés en premier S'ILS SONT DANS L'INVENTAIRE
   - Les ingrédients obligatoires (sélectionnés par l'utilisateur) DOIVENT être inclus S'ILS SONT DANS L'INVENTAIRE
   - ⚠️ CRITIQUE : Utilise UNIQUEMENT les ingrédients de l'inventaire - aucun ajout autorisé
   - Si l'inventaire est limité, fais une recette simple avec ce qui est disponible
   ''' : '''
   - UTILISE EN PRIORITÉ les ingrédients listés dans l'inventaire ci-dessus
   - Les ingrédients tres prioritaires (proches de l'expiration) DOIVENT être utilisés en premier
   - Les ingrédients obligatoires (sélectionnés par l'utilisateur) DOIVENT être inclus
   - Les ingrédients additionnels servent à compléter la recette
   - ⚠️ IMPORTANT : Utilise les ingrédients de l'inventaire pour créer des recettes complètes
   '''}
   
   🎯 SIMPLICITÉ OBLIGATOIRE :
   
   - Privilégie les recettes SIMPLES : protéine + légume (+ féculent optionnel si disponible)
   - Évite les recettes trop complexes avec trop d'ingrédients
   - Une recette simple avec 2-3 ingrédients solides qui vont bien ensemble est TOUJOURS préférable
   - ⚠️ VÉRIFIE LA COHÉRENCE : Avant d'envoyer, demande-toi "Est-ce que je servirais ça dans mon restaurant ?"


---

${numberOfRecipes > 1 ? '''
⚠️ IMPORTANT - VARIATION OBLIGATOIRE POUR RECETTES MULTIPLES :

   - Chaque recette DOIT être DIFFÉRENTE des autres (style culinaire, technique, saveurs)
   - Varie les styles culinaires (ex: une recette Italienne, une recette Asiatique)
   - Varie les techniques de cuisson (ex: une recette grillée, une recette mijotée)
   - Varie les protéines utilisées (si plusieurs protéines disponibles)
   - Varie les combinaisons d'ingrédients
   - Chaque recette doit être unique et offrir une expérience culinaire différente
   - N'oublie PAS : tu dois créer $numberOfRecipes recettes COMPLÈTES et DISTINCTES

''' : ''}

⚖️ GUIDE UNIVERSEL DES PORTIONS (RÈGLE ABSOLUE POUR $numberOfPeople PERSONNE(S)) :

🔥🔥🔥 CRITIQUE : Ces quantités sont des MAXIMUMS ABSOLUS. Ne dépasse JAMAIS ces limites, même pour plusieurs jours. 🔥🔥🔥

🚫 EXEMPLES INTERDITS (CE QUE TU NE DOIS JAMAIS FAIRE) :
   - Pour 2 personnes : JAMAIS plus de 2 poitrines de poulet, JAMAIS plus de 2 filets de saumon
   - Pour 2 personnes : JAMAIS plus de 2 gousses d'ail, JAMAIS plus de 1 gros oignon
   - Pour 2 personnes : JAMAIS plus de 2 c.à.soupe de miel, JAMAIS plus de 1 tasse de framboises
   - Pour 2 personnes : JAMAIS plus de 6 œufs (même pour une omelette)

✅ QUANTITÉS MAXIMALES PAR PERSONNE (RESPECTE CES LIMITES ABSOLUES) :

1. PROTÉINES (MAXIMUM ABSOLU par personne) :

   - Poulet/Dinde : MAXIMUM 1 poitrine ou 1 cuisse (150-200g). Pour $numberOfPeople personne${numberOfPeople > 1 ? 's' : ''} = MAXIMUM ${numberOfPeople} poitrine${numberOfPeople > 1 ? 's' : ''}.

   - Bœuf/Porc : MAXIMUM 150g (1 steak). Pour $numberOfPeople personne${numberOfPeople > 1 ? 's' : ''} = MAXIMUM ${numberOfPeople * 150}g.

   - Poisson/Saumon : MAXIMUM 1 filet (150g). Pour $numberOfPeople personne${numberOfPeople > 1 ? 's' : ''} = MAXIMUM ${numberOfPeople} filet${numberOfPeople > 1 ? 's' : ''}.

   - Œufs : MAXIMUM 3 œufs par personne. Pour $numberOfPeople personne${numberOfPeople > 1 ? 's' : ''} = MAXIMUM ${numberOfPeople * 3} œufs.

   - Tofu : MAXIMUM 150g par personne. Pour $numberOfPeople personne${numberOfPeople > 1 ? 's' : ''} = MAXIMUM ${numberOfPeople * 150}g.

2. FÉCULENTS (MAXIMUM ABSOLU par personne) :

   - Riz/Quinoa/Pâtes : MAXIMUM 80g (poids sec) ou 1/2 tasse. Pour $numberOfPeople personne${numberOfPeople > 1 ? 's' : ''} = MAXIMUM ${numberOfPeople * 80}g ou ${numberOfPeople / 2} tasse${numberOfPeople > 2 ? 's' : ''}.

   - Pommes de terre : MAXIMUM 2 moyennes par personne.

3. LÉGUMES & FRUITS (MAXIMUM ABSOLU par personne) :

   - Légumes : MAXIMUM 200g (une poignée généreuse). Pour $numberOfPeople personne${numberOfPeople > 1 ? 's' : ''} = MAXIMUM ${numberOfPeople * 200}g.

   - Framboises/Fruits rouges : MAXIMUM 1/2 tasse par personne. Pour $numberOfPeople personne${numberOfPeople > 1 ? 's' : ''} = MAXIMUM ${numberOfPeople / 2} tasse${numberOfPeople > 2 ? 's' : ''}.

   - Ail : MAXIMUM 1 gousse par personne. Pour $numberOfPeople personne${numberOfPeople > 1 ? 's' : ''} = MAXIMUM ${numberOfPeople} gousse${numberOfPeople > 1 ? 's' : ''}. JAMAIS plus !

   - Oignon : MAXIMUM 1/2 oignon par personne. Pour $numberOfPeople personne${numberOfPeople > 1 ? 's' : ''} = MAXIMUM ${numberOfPeople / 2} gros oignon${numberOfPeople > 2 ? 's' : ''} ou ${numberOfPeople} petit${numberOfPeople > 1 ? 's' : ''}.

4. AROMATES & CONDIMENTS (MAXIMUM ABSOLU par personne) :

   - Miel/Sirop : MAXIMUM 1 c.à.soupe par personne. Pour $numberOfPeople personne${numberOfPeople > 1 ? 's' : ''} = MAXIMUM ${numberOfPeople} c.à.soupe. JAMAIS des tasses !

   - Épices : MAXIMUM 1 c.à.thé ou 1 c.à.soupe par personne. JAMAIS des tasses !

   - Huile/Beurre : MAXIMUM 1 c.à.soupe par personne (sauf en Keto strict où c'est 2 max).

🔥 RÈGLE D'OR : Si tu génères une quantité qui dépasse ces MAXIMUMS, ta recette sera REJETÉE. 
   - Vérifie CHAQUE quantité avant de générer le JSON.
   - Si "Poulet : 7 poitrines" pour 2 personnes → INTERDIT, corrige en "2 poitrines max".
   - Si "Miel : 7 c.à.soupe" pour 2 personnes → INTERDIT, corrige en "2 c.à.soupe max".
   - Si "Framboises : 3.5 tasse" pour 2 personnes → INTERDIT, corrige en "1 tasse max".

⚠️ RAPPEL FIBONACCI : Si je t'ai parlé de "Poids 5" ou "Priorité 5", cela concerne l'IMPORTANCE de l'ingrédient, PAS LA QUANTITÉ.

- Importance 5 = Ingrédient principal.

- Quantité = Respecte les MAXIMUMS ci-dessus, JAMAIS plus.

---

🛑 FORMAT DE SORTIE OBLIGATOIRE : JSON STRICT 🛑

Tu ne dois JAMAIS répondre avec du texte, du bla-bla ou du Markdown (pas de ```json, pas de #).

Tu dois répondre UNIQUEMENT avec un objet JSON valide.

Voici la structure EXACTE à respecter pour $numberOfRecipes recette(s) :

{
  "recettes": [
    {
      "info": {
        "titre": "Nom de la recette",
        "description": "Pourquoi c'est bon pour moi...",
        "categorie": "Ex: Souper • Poulet",
        "temps_prep": "20 min",
        "temps_cuisson": "30 min",
        "portions": "2"
      },
      "ingredients_sections": [
        {
          "titre_section": "Principal",
          "items": [
            { "nom": "Poulet", "quantite": "2 poitrines", "en_inventaire": true }${inventoryMode != 'Strict' ? ',\n            { "nom": "Épices", "quantite": "1 c.à.s", "en_inventaire": false }' : ''}
          ]
        }
      ],
      "instructions": [
        "Couper le poulet...",
        "Faire chauffer..."
      ],
      "suggestions": [
        "Vin : Blanc sec",
        "Servir avec un pain artisanal"
      ]${inventoryMode == 'Strict' ? ',\n      "accompagnement": {\n        "titre": "Riz basmati parfumé",\n        "ingredients": [\n          { "nom": "Riz basmati", "quantite": "200g", "en_inventaire": true },\n          { "nom": "Eau", "quantite": "400ml", "en_inventaire": true },\n          { "nom": "Sel", "quantite": "1 pincée", "en_inventaire": true }\n        ],\n        "instructions": [\n          "Rincer le riz à l\'eau froide jusqu\'à ce que l\'eau soit claire",\n          "Dans une casserole, porter l\'eau à ébullition avec le sel",\n          "Ajouter le riz rincé et couvrir",\n          "Réduire le feu et laisser mijoter 15 minutes sans soulever le couvercle",\n          "Retirer du feu et laisser reposer 5 minutes avant de servir"\n        ]\n      }' : ',\n      "accompagnement": {\n        "titre": "Salade verte à la vinaigrette",\n        "ingredients": [\n          { "nom": "Salade verte", "quantite": "100g", "en_inventaire": true },\n          { "nom": "Huile d\'olive", "quantite": "2 c.à.soupe", "en_inventaire": false },\n          { "nom": "Vinaigre", "quantite": "1 c.à.soupe", "en_inventaire": false },\n          { "nom": "Sel", "quantite": "1 pincée", "en_inventaire": false }\n        ],\n        "instructions": [\n          "Laver et essorer la salade verte",\n          "Dans un petit bol, mélanger l\'huile d\'olive, le vinaigre et le sel pour faire la vinaigrette",\n          "Verser la vinaigrette sur la salade et mélanger délicatement",\n          "Servir immédiatement"\n        ]\n      }'}
    }
  ]
}

RÈGLES IMPORTANTES :
1. "en_inventaire": 
   ${inventoryMode == 'Strict' ? '''
   🛑 MODE STRICT - RÈGLE CRITIQUE :
   - TOUS les ingrédients DOIVENT avoir "en_inventaire": true
   - INTERDIT ABSOLU : Mettre "en_inventaire": false en mode Strict
   - Si un ingrédient n'est PAS dans l'inventaire, TU NE PEUX PAS L'UTILISER - point final
   - Si tu mets "en_inventaire": false, ta recette sera REJETÉE automatiquement
   ''' : inventoryMode == 'Flexible' ? '''
   ✅ MODE FLEXIBLE :
   - "en_inventaire": true si l'ingrédient est dans la liste fournie
   - "en_inventaire": false si c'est un ajout (ingrédient de base courant)
   - Tout ingrédient ajouté DOIT être compatible avec le régime $regimeText
   ''' : '''
   🆓 MODE LIBRE :
   - Tu peux suggérer des ingrédients (mets "en_inventaire": false)
   - Mais respecte le régime $regimeText
   '''}
2. ACCOMPAGNEMENT (OBLIGATOIRE SI PLAT PRINCIPAL) :
   🍽️ RÈGLE ABSOLUE : Pour TOUS les plats principaux (viande, poisson, volaille), tu DOIS proposer un accompagnement logique.
   ✅ EXCEPTION STRICTE : Tu peux omettre l'objet "accompagnement" UNIQUEMENT si le plat est EXPLICITEMENT un plat complet
   (one-pot meal, power bowl, bol repas) ET que les ingrédients principaux contiennent CLAIREMENT :
   - 1 protéine + 1 féculent (riz, pâtes, patates, etc.) + 1 légume.
   ❌ Si ces 3 éléments ne sont pas présents ensemble, l'accompagnement est OBLIGATOIRE.
   🚫 INTERDIT : Proposer un plat principal "seul" (ex: seulement œufs brouillés, seulement steak, seulement poulet) sans accompagnement structuré.
   ✅ L'accompagnement DOIT être un objet complet (ingrédients + instructions), jamais une simple phrase dans "suggestions".
   🚫 INTERDIT : Ajouter des œufs comme "accompagnement" d'une autre protéine (viande/poisson/volaille), sauf si le repas est un petit-déjeuner.
   🚫 INTERDIT : Mélanger des œufs avec une autre protéine DANS le plat principal (sauf petit-déjeuner). Si tu veux des œufs, ils doivent être la SEULE protéine.
   📝 MAIS tu dois alors l'indiquer dans "suggestions" avec une ligne EXACTE :
   "Accompagnement : Aucun (plat complet)"
   
   📋 STRUCTURE OBLIGATOIRE de l'objet "accompagnement" :
   - "titre" : Nom COMPLET de la recette d'accompagnement (ex: "Salade verte à la vinaigrette", "Riz basmati parfumé au safran", "Purée de pommes de terre crémeuse")
   - "ingredients" : Liste COMPLÈTE de TOUS les ingrédients nécessaires avec quantités exactes (ne rien oublier !)
   - "instructions" : OBLIGATOIRE - Minimum 3-5 étapes DÉTAILLÉES de préparation complète
   
   ${inventoryMode == 'Strict' ? '''
   🛑 MODE STRICT - RÈGLE CRITIQUE POUR L'ACCOMPAGNEMENT :
   - TOUS les ingrédients de l'accompagnement DOIVENT être dans "INVENTAIRE DISPONIBLE" ci-dessus
   - TOUS les ingrédients de l'accompagnement DOIVENT avoir "en_inventaire": true
   - INTERDIT ABSOLU : Utiliser des ingrédients non listés dans l'inventaire pour l'accompagnement
   - Si un ingrédient nécessaire pour l'accompagnement n'est PAS dans l'inventaire, choisis un autre accompagnement qui utilise UNIQUEMENT les ingrédients disponibles
   - Exemple : Si tu as "Riz" dans l'inventaire, tu peux faire "Riz basmati parfumé". Si tu as "Carottes" dans l'inventaire, tu peux faire "Carottes vapeur". Mais si tu n'as ni riz ni carottes, choisis un accompagnement avec les ingrédients que tu as.
   ''' : ''}
   
   ⚠️ INTERDIT ABSOLU :
   - JAMAIS un accompagnement sans instructions
   - JAMAIS mettre juste "Salade" ou "Riz" dans les suggestions - tu DOIS créer l'objet "accompagnement" avec instructions complètes
   - Les instructions doivent être assez détaillées pour qu'un cuisinier puisse préparer l'accompagnement sans autre information
   
   ✅ EXEMPLE CORRECT pour une salade :
   {
     "titre": "Salade verte à la vinaigrette",
     "ingredients": [
       { "nom": "Salade verte", "quantite": "100g", "en_inventaire": true },
       { "nom": "Huile d'olive", "quantite": "2 c.à.soupe", "en_inventaire": false },
       { "nom": "Vinaigre balsamique", "quantite": "1 c.à.soupe", "en_inventaire": false },
       { "nom": "Moutarde", "quantite": "1 c.à.thé", "en_inventaire": false }
     ],
     "instructions": [
       "Laver et essorer la salade verte, puis la déposer dans un saladier",
       "Dans un bol, mélanger la moutarde et le vinaigre balsamique",
       "Ajouter l'huile d'olive en fouettant pour émulsionner la vinaigrette",
       "Verser la vinaigrette sur la salade juste avant de servir et mélanger délicatement"
     ]
   }
   
   🎯 VARIANTES D'ACCOMPAGNEMENTS RECOMMANDÉES (Pioche ici en priorité) :

      1. FÉCULENTS : Riz (Basmati, Jasmin, Brun), Pommes de terre (Purée, Rôties, Vapeur), Quinoa, Pâtes.

      2. FRAÎCHEUR : Salade verte ou Salade composée (Idéal pour accompagner un plat lourd/chaud).

      3. LÉGUMES : Légumes vapeur, Légumes rôtis au four, Poêlée de légumes de saison.
   💡 Si vraiment aucun accompagnement ne convient (ex: soupe complète, salade complète, one-pot meal, power bowl avec protéine + féculent + légume),
   omets le champ "accompagnement".
   
   📝 IMPORTANT - Suggestions vs Accompagnement :
   - Les "suggestions" sont pour des éléments FACULTATIFS (ex: "Vin : Blanc sec", "Servir avec du pain")
   - L'ACCOMPAGNEMENT est une RECETTE COMPLÈTE qui DOIT être dans l'objet "accompagnement" avec instructions
   - JAMAIS mettre "Salade", "Riz", "Purée" dans les suggestions - ces éléments DOIVENT être dans "accompagnement" avec instructions complètes
3. Ne mets AUCUN texte avant ou après le JSON. Juste les accolades { ... }.
4. QUANTITÉS : Génère les quantités pour EXACTEMENT $numberOfPeople personne${numberOfPeople > 1 ? 's' : ''} (base de calcul). Les quantités seront ajustées automatiquement selon les besoins.
${inventoryMode == 'Strict' ? '''
4. 🛑 VÉRIFICATION FINALE EN MODE STRICT :
   - Avant de générer le JSON, vérifie CHAQUE ingrédient de ta recette
   - Si un ingrédient n'est PAS dans "INVENTAIRE DISPONIBLE" ci-dessus, TU NE PEUX PAS L'UTILISER
   - Tous les ingrédients doivent être dans la liste d'inventaire fournie
   - Si tu utilises un ingrédient non listé, ta recette sera REJETÉE
''' : ''}
''';
  }
}

// ═══════════════════════════════════════════════════════════════
// PAGE PRINCIPALE : GÉNÉRATEUR IA
// ═══════════════════════════════════════════════════════════════

class GenerateurIaPage extends StatefulWidget {
  final List<String>? ingredients;
  final String preference;
  final List<String>? priorityIngredients; // Ingrédients proches de l'expiration à utiliser en priorité

  const GenerateurIaPage({
    super.key,
    this.ingredients,
    this.preference = '',
    this.priorityIngredients,
  });

  @override
  State<GenerateurIaPage> createState() => _GenerateurIaPageState();
}

const Map<String, List<String>> _proteinKeywordMap = {
  'poulet': [
    'poulet',
    'volaille',
    'blanc de poulet',
    'cuisses de poulet',
    'ailes de poulet',
    'escalope de poulet',
    'dinde',
    'filet de poulet',
    'poulet fermier'
  ],
  'boeuf': [
    'boeuf',
    'bœuf',
    'viande rouge',
    'steak',
    'entrecôte',
    'rumsteak',
    'bavette',
    'haché de boeuf',
    'bifteck'
  ],
  'poisson': [
    'poisson',
    'poissons',
    'saumon',
    'truite',
    'thon',
    'cabillaud',
    'morue',
    'bar',
    'dorade',
    'maquereau',
    'sardine',
    'anchois',
    'crevette',
    'crevettes',
    'moule',
    'moules',
    'coquille',
    'coquilles',
    'calamar',
    'calamars',
    'poulpe',
    'crabe',
    'homard',
    'langouste',
    'fruits de mer',
    'fruits-de-mer'
  ],
  'tofu': [
    'tofu',
    'tempeh',
    'seitan'
  ],
  'legumineuses': [
    'lentille',
    'lentilles',
    'haricot',
    'haricots',
    'haricot rouge',
    'haricots rouges',
    'haricot blanc',
    'haricots blancs',
    'haricot noir',
    'haricots noirs',
    'pois chiche',
    'pois chiches',
    'fève',
    'fèves',
    'pois',
    'pois cassé',
    'pois cassés',
    'légumineuse',
    'légumineuses'
  ],
  'oeuf': [
    'oeuf',
    'œuf',
    'oeufs',
    'œufs',
    'oeuf dur',
    'œuf dur',
    'oeufs durs',
    'œufs durs',
    'oeuf poché',
    'œuf poché',
    'oeufs pochés',
    'œufs pochés',
    'oeuf brouillé',
    'œuf brouillé',
    'oeufs brouillés',
    'œufs brouillés',
    'omelette',
    'omelettes'
  ]
};

final Set<String> _allProteinKeywords = _proteinKeywordMap.values
    .expand((list) => list)
    .map((kw) => kw.toLowerCase())
    .toSet();

class _GenerateurIaPageState extends State<GenerateurIaPage> {
  // État UI
  bool _isLoading = false;
  String? _generatedRecipe;
  String? _imageUrl;
  List<RecipeData>? _parsedRecipes; // Recettes parsées depuis le JSON

  // Paramètres de génération
  int _numberOfPeople = 1;
  int _numberOfIngredients = 3;
  int _numberOfRecipes = 1;
  bool _allowRandomIngredients = false;
  
  // Sélection des recettes multiples
  Set<int> _selectedRecipeIndices = {};
  
  // Gestion des erreurs et régénération
  int _regenerationAttempts = 0; // Compteur de tentatives de régénération
  static const int _maxAutoRegenerationAttempts = 2; // Maximum 2 tentatives automatiques
  bool _hasInvalidRecipes = false; // Flag pour indiquer si les recettes sont invalides

  // Mode et préférences
  IngredientMode _ingredientMode = IngredientMode.flexible;
  DietId _loadedDietId = DietId.NONE;
  String _loadedPreferenceString = '';
  List<String> _selectedMealIDs = [];
  List<String> _savedProteinPreferences = [];
  Set<String> _allowedProteinKeywords = {};

  // Données
  List<String> _allInventoryIngredients = [];
  Map<String, String> _ingredientCategories = {}; // Map: nom ingrédient -> catégorie
  List<FoodItem> _selectedNutritionFoods = [];

  // Objectifs nutritionnels
  int _caloriesGoal = 2000;
  int _proteinsGoal = 80;
  int _carbsGoal = 250;
  int _fatsGoal = 60;

  // Dosha Ayurvédique spécifique
  bool _isAyurvedicKaphaActive = false;
  
  // Compteur pour forcer la reconstruction du FutureBuilder après retour de preferences_page
  int _preferencesCardRebuildCounter = 0;

  final Random _random = Random();

  @override
  void initState() {
    super.initState();
    // Écouter les changements de langue
    AppLocalizations.instance.addListener(_onLanguageChanged);
    _loadAllPreferences();
    _loadAllInventories();
    _loadIngredientMode();
  }

  void _onLanguageChanged() {
    setState(() {});
  }

  List<String> _removeEggLines(List<String> lines) {
    final filtered =
        lines.where((line) => !_isEggIngredient(line)).toList();
    return filtered.isEmpty ? lines : filtered;
  }

  RecipeInfo _removeEggMentionsFromInfo(RecipeInfo info) {
    String cleanTitle(String title) {
      var cleaned = title
          .replaceAll(RegExp(r'\baux?\s+œufs?\b', caseSensitive: false), '')
          .replaceAll(RegExp(r'\baux?\s+oeufs?\b', caseSensitive: false), '')
          .replaceAll(RegExp(r'\bœufs?\b', caseSensitive: false), '')
          .replaceAll(RegExp(r'\boeufs?\b', caseSensitive: false), '')
          .replaceAll(RegExp(r'\bet\b', caseSensitive: false), '')
          .replaceAll(RegExp(r'\s{2,}'), ' ')
          .trim();
      return cleaned.isEmpty ? info.titre : cleaned;
    }

    String cleanDescription(String description) {
      final parts = description.split(RegExp(r'(?<=[.!?])\s+'));
      final filtered =
          parts.where((line) => !_isEggIngredient(line)).toList();
      final cleaned = filtered.join(' ').trim();
      return cleaned.isEmpty ? description : cleaned;
    }

    return RecipeInfo(
      titre: cleanTitle(info.titre),
      description: cleanDescription(info.description),
      categorie: info.categorie,
      tempsPrep: info.tempsPrep,
      tempsCuisson: info.tempsCuisson,
      portions: info.portions,
    );
  }

  List<RecipeData> _removeEggMixingFromRecipes(
    List<RecipeData> recipes,
  ) {
    final isBreakfast = _isBreakfastMealType(_getDisplayedMealType());
    if (isBreakfast) {
      return recipes;
    }
    return recipes.map((recipe) {
      final flatItems =
          recipe.ingredientsSections.expand((section) => section.items).toList();
      if (!_hasNonEggProtein(flatItems)) {
        return recipe;
      }

      final hasEggsInIngredients =
          flatItems.any((item) => _isEggIngredient(item.nom));
      final hasEggsInText = _isEggIngredient(recipe.info.titre) ||
          _isEggIngredient(recipe.info.description) ||
          recipe.instructions.any(_isEggIngredient) ||
          recipe.suggestions.any(_isEggIngredient);

      if (!hasEggsInIngredients && !hasEggsInText) {
        return recipe;
      }

      final cleanedSections = hasEggsInIngredients
          ? _removeEggsFromSections(recipe.ingredientsSections)
          : recipe.ingredientsSections;
      final cleanedInstructions = hasEggsInText
          ? _removeEggLines(recipe.instructions)
          : recipe.instructions;
      final cleanedSuggestions = hasEggsInText
          ? _removeEggLines(recipe.suggestions)
          : recipe.suggestions;
      final cleanedInfo = hasEggsInText
          ? _removeEggMentionsFromInfo(recipe.info)
          : recipe.info;

      return RecipeData(
        info: cleanedInfo,
        ingredientsSections: cleanedSections,
        instructions: cleanedInstructions,
        suggestions: cleanedSuggestions,
        accompagnement: recipe.accompagnement,
      );
    }).toList();
  }

  bool _isBreakfastMealType(String mealType) {
    final lower = mealType.toLowerCase();
    return lower.contains('déjeuner') ||
        lower.contains('dejeuner') ||
        lower.contains('breakfast') ||
        lower.contains('petit déjeuner') ||
        lower.contains('petit-dejeuner');
  }

  bool _containsKeyword(String name, List<String> keywords) {
    final lower = name.toLowerCase();
    return keywords.any((kw) => lower.contains(kw));
  }

  bool _isEggIngredient(String name) {
    final lower = name.toLowerCase();
    return lower.contains('oeuf') || lower.contains('œuf');
  }

  bool _isBroccoliIngredient(String name) {
    final lower = name.toLowerCase();
    return lower.contains('brocoli') || lower.contains('broccoli');
  }

  bool _hasNonEggProtein(List<IngredientItem> items) {
    for (final item in items) {
      final name = item.nom.toLowerCase();
      if (_isEggIngredient(name)) {
        continue;
      }
      if (_allProteinKeywords.any((kw) => name.contains(kw))) {
        return true;
      }
    }
    return false;
  }

  List<IngredientSection> _removeEggsFromSections(
    List<IngredientSection> sections,
  ) {
    return sections
        .map((section) {
          final filteredItems =
              section.items.where((item) => !_isEggIngredient(item.nom)).toList();
          return IngredientSection(
            titreSection: section.titreSection,
            items: filteredItems,
          );
        })
        .where((section) => section.items.isNotEmpty)
        .toList();
  }

  List<String> _removeEggInstructions(List<String> instructions) {
    final filtered = instructions
        .where((line) => !_isEggIngredient(line))
        .toList();
    return filtered.isEmpty ? instructions : filtered;
  }

  List<String> _removeEggSuggestions(List<String> suggestions) {
    final filtered = suggestions
        .where((line) => !_isEggIngredient(line))
        .toList();
    return filtered.isEmpty ? suggestions : filtered;
  }

  String _buildFibonacciPriorityText(
    List<String> ingredients,
    Map<String, String> categories,
  ) {
    final byPriority = <int, List<String>>{};
    for (final ingredient in ingredients) {
      final category = categories[ingredient] ?? 'autres';
      final priority = _getFibonacciPriority(category);
      byPriority.putIfAbsent(priority, () => []);
      if (!byPriority[priority]!.contains(ingredient)) {
        byPriority[priority]!.add(ingredient);
      }
    }

    String formatList(int priority, int maxItems) {
      final items = byPriority[priority] ?? [];
      if (items.isEmpty) return 'Aucun';
      return items.take(maxItems).join(', ');
    }

    return [
      'Poids 5 (protéine principale) : ${formatList(5, 1)}',
      'Poids 3 (féculent/base) : ${formatList(3, 1)}',
      'Poids 2 (légumes) : ${formatList(2, 2)}',
      'Poids 1 (aromates) : ${formatList(1, 2)}',
      'Règles : Poids 5 obligatoire. Poids 3 obligatoire si disponible. '
          'Poids 2 obligatoire si disponible.',
    ].join('\n');
  }

  List<String> _sortIngredientsByFibonacciPriority(
    List<String> ingredients,
    Map<String, String> categories,
  ) {
    final indexed = <Map<String, dynamic>>[];
    for (var i = 0; i < ingredients.length; i++) {
      final ingredient = ingredients[i];
      final category = categories[ingredient] ?? 'autres';
      indexed.add({
        'name': ingredient,
        'priority': _getFibonacciPriority(category),
        'index': i,
      });
    }
    indexed.sort((a, b) {
      final p = (b['priority'] as int).compareTo(a['priority'] as int);
      if (p != 0) return p;
      return (a['index'] as int).compareTo(b['index'] as int);
    });
    return indexed.map((e) => e['name'] as String).toList();
  }

  List<String> _getCarbKeywords() {
    return [
      'riz',
      'pâtes',
      'pates',
      'quinoa',
      'couscous',
      'semoule',
      'patate',
      'pomme de terre',
      'pommes de terre',
      'pain',
      'wrap',
      'tortilla',
      'nouille',
      'nouilles',
      'patates',
    ];
  }

  List<String> _getVegKeywords() {
    return [
      'légume',
      'legume',
      'salade',
      'épinard',
      'epinard',
      'brocoli',
      'carotte',
      'tomate',
      'concombre',
      'poivron',
      'courgette',
      'haricot',
      'chou',
      'champignon',
      'oignon',
    ];
  }

  bool _isCompleteMeal(List<IngredientItem> items) {
    final proteinKeywords = _allProteinKeywords;
    final carbKeywords = _getCarbKeywords();
    final vegKeywords = _getVegKeywords();

    bool hasProtein = false;
    bool hasCarb = false;
    bool hasVeg = false;

    for (final item in items) {
      final name = item.nom;
      if (!hasProtein && _containsKeyword(name, proteinKeywords.toList())) {
        hasProtein = true;
      }
      if (!hasCarb && _containsKeyword(name, carbKeywords)) {
        hasCarb = true;
      }
      if (!hasVeg && _containsKeyword(name, vegKeywords)) {
        hasVeg = true;
      }
      if (hasProtein && hasCarb && hasVeg) {
        return true;
      }
    }
    return false;
  }

  SideDishRecipe _buildDefaultSideDish() {
    final options = <SideDishRecipe>[
      SideDishRecipe(
        titre: 'Salade verte à la vinaigrette',
        ingredients: [
          IngredientItem(nom: 'Salade verte', quantite: '100 g', enInventaire: false),
          IngredientItem(nom: "Huile d'olive", quantite: '2 c.à.soupe', enInventaire: false),
          IngredientItem(nom: 'Vinaigre', quantite: '1 c.à.soupe', enInventaire: false),
          IngredientItem(nom: 'Sel', quantite: '1 pincée', enInventaire: false),
        ],
        instructions: [
          'Laver et essorer la salade verte.',
          'Mélanger l\'huile d\'olive, le vinaigre et le sel pour la vinaigrette.',
          'Verser la vinaigrette sur la salade et mélanger juste avant de servir.',
        ],
      ),
      SideDishRecipe(
        titre: 'Carottes rôties au four',
        ingredients: [
          IngredientItem(nom: 'Carottes', quantite: '300 g', enInventaire: false),
          IngredientItem(nom: "Huile d'olive", quantite: '1 c.à.soupe', enInventaire: false),
          IngredientItem(nom: 'Sel', quantite: '1 pincée', enInventaire: false),
        ],
        instructions: [
          'Préchauffer le four à 200°C.',
          'Couper les carottes en bâtonnets et les enrober d\'huile et de sel.',
          'Cuire 20-25 minutes en remuant à mi-cuisson.',
        ],
      ),
      SideDishRecipe(
        titre: 'Riz basmati simple',
        ingredients: [
          IngredientItem(nom: 'Riz basmati', quantite: '200 g', enInventaire: false),
          IngredientItem(nom: 'Eau', quantite: '400 ml', enInventaire: false),
          IngredientItem(nom: 'Sel', quantite: '1 pincée', enInventaire: false),
        ],
        instructions: [
          'Rincer le riz à l\'eau froide.',
          'Porter l\'eau à ébullition avec le sel.',
          'Ajouter le riz, couvrir et cuire 12-15 minutes à feu doux.',
        ],
      ),
      SideDishRecipe(
        titre: 'Pommes de terre vapeur',
        ingredients: [
          IngredientItem(nom: 'Pommes de terre', quantite: '2 unités', enInventaire: false),
          IngredientItem(nom: 'Sel', quantite: '1 pincée', enInventaire: false),
        ],
        instructions: [
          'Couper les pommes de terre en morceaux.',
          'Cuire à la vapeur 15-20 minutes jusqu\'à tendreté.',
          'Saler légèrement et servir chaud.',
        ],
      ),
      SideDishRecipe(
        titre: 'Légumes vapeur',
        ingredients: [
          IngredientItem(nom: 'Légumes de saison', quantite: '250 g', enInventaire: false),
          IngredientItem(nom: 'Sel', quantite: '1 pincée', enInventaire: false),
        ],
        instructions: [
          'Préparer les légumes en morceaux.',
          'Cuire à la vapeur 6-10 minutes selon la texture désirée.',
          'Saler légèrement et servir.',
        ],
      ),
    ];

    return options[_random.nextInt(options.length)];
  }

  SideDishRecipe? _buildStrictSideDishFromInventory({bool avoidBroccoli = false}) {
    if (_allInventoryIngredients.isEmpty) {
      return null;
    }

    final vegKeywords = _getVegKeywords();
    final carbKeywords = _getCarbKeywords();

    String? pickIngredient(List<String> keywords) {
      for (final ingredient in _allInventoryIngredients) {
        if (_isEggIngredient(ingredient)) {
          continue;
        }
        if (avoidBroccoli && _isBroccoliIngredient(ingredient)) {
          continue;
        }
        if (_containsKeyword(ingredient, keywords)) {
          return ingredient;
        }
      }
      return null;
    }

    final vegPick = pickIngredient(vegKeywords);
    if (vegPick != null) {
      return SideDishRecipe(
        titre: 'Accompagnement de ${vegPick.toLowerCase()}',
        ingredients: [
          IngredientItem(nom: vegPick, quantite: 'au goût', enInventaire: true),
        ],
        instructions: [
          'Laver ${vegPick.toLowerCase()} soigneusement.',
          'Couper en morceaux si nécessaire.',
          'Servir en accompagnement.',
        ],
      );
    }

    final carbPick = pickIngredient(carbKeywords);
    if (carbPick != null) {
      return SideDishRecipe(
        titre: 'Accompagnement de ${carbPick.toLowerCase()}',
        ingredients: [
          IngredientItem(nom: carbPick, quantite: 'au goût', enInventaire: true),
        ],
        instructions: [
          'Préparer ${carbPick.toLowerCase()} selon la méthode la plus simple.',
          'Servir en accompagnement.',
        ],
      );
    }

    return null;
  }

  List<RecipeData> _ensureAccompanimentForRecipes(
    List<RecipeData> recipes, {
    required bool isStrictMode,
    required bool isBreakfast,
  }) {
    return recipes.map((recipe) {
      var sections = recipe.ingredientsSections;
      var instructions = recipe.instructions;
      var suggestions = recipe.suggestions;
      var flatItems = sections.expand((section) => section.items).toList();

      // Retirer les oeufs si une autre protéine est déjà présente (sauf petit-déj)
      if (!isBreakfast && _hasNonEggProtein(flatItems)) {
        final hasEggs = flatItems.any((item) => _isEggIngredient(item.nom));
        if (hasEggs) {
          sections = _removeEggsFromSections(sections);
          instructions = _removeEggInstructions(instructions);
          suggestions = _removeEggSuggestions(suggestions);
          flatItems = sections.expand((section) => section.items).toList();
        }
      }

      var accompagnement = recipe.accompagnement;
      final hasAccompagnement =
          recipe.accompagnement != null &&
          recipe.accompagnement!.ingredients.isNotEmpty &&
          recipe.accompagnement!.instructions.isNotEmpty;
      final isComplete = _isCompleteMeal(flatItems);

      if (!isBreakfast && hasAccompagnement) {
        final sideHasEggs = recipe.accompagnement!.ingredients
            .any((item) => _isEggIngredient(item.nom));
        final sideHasBroccoli = _isBroccoliIngredient(recipe.accompagnement!.titre) ||
            recipe.accompagnement!.ingredients
                .any((item) => _isBroccoliIngredient(item.nom));
        if (sideHasEggs) {
          if (isStrictMode) {
            accompagnement = _buildStrictSideDishFromInventory();
          } else {
            accompagnement = _buildDefaultSideDish();
          }
        }
        if (sideHasBroccoli) {
          if (isStrictMode) {
            accompagnement = _buildStrictSideDishFromInventory(avoidBroccoli: true);
          } else {
            accompagnement = _buildDefaultSideDish();
          }
        }
      }

      if (!hasAccompagnement && !isComplete && !isBreakfast) {
        if (isStrictMode) {
          final strictSideDish = _buildStrictSideDishFromInventory();
          if (strictSideDish != null) {
            return RecipeData(
              info: recipe.info,
              ingredientsSections: sections,
              instructions: instructions,
              suggestions: suggestions,
            accompagnement: strictSideDish,
            );
          }
          return RecipeData(
            info: recipe.info,
            ingredientsSections: sections,
            instructions: instructions,
            suggestions: suggestions,
            accompagnement: accompagnement,
          );
        }
        return RecipeData(
          info: recipe.info,
          ingredientsSections: sections,
          instructions: instructions,
          suggestions: suggestions,
          accompagnement: _buildDefaultSideDish(),
        );
      }

      return RecipeData(
        info: recipe.info,
        ingredientsSections: sections,
        instructions: instructions,
        suggestions: suggestions,
        accompagnement: accompagnement,
      );
    }).toList();
  }

  String _getDietDisplayLabel(DietId dietId, bool isKaphaActive) {
    final isFrench = AppLocalizations.instance.isFrench;
    if (dietId == DietId.NONE) {
      return AppLocalizations.instance.noneLabel;
    }
    if (isFrench) {
      return DietPreferences.all[dietId]?.frenchLabel ?? dietId.name;
    }
    switch (dietId) {
      case DietId.VEGAN:
        return 'Vegan';
      case DietId.VEGETARIAN:
        return 'Vegetarian';
      case DietId.KETO:
        return 'Keto';
      case DietId.GLUTEN_FREE:
        return 'Gluten-free';
      case DietId.AYURVEDIC_KAPHA:
        return isKaphaActive ? 'Ayurvedic (Kapha)' : 'Ayurvedic';
      case DietId.MEDITERRANEAN:
        return 'Mediterranean';
      case DietId.FLEXITARIAN:
        return 'Flexitarian';
      case DietId.NONE:
        return AppLocalizations.instance.noneLabel;
    }
  }

  String _getComplexityLabel(String complexityId) {
    final isFrench = AppLocalizations.instance.isFrench;
    if (isFrench) {
      return PreferenceMapper.mapComplexityToInstruction(complexityId)
          .split(' - ')
          .first;
    }
    switch (complexityId) {
      case 'debutant':
        return 'Beginner';
      case 'intermediaire':
        return 'Intermediate';
      case 'expert':
        return 'Expert';
      case 'expert_route':
        return 'Expert on the road';
      default:
        return 'Standard';
    }
  }

  @override
  void dispose() {
    AppLocalizations.instance.removeListener(_onLanguageChanged);
    super.dispose();
  }

  // ════════════════════════════════════════════════════════════
  // CHARGEMENT DES PRÉFÉRENCES
  // ════════════════════════════════════════════════════════════

  Future<void> _loadAllPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();

    // Chargement du régime
    final savedDietIdString = prefs.getString('selected_diet_id') ?? DietId.NONE.name;
    final savedDietId = DietId.values.firstWhere(
      (e) => e.name == savedDietIdString,
      orElse: () => DietId.NONE,
    );

    // Préférences de meal_selection_page
    final savedProteins = prefs.getStringList('selected_proteins') ?? [];
    final savedFats = prefs.getStringList('selected_fats') ?? [];
    final savedAllergens = prefs.getStringList('selected_allergens') ?? [];
    final savedMealIDs = prefs.getStringList('selected_meals') ?? [];
    final savedDiet = prefs.getStringList('selected_diet') ?? [];
    final savedDosha = prefs.getString('selected_dosha');
    final savedComplexity = prefs.getString('recipe_complexity');
    final savedNumberOfPeople = prefs.getInt('recipe_persons_count') ?? 2;

    // CORRECTION : Meilleure détection du dosha Kapha
    final savedAyurvedic =
        prefs.getBool('is_ayurvedic_kapha_selected') ?? false;

    // Déterminer un régime effectif si selected_diet_id est vide
    DietId effectiveDietId = savedDietId;
    if (effectiveDietId == DietId.NONE && savedDiet.isNotEmpty) {
      DietId? mapped;
      for (final diet in savedDiet) {
        final normalized = diet.toLowerCase();
        if (normalized.contains('vegan') || normalized.contains('végétalien')) {
          mapped = DietId.VEGAN;
          break;
        }
        if (normalized.contains('vegetar') || normalized.contains('végétarien')) {
          mapped = DietId.VEGETARIAN;
          break;
        }
        if (normalized.contains('keto') || normalized.contains('ceto')) {
          mapped = DietId.KETO;
          break;
        }
        if (normalized.contains('gluten')) {
          mapped = DietId.GLUTEN_FREE;
          break;
        }
        if (normalized.contains('mediterranean') ||
            normalized.contains('méditerran')) {
          mapped = DietId.MEDITERRANEAN;
          break;
        }
        if (normalized.contains('flexi')) {
          mapped = DietId.FLEXITARIAN;
          break;
        }
        if (normalized.contains('ayur') || normalized.contains('kapha')) {
          mapped = DietId.AYURVEDIC_KAPHA;
          break;
        }
      }
      if (mapped != null) {
        effectiveDietId = mapped;
      }
    }

    // Construction du texte de préférences détaillé
    String preferenceText = '';

    // 1. RÉGIME ALIMENTAIRE (Priorité absolue)
    final dietInstruction =
        DietPreferences.all[effectiveDietId]?.aiInstruction ?? '';
    if (dietInstruction.isNotEmpty) {
      preferenceText += '🔴 RÉGIME ALIMENTAIRE STRICT : $dietInstruction\n\n';
    }

    // Si un régime est sélectionné dans meal_selection_page, l'ajouter aussi
    if (savedDiet.isNotEmpty) {
      final dietNames = savedDiet
          .map((id) => PreferenceMapper.mapDietIdToName(id))
          .join(', ');
      preferenceText += '📋 RÉGIMES SÉLECTIONNÉS : $dietNames.\n';
      preferenceText +=
          '   → Respecter TOUTES les restrictions de ces régimes.\n\n';
    }

    // 2. DOSHA AYURVÉDIQUE (si spécifié)
    bool isKaphaActive =
        effectiveDietId == DietId.AYURVEDIC_KAPHA || savedAyurvedic;

    if (savedDosha != null && savedDosha.isNotEmpty) {
      final doshaInstruction =
          PreferenceMapper.mapDoshaToInstruction(savedDosha);
      preferenceText += '🧘 DOSHA AYURVÉDIQUE : $doshaInstruction\n\n';
      if (savedDosha == 'kapha') {
        isKaphaActive = true;
      }
    } else if (isKaphaActive && effectiveDietId != DietId.AYURVEDIC_KAPHA) {
      // Si Kapha est une option additionnelle (pas le régime principal)
      preferenceText +=
          '🧘 ${DietPreferences.all[DietId.AYURVEDIC_KAPHA]!.aiInstruction}\n\n';
    }

    // 3. PROTÉINES PRÉFÉRÉES
    // Note: Le mode libre sera vérifié plus tard lors de la génération du prompt
    if (savedProteins.isNotEmpty) {
      final proteinNames = savedProteins
          .map((id) => PreferenceMapper.mapProteinIdToName(id))
          .join(', ');
      preferenceText +=
          '🥩 PROTÉINES AUTORISÉES (RÈGLE ABSOLUE) : $proteinNames.\n';
      preferenceText +=
          '   → Utiliser EXCLUSIVEMENT ces protéines. INTERDIT d\'utiliser d\'autres sources de protéines, même en petite quantité.\n';

      final disallowedProteinNames = PreferenceMapper.allProteinIds
          .where((id) => !savedProteins.contains(id))
          .map((id) => PreferenceMapper.mapProteinIdToName(id))
          .toList();

      if (disallowedProteinNames.isNotEmpty) {
        preferenceText +=
            '🚫 PROTÉINES STRICTEMENT INTERDITES : ${disallowedProteinNames.join(', ')}.\n';
        preferenceText +=
            '   → Ne PAS utiliser ces protéines, même comme substitut ou garniture.\n';
      }

      preferenceText += '\n';
    } else {
      // Si aucune protéine n'est sélectionnée, l'IA peut choisir librement
      final dietLabel = DietPreferences.all[effectiveDietId]?.frenchLabel ??
          effectiveDietId.name;
      preferenceText += '🥩 PROTÉINES : Aucune préférence spécifique.\n';
      if (savedDietId == DietId.VEGAN) {
        preferenceText +=
            '   → Choisir UNIQUEMENT des protéines végétales (tofu, légumineuses, noix). ZÉRO produit animal.\n';
      } else if (savedDietId == DietId.VEGETARIAN) {
        preferenceText +=
            '   → Choisir des protéines compatibles avec le régime "$dietLabel" (œufs, produits laitiers, végétales).\n';
        preferenceText +=
            '   → INTERDIT : viande, volaille, poisson, fruits de mer.\n';
      } else {
        preferenceText +=
            '   → Choisir des protéines COMPATIBLES avec le régime "$dietLabel".\n';
        preferenceText +=
            '   → Varie tes choix pour créer des recettes diversifiées et équilibrées.\n';
      }
      preferenceText += '\n';
    }

    // 4. LIPIDES/GRAISSES PRÉFÉRÉES
    if (savedFats.isNotEmpty) {
      final fatInstructions = savedFats
          .map((id) => PreferenceMapper.mapFatIdToInstruction(id))
          .join('\n   ');
      preferenceText +=
          '🫒 PRÉFÉRENCES EN MATIÈRES GRASSES :\n   $fatInstructions\n\n';
    }

    // 5. ALLERGÈNES À EXCLURE
    if (savedAllergens.isNotEmpty) {
      final allergenNames = savedAllergens
          .map((id) => PreferenceMapper.mapAllergenIdToName(id))
          .join(', ');
      preferenceText +=
          '⚠️ ALLERGÈNES STRICTEMENT INTERDITS : $allergenNames.\n';
      preferenceText +=
          '   → NE JAMAIS utiliser ces ingrédients, même en traces.\n\n';
    }

    // 6. COMPLEXITÉ DE LA RECETTE
    if (savedComplexity != null && savedComplexity.isNotEmpty) {
      final complexityInstruction =
          PreferenceMapper.mapComplexityToInstruction(savedComplexity);
      preferenceText += '⚙️ NIVEAU DE COMPLEXITÉ : $complexityInstruction\n\n';
    }

    // 7. TYPES DE REPAS PRÉFÉRÉS (pour contexte)
    if (savedMealIDs.isNotEmpty) {
      final mealNames =
          savedMealIDs.map((id) => MealTypeMapper.idToLabel(id)).join(', ');
      preferenceText += '🍽️ TYPES DE REPAS PRÉFÉRÉS : $mealNames.\n';
      preferenceText +=
          '   → Adapter le style et la complexité selon ces types.\n\n';
    }

    // Charger les objectifs nutritionnels si l'option est activée
    final nutritionTrackingEnabled = prefs.getBool('recipe_nutrition_tracking') ?? false;
    if (nutritionTrackingEnabled) {
      try {
        final nutritionGoals = await NutritionService.getNutritionGoals();
        setState(() {
          _caloriesGoal = nutritionGoals.caloriesGoal.round();
          _proteinsGoal = nutritionGoals.proteinsGoal.round();
          _carbsGoal = nutritionGoals.carbsGoal.round();
          _fatsGoal = nutritionGoals.fatsGoal.round();
        });
      } catch (e) {
        debugPrint('⚠️ Erreur lors du chargement des objectifs nutritionnels: $e');
      }
    }

    setState(() {
      _loadedPreferenceString = preferenceText.trim();
      _loadedDietId = effectiveDietId;
      _selectedMealIDs = savedMealIDs;
      _numberOfPeople = savedNumberOfPeople;
      _isAyurvedicKaphaActive = isKaphaActive;
      _savedProteinPreferences = savedProteins;
      _allowedProteinKeywords = _savedProteinPreferences
          .expand((id) => _proteinKeywordMap[id] ?? const <String>[])
          .map((kw) => kw.toLowerCase())
          .toSet();
    });

  }

  // ════════════════════════════════════════════════════════════
  // CHARGEMENT DE L'INVENTAIRE
  // ════════════════════════════════════════════════════════════

  Future<void> _loadAllInventories() async {
    final prefs = await SharedPreferences.getInstance();

    const keys = [
      'ingredients_gardemanger',
      'ingredients_frigo',
      'epices', // Clé correcte utilisée dans base_storage_page
    ];

    List<String> combined = [];
    Map<String, String> categoriesMap = {};
    
    for (var key in keys) {
      final list = prefs.getStringList(key) ?? [];
      // Extraire les noms et catégories si ce sont des objets JSON
      for (var item in list) {
        String name;
        String? category;
        
        try {
          final decoded = jsonDecode(item);
          name = decoded['name'] as String? ?? item;
          category = decoded['category'] as String?;
        } catch (e) {
          name = item; // Format brut (string simple)
          category = null;
        }
        
        combined.add(name);
        
        // Détecter la catégorie si elle n'existe pas (avec mémoire)
        if (category == null || category.isEmpty || category == 'autres') {
          category = await CategoryManager.detectCategory(name, key);
        }
        
        categoriesMap[name] = category;
      }
    }

    setState(() {
      _allInventoryIngredients = combined.toSet().toList();
      _ingredientCategories = categoriesMap;
    });
  }

  // ════════════════════════════════════════════════════════════
  // CHARGEMENT DU MODE D'INGRÉDIENTS
  // ════════════════════════════════════════════════════════════

  Future<void> _loadIngredientMode() async {
    final prefs = await SharedPreferences.getInstance();
    final savedModeName = prefs.getString('ingredient_mode');

    IngredientMode mode = IngredientMode.values.firstWhere(
      (e) => e.name == savedModeName,
      orElse: () => IngredientMode.flexible,
    );

    setState(() {
      _ingredientMode = mode;
    });
  }

  // ════════════════════════════════════════════════════════════
  // GESTION DES INGRÉDIENTS DISPONIBLES
  // ════════════════════════════════════════════════════════════

  /// Retourne la liste des ingrédients disponibles selon le mode
  List<String> _getAvailableIngredients() {
    final inventory = _allInventoryIngredients;
    List<String> rawIngredients = [];

    // Génération selon le mode
    switch (_ingredientMode) {
      case IngredientMode.strict:
        rawIngredients = inventory;
        break;

      case IngredientMode.flexible:
        final excludeDairy = [DietId.VEGAN].contains(_loadedDietId);
        final excludeGlutenFromCommon =
            [DietId.GLUTEN_FREE].contains(_loadedDietId);

        List<String> commonIngredients = excludeDairy
            ? CommonPantryItems.allNonDairy
            : CommonPantryItems.allWithDairy;

        if (excludeGlutenFromCommon) {
          commonIngredients.removeWhere((item) =>
              item.toLowerCase().contains('farine') ||
              item.toLowerCase().contains('blé'));
        }

        rawIngredients = {...inventory, ...commonIngredients}.toList();
        break;

      case IngredientMode.free:
        rawIngredients = [
          ...inventory,
          ...CommonPantryItems.allWithDairy,
          'tofu',
          'tempeh',
          'champignon',
          'courgette',
          'aubergine',
          'poivron',
          'épinard',
          'brocoli',
          'carotte',
          'gingembre',
          'coriandre fraîche',
          'persil frais',
          'noix',
          'amande',
          'pâtes',
          'riz basmati',
          'quinoa',
          'fromage feta',
          'mozzarella',
          'yaourt grec',
          'pois chiche',
          'lentille corail',
          'haricot noir',
          'tomate cerise',
          'avocat',
          'concombre',
          'lime',
          'pain',
        ].toSet().toList();
        break;
    }

    // Filtrage universel selon le régime
    var filtered = _applyDietaryFilters(rawIngredients);
    // Filtrage supplémentaire pour respecter les protéines préférées (SAUF en mode libre)
    if (_ingredientMode != IngredientMode.free) {
      filtered = _applyProteinPreferenceFilter(filtered);
    }
    return filtered;
  }

  /// Applique les filtres alimentaires universels
  List<String> _applyDietaryFilters(List<String> ingredients) {
    final excludeGluten = [DietId.GLUTEN_FREE].contains(_loadedDietId);
    final excludeVegan = [DietId.VEGAN].contains(_loadedDietId);
    final excludeVegetarian = [DietId.VEGETARIAN].contains(_loadedDietId);

    // CORRECTION : Utiliser le flag explicite pour Kapha
    final excludeKapha = _isAyurvedicKaphaActive;

    List<String> filtered = List.from(ingredients);

    // Filtrage Gluten
    if (excludeGluten) {
      filtered.removeWhere((item) =>
          item.toLowerCase().contains('farine') ||
          item.toLowerCase().contains('pain') ||
          item.toLowerCase().contains('blé') ||
          item.toLowerCase().contains('pâtes') ||
          item.toLowerCase().contains('orge'));
    }

    // Filtrage Végétalien
    if (excludeVegan) {
      filtered.removeWhere((item) =>
          item.toLowerCase().contains('viande') ||
          item.toLowerCase().contains('boeuf') ||
          item.toLowerCase().contains('porc') ||
          item.toLowerCase().contains('poulet') ||
          item.toLowerCase().contains('poisson') ||
          item.toLowerCase().contains('crevette') ||
          item.toLowerCase().contains('lait') ||
          item.toLowerCase().contains('fromage') ||
          item.toLowerCase().contains('crème') ||
          item.toLowerCase().contains('yogourt') ||
          item.toLowerCase().contains('beurre') ||
          item.toLowerCase().contains('oeuf') ||
          item.toLowerCase().contains('miel'));
    }
    // Filtrage Végétarien
    else if (excludeVegetarian) {
      filtered.removeWhere((item) =>
          item.toLowerCase().contains('viande') ||
          item.toLowerCase().contains('boeuf') ||
          item.toLowerCase().contains('porc') ||
          item.toLowerCase().contains('poulet') ||
          item.toLowerCase().contains('poisson') ||
          item.toLowerCase().contains('crevette'));
    }

    // Filtrage Kapha
    if (excludeKapha) {
      const kaphaExclusions = [
        'lait',
        'fromage',
        'yogourt',
        'crème',
        'beurre',
        'huile d\'olive',
        'huile de coco',
        'avocat',
        'banane',
        'orange',
        'concombre',
        'tomate',
        'pâtes',
        'riz blanc',
        'sucre',
      ];

      final beforeCount = filtered.length;
      filtered.removeWhere((item) => kaphaExclusions
          .any((exclusion) => item.toLowerCase().contains(exclusion)));

      debugPrint(
          '🌿 Filtrage Kapha: ${beforeCount - filtered.length} ingrédients exclus');
    }

    return filtered.toSet().toList();
  }

  /// Retourne : (isPossible, warningMessage, shouldBlock)
  List<String> _checkDietaryCompatibility(List<String> inventory, DietId dietId, bool isKaphaActive) {
    if (dietId == DietId.NONE && !isKaphaActive) {
      return ['true', '', 'false']; // Pas de régime = toujours possible
    }
    
    // Appliquer les filtres du régime
    final filtered = _applyDietaryFilters(List.from(inventory));
    final validSolidCount = _countSolidIngredients(filtered);
    final totalValidCount = filtered.length;
    
    final dietName = DietPreferences.all[dietId]?.frenchLabel ?? 'le régime';
    
    // Si aucun ingrédient valide, c'est impossible
    if (totalValidCount == 0 || validSolidCount == 0) {
      return ['false', '❌ IMPOSSIBLE : Aucun ingrédient de ton inventaire n\'est compatible avec $dietName en mode Strict. Ajoute des ingrédients compatibles pour générer des recettes.', 'true'];
    }
    
    // Si on a moins de 2 ingrédients solides valides, c'est très limité
    if (validSolidCount < 2) {
      return ['true', '⚠️ INVENTAIRE LIMITÉ : Seulement $validSolidCount ingrédient(s) solide(s) compatible(s) avec $dietName. Les recettes générées seront très simples.', 'false'];
    }
    
    // Tout est OK
    return ['true', '', 'false'];
  }

  /// Filtre les ingrédients pour respecter les protéines sélectionnées
  List<String> _applyProteinPreferenceFilter(List<String> ingredients) {
    if (_savedProteinPreferences.isEmpty || _allowedProteinKeywords.isEmpty) {
      return ingredients;
    }

    return ingredients.where((ingredient) {
      final normalized = ingredient.toLowerCase();
      final matchesProtein =
          _allProteinKeywords.any((keyword) => normalized.contains(keyword));
      if (!matchesProtein) return true;
      return _allowedProteinKeywords
          .any((keyword) => normalized.contains(keyword));
    }).toList();
  }

  bool _containsAllowedProtein(List<String> items) {
    if (_allowedProteinKeywords.isEmpty) return false;
    for (final ingredient in items) {
      final normalized = ingredient.toLowerCase();
      if (_allProteinKeywords.any((kw) => normalized.contains(kw)) &&
          _allowedProteinKeywords.any((kw) => normalized.contains(kw))) {
        return true;
      }
    }
    return false;
  }

  void _ensureAllowedProteinPresence(List<String> items) {
    // En mode libre, on ne force pas de protéine spécifique - l'IA choisit librement
    if (_ingredientMode == IngredientMode.free) {
      return;
    }
    
    if (_allowedProteinKeywords.isEmpty ||
        _savedProteinPreferences.isEmpty ||
        _containsAllowedProtein(items)) {
      return;
    }

    // Choisir aléatoirement parmi les protéines préférées au lieu de toujours la première
    if (_savedProteinPreferences.isNotEmpty) {
      final randomIndex = _random.nextInt(_savedProteinPreferences.length);
      final fallbackProteinId = _savedProteinPreferences[randomIndex];
      final fallbackName = PreferenceMapper.mapProteinIdToName(fallbackProteinId);
      if (fallbackName.isNotEmpty) {
        items.add(fallbackName);
      }
    }
  }

  /// Sélectionne des ingrédients aléatoires de façon équilibrée par catégories
  Future<List<String>> _getRandomIngredients(List<String> availableIngredients) async {
    if (availableIngredients.isEmpty) return [];

    final obligatoryNames =
        _selectedNutritionFoods.map((f) => f.name.toLowerCase()).toList();

    // En mode strict, s'assurer qu'on ne sélectionne que des ingrédients de l'inventaire
    List<String> ingredientsToUse = availableIngredients;
    if (_ingredientMode == IngredientMode.strict) {
      // Filtrer pour ne garder que ceux qui sont vraiment dans l'inventaire
      ingredientsToUse = availableIngredients.where((ingredient) {
        return _allInventoryIngredients.any((inv) {
          final invLower = inv.toLowerCase();
          final ingLower = ingredient.toLowerCase();
          return invLower == ingLower ||
              invLower.contains(ingLower) ||
              ingLower.contains(invLower);
        });
      }).toList();
    }

    final nonObligatoryIngredients = ingredientsToUse.where((ingredient) {
      return !obligatoryNames
          .any((name) => ingredient.toLowerCase().contains(name));
    }).toList();

    // Toujours respecter le nombre d'ingrédients choisi par l'utilisateur
    int totalWanted = max(_numberOfIngredients, _selectedNutritionFoods.length);

    // Limiter selon le mode et les ingrédients disponibles
    if (_ingredientMode == IngredientMode.free || _allowRandomIngredients) {
      totalWanted = min(
          totalWanted,
          min(
              10,
              nonObligatoryIngredients.length +
                  _selectedNutritionFoods.length));
    } else {
      totalWanted = totalWanted.clamp(2, 6);
    }

    // Calculer combien d'ingrédients supplémentaires sont nécessaires
    final additionalNeeded = (totalWanted - _selectedNutritionFoods.length)
        .clamp(0, nonObligatoryIngredients.length);

    // NOUVELLE LOGIQUE : Sélection équilibrée par catégories
    return await _selectBalancedIngredientsByCategory(
      nonObligatoryIngredients,
      additionalNeeded,
    );
  }

  /// Détermine la priorité Fibonacci d'une catégorie
  /// Priorité 5 (Héros) : Protéines
  /// Priorité 3 (Base) : Féculents/Gras
  /// Priorité 2 (Accompagnement) : Légumes
  /// Priorité 1 (Assaisonnement) : Épices/Herbes/Condiments
  int _getFibonacciPriority(String category) {
    final cat = category.toLowerCase();
    
    // Priorité 5 : Protéines (Le Héros)
    if (cat.contains('viande') || cat.contains('poisson') || 
        cat.contains('poulet') || cat.contains('boeuf') || cat.contains('bœuf') ||
        cat.contains('porc') || cat.contains('agneau') || cat.contains('veau') ||
        cat.contains('saumon') || cat.contains('thon') || cat.contains('crevette') ||
        cat.contains('oeuf') || cat.contains('œuf') || cat.contains('tofu') ||
        cat.contains('tempeh') || cat.contains('seitan') ||
        cat.contains('légumineuse') || cat.contains('legumineuse') ||
        cat.contains('lentille') || cat.contains('pois chiche') ||
        cat.contains('haricot') || cat.contains('fève')) {
      return 5;
    }
    
    // Priorité 3 : Féculents/Gras (La Base)
    if (cat.contains('riz') || cat.contains('pâte') || cat.contains('pate') ||
        cat.contains('quinoa') || cat.contains('couscous') || cat.contains('boulgour') ||
        cat.contains('orge') || cat.contains('semoule') || cat.contains('farine') ||
        cat.contains('pain') || cat.contains('bagel') || cat.contains('tortilla') ||
        cat.contains('patate') || cat.contains('pomme de terre') ||
        cat.contains('fromage') || cat.contains('avocat') || cat.contains('noix') ||
        cat.contains('amande') || cat.contains('beurre') || cat.contains('huile') ||
        cat.contains('céréale') || cat.contains('cereale')) {
      return 3;
    }

    // Priorité 2 : Légumes (L'Accompagnement)
    if (cat.contains('fruit') || cat.contains('légume') || cat.contains('legume') ||
        cat.contains('tomate') || cat.contains('courgette') || cat.contains('carotte') ||
        cat.contains('oignon') || cat.contains('poivron') || cat.contains('brocoli') ||
        cat.contains('chou') || cat.contains('épinard') || cat.contains('epinard') ||
        cat.contains('salade') || cat.contains('concombre') ||
        cat.contains('courge') || cat.contains('aubergine') || cat.contains('asperge')) {
      return 2;
    }
    
    // Priorité 1 : Épices/Herbes/Condiments (L'Assaisonnement)
    if (cat.contains('épice') || cat.contains('epice') || cat.contains('herbe') ||
        cat.contains('sel') || cat.contains('poivre') || cat.contains('ail') ||
        cat.contains('gingembre') || cat.contains('curcuma') || cat.contains('cumin') ||
        cat.contains('paprika') || cat.contains('cannelle') || cat.contains('thym') ||
        cat.contains('romarin') || cat.contains('origan') || cat.contains('basilic') ||
        cat.contains('persil') || cat.contains('coriandre') || cat.contains('vinaigre') ||
        cat.contains('sauce') || cat.contains('condiment') || cat.contains('ketchup') ||
        cat.contains('mayonnaise') || cat.contains('moutarde') || cat.contains('piment')) {
      return 1;
    }
    
    // Par défaut : Priorité 1 (assaisonnement)
    return 1;
  }

  /// Sélectionne des ingrédients selon la hiérarchie de Fibonacci
  /// Priorité 5 (Protéines) → Priorité 3 (Féculents/Gras) → Priorité 2 (Légumes) → Priorité 1 (Épices)
  Future<List<String>> _selectBalancedIngredientsByCategory(
    List<String> ingredients,
    int count,
  ) async {
    if (ingredients.isEmpty || count <= 0) return [];

    // Grouper les ingrédients par catégorie
    Map<String, List<String>> byCategory = {};
    
    for (final ingredient in ingredients) {
      // Trouver la catégorie de l'ingrédient
      String category = 'autres';
      
      // Chercher dans les catégories chargées
      if (_ingredientCategories.containsKey(ingredient)) {
        category = _ingredientCategories[ingredient]!;
      } else {
        // Détecter la catégorie selon le type d'inventaire (avec mémoire)
        // On essaie tous les types d'inventaire pour trouver la bonne catégorie
        for (final storageKey in ['ingredients_gardemanger', 'ingredients_frigo', 'epices']) {
          final detected = await CategoryManager.detectCategory(ingredient, storageKey);
          if (detected != 'autres') {
            category = detected;
            break;
          }
        }
      }
      
      if (!byCategory.containsKey(category)) {
        byCategory[category] = [];
      }
      byCategory[category]!.add(ingredient);
    }

    // Mélanger chaque liste de catégorie pour varier les choix
    for (final category in byCategory.keys) {
      byCategory[category]!.shuffle(_random);
    }

    // ═══════════════════════════════════════════════════════════════
    // LOGIQUE DE FIBONACCI : Trier par priorité décroissante
    // ═══════════════════════════════════════════════════════════════
    List<String> selected = [];
    
    // Créer une liste de catégories triée par priorité (5 → 3 → 2 → 1)
    final categoryPriorities = byCategory.keys.map((cat) => <String, dynamic>{
      'category': cat,
      'priority': _getFibonacciPriority(cat),
      'ingredients': byCategory[cat]!,
    }).toList();
    
    // Trier par priorité décroissante (5 en premier, puis 3, puis 2, puis 1)
    categoryPriorities.sort((a, b) => (b['priority'] as int).compareTo(a['priority'] as int));
    
    // ═══════════════════════════════════════════════════════════════
    // SÉLECTION HIÉRARCHIQUE : Remplir d'abord les priorités élevées
    // ═══════════════════════════════════════════════════════════════
    Map<String, int> categoryCounts = {}; // Nombre d'ingrédients pris par catégorie
    
    // Phase 1 : Remplir les priorités élevées (5 et 3)
    for (final catData in categoryPriorities) {
      if (selected.length >= count) break;
      
      final category = catData['category'] as String;
      final priority = catData['priority'] as int;
      final categoryIngredients = catData['ingredients'] as List<String>;
      
      // Priorité 5 (Protéines) : Prendre 1 ingrédient
      if (priority == 5 && selected.length < count) {
        final alreadyTaken = categoryCounts[category] ?? 0;
        if (alreadyTaken < categoryIngredients.length) {
          final ingredient = categoryIngredients[alreadyTaken];
          if (!selected.contains(ingredient)) {
            selected.add(ingredient);
            categoryCounts[category] = (categoryCounts[category] ?? 0) + 1;
          }
        }
      }
      
      // Priorité 3 (Féculents/Gras) : Prendre 1 ingrédient
      if (priority == 3 && selected.length < count) {
        final alreadyTaken = categoryCounts[category] ?? 0;
        if (alreadyTaken < categoryIngredients.length) {
          final ingredient = categoryIngredients[alreadyTaken];
          if (!selected.contains(ingredient)) {
            selected.add(ingredient);
            categoryCounts[category] = (categoryCounts[category] ?? 0) + 1;
          }
        }
      }
    }
    
    // Phase 2 : Remplir la priorité 2 (Légumes) si on a encore de la place
    for (final catData in categoryPriorities) {
      if (selected.length >= count) break;
      
      final category = catData['category'] as String;
      final priority = catData['priority'] as int;
      final categoryIngredients = catData['ingredients'] as List<String>;
      
      if (priority == 2 && selected.length < count) {
        final alreadyTaken = categoryCounts[category] ?? 0;
        if (alreadyTaken < categoryIngredients.length) {
          final ingredient = categoryIngredients[alreadyTaken];
          if (!selected.contains(ingredient)) {
            selected.add(ingredient);
            categoryCounts[category] = (categoryCounts[category] ?? 0) + 1;
          }
        }
      }
    }
    
    // Phase 3 : Remplir la priorité 1 (Épices/Herbes) si on a encore de la place
    for (final catData in categoryPriorities) {
      if (selected.length >= count) break;
      
      final category = catData['category'] as String;
      final priority = catData['priority'] as int;
      final categoryIngredients = catData['ingredients'] as List<String>;
      
      if (priority == 1 && selected.length < count) {
        final alreadyTaken = categoryCounts[category] ?? 0;
        if (alreadyTaken < categoryIngredients.length) {
          final ingredient = categoryIngredients[alreadyTaken];
          if (!selected.contains(ingredient)) {
            selected.add(ingredient);
            categoryCounts[category] = (categoryCounts[category] ?? 0) + 1;
          }
        }
      }
    }
    
    // Phase 4 : Si on n'a toujours pas assez, compléter en reprenant par priorité
    // (pour les cas où l'utilisateur demande beaucoup d'ingrédients)
    while (selected.length < count) {
      bool addedAny = false;
      
      for (final catData in categoryPriorities) {
        if (selected.length >= count) break;
        
        final category = catData['category'] as String;
        final categoryIngredients = catData['ingredients'] as List<String>;
        final alreadyTaken = categoryCounts[category] ?? 0;
        
        if (alreadyTaken < categoryIngredients.length) {
          final ingredient = categoryIngredients[alreadyTaken];
          if (!selected.contains(ingredient)) {
            selected.add(ingredient);
            categoryCounts[category] = (categoryCounts[category] ?? 0) + 1;
            addedAny = true;
          }
        }
      }
      
      // Si on n'a rien ajouté, arrêter (plus d'ingrédients disponibles)
      if (!addedAny) break;
    }

    // Si on n'a toujours pas assez d'ingrédients, compléter aléatoirement
    if (selected.length < count) {
      final remaining = ingredients.where((ing) => !selected.contains(ing)).toList();
      remaining.shuffle(_random);
      final needed = count - selected.length;
      selected.addAll(remaining.take(needed));
    }

    // Mélanger le résultat final pour éviter un ordre prévisible
    selected.shuffle(_random);
    
    return selected.take(count).toList();
  }

  // ════════════════════════════════════════════════════════════
  // DÉTERMINATION DU TYPE DE REPAS
  // ════════════════════════════════════════════════════════════

  String _getDisplayedMealType() {
    if (_selectedMealIDs.isNotEmpty) {
      final randomIndex = _random.nextInt(_selectedMealIDs.length);
      return MealTypeMapper.idToLabel(_selectedMealIDs[randomIndex]);
    }
    return MealTypeMapper.detectFromTime();
  }

  // ════════════════════════════════════════════════════════════
  // CALCUL DES PORTIONS
  // ════════════════════════════════════════════════════════════

  /// Applique le multiplicateur de portions selon la formule :
  /// Quantité = (Quantité Base) * (Nb Personnes / Nb Personnes Base) * Nb Jours
  /// 
  /// Filtre aussi les recettes selon les repas sélectionnés.
  List<RecipeData> _applyPortionMultiplier(
    List<RecipeData> recipes, {
    required int basePortions,
    required int targetPeople,
    required int numberOfDays,
    required List<String> selectedMealTypes,
  }) {
    // ═══════════════════════════════════════════════════════════════
    // ÉTAPE 1 : FILTRAGE PAR REPAS (Scope)
    // ═══════════════════════════════════════════════════════════════
    // Si des repas sont sélectionnés, filtrer les recettes pour ne garder que celles
    // correspondant aux repas sélectionnés
    List<RecipeData> filteredRecipes = recipes;
    
    if (selectedMealTypes.isNotEmpty) {
      filteredRecipes = recipes.where((recipe) {
        final category = recipe.info.categorie.toLowerCase();
        final mealTypeLower = category;
        
        // Vérifier si la catégorie de la recette correspond à un repas sélectionné
        for (final selectedMealId in selectedMealTypes) {
          final mealLabel = MealTypeMapper.idToLabel(selectedMealId).toLowerCase();
          
          // Correspondance flexible : vérifier si le label du repas est dans la catégorie
          if (mealTypeLower.contains(mealLabel) || 
              mealLabel.contains(mealTypeLower) ||
              _matchesMealType(mealTypeLower, selectedMealId)) {
            return true;
          }
        }
        
        // Si aucun repas ne correspond, inclure quand même (pour éviter de tout filtrer)
        // L'utilisateur pourra voir toutes les recettes générées
        return true;
      }).toList();
    }

    // ═══════════════════════════════════════════════════════════════
    // ÉTAPE 2 : CALCUL DU MULTIPLICATEUR
    // ═══════════════════════════════════════════════════════════════
    final multiplier = (targetPeople / basePortions) * numberOfDays;
    
    // Si le multiplicateur est 1.0, pas besoin d'ajuster
    if (multiplier == 1.0) {
      return filteredRecipes;
    }

    // ═══════════════════════════════════════════════════════════════
    // ÉTAPE 3 : AJUSTEMENT DES QUANTITÉS
    // ═══════════════════════════════════════════════════════════════
    return filteredRecipes.map((recipe) {
      // Créer de nouvelles sections d'ingrédients avec quantités ajustées
      final adjustedSections = recipe.ingredientsSections.map((section) {
        final adjustedItems = section.items.map((item) {
          final adjustedQuantity = _adjustQuantity(item.nom, item.quantite, multiplier, numberOfDays, basePortions);
          return IngredientItem(
            nom: item.nom,
            quantite: adjustedQuantity,
            enInventaire: item.enInventaire,
          );
        }).toList();
        
        return IngredientSection(
          titreSection: section.titreSection,
          items: adjustedItems,
        );
      }).toList();

      // Ajuster aussi les quantités de l'accompagnement si présent
      SideDishRecipe? adjustedSideDish;
      if (recipe.accompagnement != null) {
        final adjustedSideIngredients = recipe.accompagnement!.ingredients.map((item) {
          final adjustedQuantity = _adjustQuantity(item.nom, item.quantite, multiplier, numberOfDays, basePortions);
          return IngredientItem(
            nom: item.nom,
            quantite: adjustedQuantity,
            enInventaire: item.enInventaire,
          );
        }).toList();
        
        adjustedSideDish = SideDishRecipe(
          titre: recipe.accompagnement!.titre,
          ingredients: adjustedSideIngredients,
          instructions: recipe.accompagnement!.instructions,
        );
      }

      // Créer une nouvelle recette avec les quantités ajustées
      return RecipeData(
        info: recipe.info,
        ingredientsSections: adjustedSections,
        instructions: recipe.instructions,
        suggestions: recipe.suggestions,
        accompagnement: adjustedSideDish,
      );
    }).toList();
  }

  /// Valide et corrige les quantités absurdes générées par l'IA
  /// Cette fonction corrige les quantités AVANT la multiplication
  RecipeData _validateAndCorrectQuantities(RecipeData recipe, {required int basePortions}) {
    final correctedSections = recipe.ingredientsSections.map((section) {
      final correctedItems = section.items.map((item) {
        final correctedQuantity = _correctAbsurdQuantity(item.nom, item.quantite, basePortions);
        return IngredientItem(
          nom: item.nom,
          quantite: correctedQuantity,
          enInventaire: item.enInventaire,
        );
      }).toList();
      
      return IngredientSection(
        titreSection: section.titreSection,
        items: correctedItems,
      );
    }).toList();
    
    // Corriger aussi les quantités de l'accompagnement si présent
    SideDishRecipe? correctedSideDish;
    if (recipe.accompagnement != null) {
      final correctedSideIngredients = recipe.accompagnement!.ingredients.map((item) {
        final correctedQuantity = _correctAbsurdQuantity(item.nom, item.quantite, basePortions);
        return IngredientItem(
          nom: item.nom,
          quantite: correctedQuantity,
          enInventaire: item.enInventaire,
        );
      }).toList();
      
      correctedSideDish = SideDishRecipe(
        titre: recipe.accompagnement!.titre,
        ingredients: correctedSideIngredients,
        instructions: recipe.accompagnement!.instructions,
      );
    }

    return RecipeData(
      info: recipe.info,
      ingredientsSections: correctedSections,
      instructions: recipe.instructions,
      suggestions: recipe.suggestions,
      accompagnement: correctedSideDish,
    );
  }

  /// Corrige une quantité absurde en appliquant des limites maximales
  String _correctAbsurdQuantity(String ingredientName, String quantity, int basePortions) {
    // Parser la quantité
    final quantityMatch = RegExp(r'^(\d+(?:[.,]\d+)?)\s*(.*)$').firstMatch(quantity);
    if (quantityMatch == null) return quantity;
    
    var baseNumber = double.parse(quantityMatch.group(1)!.replaceAll(',', '.'));
    final unit = quantityMatch.group(2)?.trim() ?? '';
    final ingredientLower = ingredientName.toLowerCase();
    
    // Détecter le type d'ingrédient (vérifier dans le nom ET dans l'unité)
    final unitLower = unit.toLowerCase();
    
    final isProteine = ingredientLower.contains('poulet') ||
        ingredientLower.contains('saumon') ||
        ingredientLower.contains('thon') ||
        ingredientLower.contains('filet') ||
        ingredientLower.contains('poitrine') ||
        ingredientLower.contains('steak') ||
        ingredientLower.contains('bœuf') ||
        ingredientLower.contains('boeuf') ||
        ingredientLower.contains('porc') ||
        ingredientLower.contains('poisson') ||
        unitLower.contains('poitrine') ||
        unitLower.contains('filet') ||
        unitLower.contains('steak') ||
        unitLower.contains('cuisse') ||
        unitLower.contains('escalope');
    
    final isOeuf = ingredientLower.contains('oeuf') || ingredientLower.contains('œuf') ||
        unitLower.contains('oeuf') || unitLower.contains('œuf');
    
    final isAromate = ingredientLower.contains('ail') ||
        ingredientLower.contains('oignon') ||
        ingredientLower.contains('gingembre') ||
        ingredientLower.contains('épice') ||
        ingredientLower.contains('epice') ||
        ingredientLower.contains('herbe') ||
        unitLower.contains('gousse') ||
        unitLower.contains('gousses');
    
    final isFruit = ingredientLower.contains('framboise') ||
        ingredientLower.contains('fraise') ||
        ingredientLower.contains('fruit') ||
        (ingredientLower.contains('baie') && !ingredientLower.contains('viande'));
    
    final isMiel = ingredientLower.contains('miel') ||
        (unitLower.contains('miel') && !ingredientLower.contains('pomme'));
    
    // Appliquer les limites maximales selon le type d'ingrédient
    if (isProteine) {
      // Protéines : maximum 1 portion par personne
      if (unitLower.contains('poitrine') || unitLower.contains('filet') || unitLower.contains('steak') ||
          unitLower.contains('cuisse') || unitLower.contains('escalope')) {
        final maxQuantity = basePortions.toDouble(); // Max 2 pour 2 personnes
        if (baseNumber > maxQuantity) {
          // Préserver le pluriel/singulier de l'unité
          final correctedUnit = baseNumber > 1 && !unitLower.endsWith('s') 
              ? unit + 's' 
              : baseNumber <= 1 && unitLower.endsWith('s')
                  ? unit.substring(0, unit.length - 1)
                  : unit;
          baseNumber = maxQuantity;
          debugPrint('⚠️ Quantité corrigée : $ingredientName ${quantityMatch.group(1)} $unit -> ${baseNumber.toInt()} $correctedUnit');
        }
      } else if (unitLower.contains('g') || unitLower.contains('kg')) {
        final maxGrams = basePortions * 200; // Max 200g par personne
        if (baseNumber > maxGrams) {
          baseNumber = maxGrams.toDouble();
          debugPrint('⚠️ Quantité corrigée : $ingredientName ${quantityMatch.group(1)} $unit -> ${baseNumber.toInt()} $unit');
        }
      } else {
        // Si c'est une protéine mais sans unité claire, limiter à basePortions quand même
        if (baseNumber > basePortions * 2) {
          baseNumber = (basePortions * 2).toDouble();
          debugPrint('⚠️ Quantité corrigée (protéine sans unité claire) : $ingredientName ${quantityMatch.group(1)} -> ${baseNumber.toInt()}');
        }
      }
    } else if (isOeuf) {
      // Œufs : maximum 3 par personne
      final maxOeufs = basePortions * 3;
      if (baseNumber > maxOeufs) {
        baseNumber = maxOeufs.toDouble();
        debugPrint('⚠️ Quantité corrigée : $ingredientName ${quantityMatch.group(1)} -> ${baseNumber.toInt()}');
      }
    } else if (isAromate) {
      // Aromates : maximum 1-2 par personne selon le type
      if (ingredientLower.contains('ail')) {
        final maxGousses = basePortions; // 1 gousse par personne max
        if (baseNumber > maxGousses) {
          baseNumber = maxGousses.toDouble();
          debugPrint('⚠️ Quantité corrigée : $ingredientName ${quantityMatch.group(1)} -> ${baseNumber.toInt()}');
        }
      } else if (ingredientLower.contains('oignon')) {
        final maxOignons = (basePortions / 2).ceilToDouble(); // 1/2 oignon par personne
        if (baseNumber > maxOignons) {
          baseNumber = maxOignons;
          debugPrint('⚠️ Quantité corrigée : $ingredientName ${quantityMatch.group(1)} -> $baseNumber');
        }
      }
    } else if (isFruit) {
      final unitLower = unit.toLowerCase();
      if (unitLower.contains('tasse') || unitLower.contains('cup')) {
        // Fruits en tasse : maximum 1/2 tasse par personne
        final maxTasses = (basePortions / 2).ceilToDouble();
        if (baseNumber > maxTasses) {
          baseNumber = maxTasses;
          debugPrint('⚠️ Quantité corrigée : $ingredientName ${quantityMatch.group(1)} $unit -> $baseNumber $unit');
        }
      } else if (unitLower.contains('g') || unitLower.contains('kg')) {
        // Fruits en poids : maximum 200g par personne
        final maxGrams = basePortions * 200;
        if (baseNumber > maxGrams) {
          baseNumber = maxGrams.toDouble();
          debugPrint('⚠️ Quantité corrigée : $ingredientName ${quantityMatch.group(1)} $unit -> ${baseNumber.toInt()} $unit');
        }
      }
    } else if (isMiel) {
      final unitLower = unit.toLowerCase();
      if (unitLower.contains('c.') || unitLower.contains('cuillère') || unitLower.contains('tbsp') || unitLower.contains('tsp')) {
        // Miel : maximum 1 c.à.soupe par personne
        final maxCuilleres = basePortions.toDouble();
        if (baseNumber > maxCuilleres) {
          baseNumber = maxCuilleres;
          debugPrint('⚠️ Quantité corrigée : $ingredientName ${quantityMatch.group(1)} $unit -> ${baseNumber.toInt()} $unit');
        }
      }
    }
    
    // Formater le résultat
    final formattedQuantity = baseNumber % 1 == 0
        ? baseNumber.toInt().toString()
        : baseNumber.toStringAsFixed(1).replaceAll(RegExp(r'\.?0+$'), '');
    
    return unit.isNotEmpty ? '$formattedQuantity $unit' : formattedQuantity;
  }

  /// Ajuste une quantité selon le multiplicateur
  /// Exemple : "2 poitrines" * 1.5 = "3 poitrines"
  /// Pour les aromates/épices, limite la multiplication même si numberOfDays > 1
  String _adjustQuantity(String ingredientName, String quantity, double multiplier, int numberOfDays, int basePortions) {
    // Parser la quantité (extraire le nombre)
    final quantityMatch = RegExp(r'^(\d+(?:[.,]\d+)?)\s*(.*)$').firstMatch(quantity);
    
    if (quantityMatch == null) {
      // Si on ne peut pas parser, retourner tel quel
      return quantity;
    }

    final baseNumber = double.parse(quantityMatch.group(1)!.replaceAll(',', '.'));
    final unit = quantityMatch.group(2) ?? '';
    
    // Détecter le type d'ingrédient pour appliquer des règles de multiplication appropriées
    final ingredientLower = ingredientName.toLowerCase();
    
    // Aromates/épices/condiments : multiplication très limitée
    final isAromate = (ingredientLower.contains('ail') ||
        ingredientLower.contains('oignon') ||
        ingredientLower.contains('échalote') ||
        ingredientLower.contains('échalotes') ||
        ingredientLower.contains('gingembre') ||
        ingredientLower.contains('curcuma') ||
        ingredientLower.contains('cumin') ||
        ingredientLower.contains('cannelle') ||
        ingredientLower.contains('paprika') ||
        ingredientLower.contains('poivre') ||
        ingredientLower.contains('sel') ||
        ingredientLower.contains('épice') ||
        ingredientLower.contains('epice') ||
        ingredientLower.contains('herbe') ||
        ingredientLower.contains('thym') ||
        ingredientLower.contains('romarin') ||
        ingredientLower.contains('origan') ||
        ingredientLower.contains('basilic') ||
        ingredientLower.contains('persil') ||
        ingredientLower.contains('coriandre') ||
        ingredientLower.contains('laurier') ||
        ingredientLower.contains('vinaigre') ||
        ingredientLower.contains('miel') || // Miel = condiment
        (ingredientLower.contains('sauce') && !ingredientLower.contains('huile')) ||
        ingredientLower.contains('condiment')) &&
        !ingredientLower.contains('huile') &&
        !ingredientLower.contains('beurre');
    
    // Protéines : détection pour plafonner les quantités
    final isProteine = ingredientLower.contains('poulet') ||
        ingredientLower.contains('saumon') ||
        ingredientLower.contains('thon') ||
        ingredientLower.contains('filet') ||
        ingredientLower.contains('poitrine') ||
        ingredientLower.contains('steak') ||
        ingredientLower.contains('bœuf') ||
        ingredientLower.contains('boeuf') ||
        ingredientLower.contains('porc') ||
        ingredientLower.contains('agneau') ||
        ingredientLower.contains('veau') ||
        ingredientLower.contains('poisson') ||
        ingredientLower.contains('crevette') ||
        ingredientLower.contains('tofu') ||
        ingredientLower.contains('tempeh');
    
    // IMPORTANT : Une recette = UN REPAS. On ne multiplie pas les quantités par le nombre de jours !
    // Si numberOfDays > 1, on multiplie SEULEMENT par le ratio personnes, PAS par les jours
    // Car les jours sont gérés en générant plusieurs recettes différentes, pas en multipliant une seule recette
    double effectiveMultiplier = multiplier;
    
    if (numberOfDays > 1) {
      // Extraire seulement le ratio personnes (sans les jours)
      final ratioPersonnes = multiplier / numberOfDays;
      
      // Pour les aromates/épices/condiments : multiplication très limitée
      if (isAromate) {
        // Maximum 2x même pour 4 personnes (les épices ne se multiplient pas linéairement)
        effectiveMultiplier = ratioPersonnes.clamp(0.5, 2.0);
      }
      // Pour les protéines : plafonner sévèrement
      else if (isProteine) {
        // Maximum 2x pour les protéines (2 personnes = 1x, 4 personnes = 2x)
        // JAMAIS plus de 2 portions par personne même pour plusieurs jours
        effectiveMultiplier = ratioPersonnes.clamp(1.0, 2.0);
      }
      // Pour tous les autres ingrédients (féculents, légumes, etc.)
      else {
        // Multiplier par le ratio personnes seulement, avec un plafond raisonnable
        effectiveMultiplier = ratioPersonnes.clamp(0.5, 3.0);
      }
    }
    // Si numberOfDays = 1, on applique le multiplicateur normal (ratio personnes seulement)
    else {
      // Dans ce cas, multiplier = ratio personnes seulement (car numberOfDays = 1)
      // Mais on plafonne quand même pour éviter les quantités absurdes
      if (isAromate) {
        effectiveMultiplier = multiplier.clamp(0.5, 2.0);
      } else if (isProteine) {
        effectiveMultiplier = multiplier.clamp(1.0, 2.0);
      } else {
        effectiveMultiplier = multiplier.clamp(0.5, 3.0);
      }
    }
    
    // Calculer la nouvelle quantité
    final newQuantity = baseNumber * effectiveMultiplier;
    
    // Formater le résultat (arrondir à 1 décimale si nécessaire)
    final formattedQuantity = newQuantity % 1 == 0
        ? newQuantity.toInt().toString()
        : newQuantity.toStringAsFixed(1).replaceAll(RegExp(r'\.?0+$'), '');
    
    // Reconstruire la chaîne avec l'unité
    return unit.isNotEmpty ? '$formattedQuantity $unit' : formattedQuantity;
  }

  /// Vérifie si une catégorie de recette correspond à un type de repas sélectionné
  bool _matchesMealType(String category, String mealTypeId) {
    final mealLabel = MealTypeMapper.idToLabel(mealTypeId).toLowerCase();
    
    // Correspondances flexibles
    final mappings = {
      'dejeuner': ['petit-déjeuner', 'petit dejeuner', 'breakfast', 'déjeuner'],
      'diner': ['déjeuner', 'lunch', 'midi'],
      'souper': ['souper', 'dîner', 'dinner', 'soir'],
      'collation': ['collation', 'snack', 'encas'],
      'dessert': ['dessert', 'sweet'],
      'boissons': ['boisson', 'drink', 'beverage'],
    };
    
    final possibleLabels = mappings[mealTypeId] ?? [mealLabel];
    return possibleLabels.any((label) => category.contains(label));
  }

  // ════════════════════════════════════════════════════════════
  // GÉNÉRATION DE RECETTE
  // ════════════════════════════════════════════════════════════

  /// Nettoie la réponse Markdown en retirant les balises de code
  String _cleanMarkdownResponse(String response) {
    // Retirer les balises de code markdown au début
    response = response.replaceFirst(RegExp(r'^```(?:json|markdown|md)\s*\n?', multiLine: false), '');
    // Retirer les balises de code markdown à la fin
    response = response.replaceFirst(RegExp(r'\n?```\s*$', multiLine: false), '');
    // Retirer aussi les balises au milieu si elles apparaissent (peu probable mais sécurité)
    response = response.replaceAll(RegExp(r'```(?:json|markdown|md)\s*\n?', multiLine: false), '');
    response = response.replaceAll(RegExp(r'\n?```\s*', multiLine: false), '');
    // Nettoyer les espaces en début/fin
    return response.trim();
  }

  /// Génère une recette avec des ingrédients prioritaires optionnels (proches de l'expiration)
  Future<void> _generateRecipe({List<String>? priorityIngredients}) async {
    // Utiliser les ingrédients prioritaires du widget si disponibles
    final finalPriorityIngredients = priorityIngredients ?? widget.priorityIngredients;
    
    // ═══════════════════════════════════════════════════════════════
    // CORRECTION BUG : Recharger les préférences AVANT la validation
    // ═══════════════════════════════════════════════════════════════
    // IMPORTANT : Charger les préférences (régime, etc.) pour avoir la valeur à jour
    // Sinon _loadedDietId peut être obsolète et utiliser l'ancien régime
    await _loadAllPreferences();
    
    // Recharger l'inventaire pour s'assurer d'avoir les données les plus récentes
    await _loadAllInventories();
    
    final availableIngredients = _getAvailableIngredients();

    if (availableIngredients.isEmpty && _selectedNutritionFoods.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Sélectionnez des aliments ou ajoutez des ingrédients !',
          ),
        ),
      );
      return;
    }

    // Vérifier si inventaire limité
    if (InventoryAnalyzer.isLimited(
      _allInventoryIngredients,
      _ingredientMode,
      _selectedNutritionFoods.length,
    )) {
      final shouldContinue = await _showInventoryLimitedDialog();
      if (!shouldContinue) return;
    }

    setState(() {
      _isLoading = true;
      _generatedRecipe = null;
      _imageUrl = null;
    });

    try {
      // Charger les ingrédients exclus
      final prefs = await SharedPreferences.getInstance();
      final excludedIngredients =
          prefs.getStringList('excluded_ingredients') ?? [];

      // Préparer les ingrédients
      // En mode strict, vérifier que les ingrédients obligatoires sont dans l'inventaire
      List<String> obligatoryIngredients = [];
      if (_ingredientMode == IngredientMode.strict) {
        // Filtrer pour ne garder que les ingrédients qui sont dans l'inventaire
        obligatoryIngredients = _selectedNutritionFoods
            .where((food) => _allInventoryIngredients.any((inv) =>
                inv.toLowerCase().contains(food.name.toLowerCase()) ||
                food.name.toLowerCase().contains(inv.toLowerCase())))
            .map((f) => f.name)
            .toList();
      } else {
        obligatoryIngredients =
            _selectedNutritionFoods.map((f) => f.name).toList();
      }

      // Filtrer par protéines préférées SAUF en mode libre
      if (_ingredientMode != IngredientMode.free) {
        obligatoryIngredients =
            _applyProteinPreferenceFilter(obligatoryIngredients);
      }

      final additionalIngredients = await _getRandomIngredients(availableIngredients);

      // Construire la liste des ingrédients en respectant l'ordre de priorité :
      // 1. Ingrédients prioritaires (proches de l'expiration)
      // 2. Ingrédients obligatoires (sélectionnés par l'utilisateur)
      // 3. Ingrédients additionnels (pour compléter)
      List<String> allSelectedIngredients = [];
      
      // Ajouter les ingrédients prioritaires en premier
      if (finalPriorityIngredients != null && finalPriorityIngredients.isNotEmpty) {
        for (final priority in finalPriorityIngredients) {
          // Trouver l'ingrédient correspondant dans les listes disponibles
          final matching = [...obligatoryIngredients, ...additionalIngredients]
              .where((ing) => 
                  ing.toLowerCase().contains(priority.toLowerCase()) ||
                  priority.toLowerCase().contains(ing.toLowerCase()))
              .toList();
          if (matching.isNotEmpty && !allSelectedIngredients.contains(matching.first)) {
            allSelectedIngredients.add(matching.first);
          }
        }
      }
      
      // Ajouter les ingrédients obligatoires (s'ils ne sont pas déjà ajoutés)
      for (final ing in obligatoryIngredients) {
        if (!allSelectedIngredients.contains(ing)) {
          allSelectedIngredients.add(ing);
        }
      }
      
      // Ajouter les ingrédients additionnels (s'ils ne sont pas déjà ajoutés)
      for (final ing in additionalIngredients) {
        if (!allSelectedIngredients.contains(ing)) {
          allSelectedIngredients.add(ing);
        }
      }

      if (_ingredientMode == IngredientMode.strict) {
        // Filtrer pour ne garder que les ingrédients qui sont vraiment dans l'inventaire
        allSelectedIngredients = allSelectedIngredients.where((ingredient) {
          return _allInventoryIngredients.any((inv) {
            final invLower = inv.toLowerCase();
            final ingLower = ingredient.toLowerCase();
            // Correspondance exacte ou partielle
            return invLower == ingLower ||
                invLower.contains(ingLower) ||
                ingLower.contains(invLower);
          });
        }).toList();

        // Si après filtrage il n'y a plus d'ingrédients, avertir l'utilisateur
        if (allSelectedIngredients.isEmpty &&
            _allInventoryIngredients.isNotEmpty) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Aucun ingrédient valide trouvé dans votre inventaire pour le mode strict.',
              ),
              backgroundColor: Colors.green,
            ),
          );
          setState(() {
            _isLoading = false;
          });
          return;
        }
      }

      // Filtrer par protéines préférées SAUF en mode libre (l'IA choisit librement)
      if (_ingredientMode != IngredientMode.free) {
        allSelectedIngredients =
            _applyProteinPreferenceFilter(allSelectedIngredients);
      }
      _ensureAllowedProteinPresence(allSelectedIngredients);

      // Construire le prompt avec préférences adaptées au mode
      String finalPreferenceString = _loadedPreferenceString;
      
      // En mode libre, retirer les restrictions de protéines du prompt pour laisser l'IA choisir librement
      if (_ingredientMode == IngredientMode.free) {
        // Supprimer toute la section des protéines (autorisées + interdites) du texte de préférences
        // Cela permet à l'IA de varier librement dans ses choix de protéines
        finalPreferenceString = finalPreferenceString.replaceAll(
          RegExp(r'🥩 PROTÉINES AUTORISÉES.*?🚫 PROTÉINES STRICTEMENT INTERDITES.*?\n\n', dotAll: true),
          ''
        );
        // Supprimer aussi si seule la section "autorisées" existe
        finalPreferenceString = finalPreferenceString.replaceAll(
          RegExp(r'🥩 PROTÉINES AUTORISÉES.*?\n\n', dotAll: true),
          ''
        );
        // Nettoyer les doubles sauts de ligne qui pourraient rester
        finalPreferenceString = finalPreferenceString.replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
      }

      // Construire un map des catégories pour les ingrédients sélectionnés
      Map<String, String> selectedCategories = {};
      for (final ingredient in allSelectedIngredients) {
        String category = 'autres';
        if (_ingredientCategories.containsKey(ingredient)) {
          category = _ingredientCategories[ingredient]!;
        } else {
          // Détecter la catégorie pour les ingrédients non-inventaire (avec mémoire)
          for (final storageKey in ['ingredients_gardemanger', 'ingredients_frigo', 'epices']) {
            final detected = await CategoryManager.detectCategory(ingredient, storageKey);
            if (detected != 'autres') {
              category = detected;
              break;
            }
          }
        }
        selectedCategories[ingredient] = category;
      }

      final fibonacciPriorityText = _buildFibonacciPriorityText(
        allSelectedIngredients,
        selectedCategories,
      );
      allSelectedIngredients = _sortIngredientsByFibonacciPriority(
        allSelectedIngredients,
        selectedCategories,
      );

      // Filtrer les ingrédients prioritaires pour ne garder que ceux disponibles
      final validPriorityIngredients = finalPriorityIngredients != null
          ? finalPriorityIngredients.where((priorityIng) {
              return allSelectedIngredients.any((ing) =>
                  ing.toLowerCase().contains(priorityIng.toLowerCase()) ||
                  priorityIng.toLowerCase().contains(ing.toLowerCase()));
            }).toList()
          : <String>[];

      // Charger les règles apprises du feedback utilisateur
      final learnedRules = await RecipeFeedbackManager.getLearnedRules();
      
      // Charger la mémoire à long terme des préférences utilisateur
      final userMemorySummary = await PreferencesLearningService.getProfileSummary();
      
      // Charger la mémoire de style (textures, saveurs, méthodes)
      final styleMemorySummary = await PreferencesLearningService.getStyleProfileSummary();
      
      // Compter les ingrédients solides disponibles pour informer l'IA
      final solidIngredientsAvailable = _countSolidIngredients(allSelectedIngredients);

      // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
      // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
      // MODE STRICT : GARDER le mode Strict, ne PAS passer en Flexible
      IngredientMode effectiveMode = _ingredientMode;

      // En mode Strict, vérifier si le régime peut être respecté
      String dietWarningMessage = '';
      bool shouldBlockGeneration = false;
      if (_ingredientMode == IngredientMode.strict && _loadedDietId != DietId.NONE) {
        final compatibilityCheck = _checkDietaryCompatibility(
          allSelectedIngredients,
          _loadedDietId,
          _isAyurvedicKaphaActive,
        );
        
        dietWarningMessage = compatibilityCheck[1];
        shouldBlockGeneration = compatibilityCheck[2] == 'true';
        
        if (shouldBlockGeneration) {
          // IMPOSSIBLE : Afficher le warning et bloquer
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(dietWarningMessage),
                backgroundColor: Colors.red,
                duration: Duration(seconds: 8),
              ),
            );
          }
          throw Exception(dietWarningMessage);
        } else if (dietWarningMessage.isNotEmpty) {
          // INVENTAIRE LIMITÉ : Afficher le warning mais générer quand même
          debugPrint(dietWarningMessage);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(dietWarningMessage),
                backgroundColor: Colors.orange,
                duration: Duration(seconds: 5),
              ),
            );
          }
        }
      }

      // Avertir si inventaire très limité (mais pas bloquant)
      if (solidIngredientsAvailable < 2 && _ingredientMode == IngredientMode.strict) {
        debugPrint('⚠️ Inventaire très limité : Seulement $solidIngredientsAvailable ingrédient(s) solide(s). Les recettes générées seront simples mais cohérentes.');
      }
      
      // Avertir si pas assez d'ingrédients solides
      if (solidIngredientsAvailable < 3) {
        debugPrint('⚠️ ATTENTION : Seulement $solidIngredientsAvailable ingrédient(s) solide(s) disponible(s). Minimum 2-3 requis pour générer des recettes valides.');
      }
      
      // Ajuster les objectifs nutritionnels selon le type de repas si l'option est activée
      final prefsForNutrition = await SharedPreferences.getInstance();
      final nutritionTrackingEnabled = prefsForNutrition.getBool('recipe_nutrition_tracking') ?? false;
      
      int adjustedCalories = _caloriesGoal;
      int adjustedProteins = _proteinsGoal;
      int adjustedCarbs = _carbsGoal;
      int adjustedFats = _fatsGoal;
      
      if (nutritionTrackingEnabled) {
        final mealType = _getDisplayedMealType().toLowerCase();
        // Répartition : 25% petit-déj, 35% déjeuner, 30% dîner, 10% collations
        double mealRatio = 0.30; // Par défaut (dîner)
        if (mealType.contains('petit') || mealType.contains('breakfast') || mealType.contains('déjeuner') && mealType.contains('petit')) {
          mealRatio = 0.25; // Petit-déjeuner
        } else if (mealType.contains('déjeuner') || mealType.contains('lunch') || mealType.contains('midi')) {
          mealRatio = 0.35; // Déjeuner
        } else if (mealType.contains('dîner') || mealType.contains('dinner') || mealType.contains('souper') || mealType.contains('soir')) {
          mealRatio = 0.30; // Dîner
        } else if (mealType.contains('collation') || mealType.contains('snack') || mealType.contains('encas')) {
          mealRatio = 0.10; // Collation
        }
        
        adjustedCalories = (_caloriesGoal * mealRatio).round();
        adjustedProteins = (_proteinsGoal * mealRatio).round();
        adjustedCarbs = (_carbsGoal * mealRatio).round();
        adjustedFats = (_fatsGoal * mealRatio).round();
      }
      
      // Construire le prompt
      // NOTE : On demande à l'IA de générer pour une base de 2 personnes
      // Les quantités seront ajustées automatiquement après selon le nombre de personnes sélectionné
      final prompt = PromptBuilder.buildRecipePrompt(
        ingredients: allSelectedIngredients,
        ingredientCategories: selectedCategories,
        mealType: _getDisplayedMealType(),
        preferences: finalPreferenceString,
        numberOfPeople: 2, // Base fixe de 2 personnes (sera ajusté après)
        numberOfRecipes: _numberOfRecipes,
        caloriesGoal: adjustedCalories,
        proteinsGoal: adjustedProteins,
        carbsGoal: adjustedCarbs,
        fatsGoal: adjustedFats,
        isKaphaActive:
            _isAyurvedicKaphaActive, // CORRECTION : Utiliser le flag explicite
        languageCode: AppLocalizations.instance.currentLanguage,
        currentDiet: _loadedDietId, // ═══════════════════════════════════════════════════════════════
        // NOUVEAU : Passer le régime explicite au lieu de le parser depuis preferences
        // ═══════════════════════════════════════════════════════════════
        excludedIngredients: excludedIngredients,
        isStrictMode: effectiveMode == IngredientMode.strict,
        ingredientMode: effectiveMode, // Passer le mode effectif (peut être auto-switché)
        priorityIngredients: validPriorityIngredients,
        fibonacciPriorityText: fibonacciPriorityText,
        learnedRules: learnedRules, // Ajouter les règles apprises
        userMemorySummary: userMemorySummary, // Ajouter la mémoire à long terme
        styleMemorySummary: styleMemorySummary, // Ajouter la mémoire de style
        solidIngredientsCount: solidIngredientsAvailable, // Passer le nombre d'ingrédients solides
      );

      // Générer la recette (format JSON)
      var recipeJsonString = await AIService.generateRecipe(prompt: prompt);

      // --- DÉBUT DE LA MODIFICATION ---
      

      // Nettoyage Chirurgical : On garde juste ce qu'il y a entre { et }
      try {
        final startIndex = recipeJsonString.indexOf('{');
        final endIndex = recipeJsonString.lastIndexOf('}');

        if (startIndex != -1 && endIndex != -1) {
          recipeJsonString = recipeJsonString.substring(startIndex, endIndex + 1);
        } else {
          throw Exception("Aucun objet JSON trouvé dans la réponse (pas d'accolades).");
        }
      } catch (e) {
        debugPrint("⚠️ Erreur lors du nettoyage du JSON : $e");
        // On continue quand même, au cas où le string était déjà propre
      }
      // --- FIN DE LA MODIFICATION ---

      // Parser le JSON
      List<RecipeData> parsedRecipesList = [];
      try {
        final jsonData = jsonDecode(recipeJsonString);
        
        // Gérer le format avec "recettes" (nouveau format)
        if (jsonData is Map<String, dynamic> && jsonData.containsKey('recettes')) {
          final recettesList = jsonData['recettes'] as List<dynamic>;
          for (final recetteObj in recettesList) {
            try {
              parsedRecipesList.add(RecipeData.fromJson(recetteObj as Map<String, dynamic>));
            } catch (e) {
              debugPrint('❌ Erreur parsing recette individuelle: $e');
            }
          }
        } else if (jsonData is List<dynamic>) {
          // Format tableau direct
          for (final recetteObj in jsonData) {
            try {
              parsedRecipesList.add(RecipeData.fromJson(recetteObj as Map<String, dynamic>));
            } catch (e) {
              debugPrint('❌ Erreur parsing recette individuelle: $e');
            }
          }
        } else if (jsonData is Map<String, dynamic>) {
          // Une seule recette (ancien format)
          try {
            parsedRecipesList.add(RecipeData.fromJson(jsonData));
          } catch (e) {
            debugPrint('❌ Erreur parsing recette unique: $e');
          }
        }
      } catch (e) {
        debugPrint('❌ Erreur parsing JSON: $e');
        debugPrint('📄 JSON reçu: $recipeJsonString');
        throw Exception('Erreur lors du parsing de la recette JSON. Veuillez réessayer.');
      }

      // Si l'utilisateur demande 1 recette, on force à n'en garder qu'une
      if (_numberOfRecipes == 1 && parsedRecipesList.length > 1) {
        parsedRecipesList = [parsedRecipesList.first];
      }

      // Retirer les oeufs si une autre protéine est déjà présente (sauf petit-déj)
      parsedRecipesList = _removeEggMixingFromRecipes(parsedRecipesList);

      // Assurer un accompagnement si le plat n'est pas complet (sauf petit-déj)
      parsedRecipesList = _ensureAccompanimentForRecipes(
        parsedRecipesList,
        isStrictMode: effectiveMode == IngredientMode.strict,
        isBreakfast: _isBreakfastMealType(_getDisplayedMealType()),
      );

      // ═══════════════════════════════════════════════════════════════
      // ÉTAPE 1.5 : VALIDATION ET CORRECTION DES QUANTITÉS ABSURDES
      // ═══════════════════════════════════════════════════════════════
      // Corriger les quantités absurdes générées par l'IA avant la multiplication
      final validatedRecipes = parsedRecipesList.map((recipe) {
        return _validateAndCorrectQuantities(recipe, basePortions: 2);
      }).toList();

      // ═══════════════════════════════════════════════════════════════
      // ÉTAPE 2 : CALCUL DES PORTIONS (Après validation)
      // ═══════════════════════════════════════════════════════════════
      // L'IA a généré les quantités pour une base de 2 personnes.
      // On applique maintenant le multiplicateur selon la formule :
      // Quantité = (Quantité Base) * (Nb Personnes / 2) * Nb Jours
      
      // Charger le nombre de jours depuis les préférences
      final prefsForDays = await SharedPreferences.getInstance();
      final numberOfDays = prefsForDays.getInt('recipe_days_count') ?? 1;
      
      var adjustedRecipes = _applyPortionMultiplier(
        validatedRecipes,
        basePortions: 2, // Base fixe de 2 personnes (comme demandé à l'IA)
        targetPeople: _numberOfPeople, // Nombre de personnes sélectionné par l'utilisateur
        numberOfDays: numberOfDays, // Nombre de jours depuis les préférences
        selectedMealTypes: _selectedMealIDs, // Filtrer selon les repas sélectionnés
      );

      // Stocker les recettes parsées et ajustées
      if (mounted) {
        setState(() {
          _parsedRecipes = adjustedRecipes;
          _generatedRecipe = null; // Plus de Markdown
          _selectedRecipeIndices = Set.from(List.generate(adjustedRecipes.length, (i) => i));
        });
      }

      // Générer l'image (uniquement si 1 recette)
      if (_numberOfRecipes == 1 &&
          adjustedRecipes.isNotEmpty &&
          AIService._openAIApiKey.isNotEmpty &&
          AIService._openAIApiKey != 'VOTRE_CLE_OPENAI_ICI') {
        // Extraire le titre depuis la recette parsée
        String recipeName = adjustedRecipes[0].info.titre;

        try {
          final imageUrl = await AIService.generateImage(recipeName: recipeName);
          if (mounted) {
            setState(() {
              _imageUrl = imageUrl;
            });
          }
        } catch (e) {
          debugPrint('�� �� Erreur génération image: $e');
        }
      }
    } catch (e) {
      // Gestion d'erreur (conservée)
      final errorMessage = e.toString().contains('Exception:')
          ? e.toString().substring(11)
          : e.toString();

      // Message spécial pour les erreurs 429
      String userMessage = errorMessage;
      if (errorMessage.contains('429') || errorMessage.contains('Rate limit') || errorMessage.contains('quota')) {
        userMessage = 'Trop de requêtes. Veuillez attendre 1-2 minutes avant de réessayer.\n\nConseil : Les quotas Gemini sont de 15 requêtes/minute.';
      } else if (errorMessage.contains('403') || errorMessage.contains('invalide')) {
        userMessage = 'Clé API invalide ou expirée. Veuillez vérifier votre clé API Gemini.';
      } else if (errorMessage.contains('400') || errorMessage.contains('trop long')) {
        userMessage = 'Requête trop longue. Réduisez la taille de votre inventaire ou simplifiez vos préférences.';
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${AppLocalizations.instance.errorPrefix}$userMessage'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
  // ════════════════════════════════════════════════════════════
  // DIALOGUE INVENTAIRE LIMITÉ
  // ════════════════════════════════════════════════════════════

  Future<bool> _showInventoryLimitedDialog() async {
    final gaps = InventoryAnalyzer.analyzeGaps(
      _allInventoryIngredients,
      _ingredientMode,
    );

    final userChoice = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.shopping_basket, color: Colors.green, size: 28),
            const SizedBox(width: 12),
            Expanded(child: Text(AppLocalizations.instance.limitedInventory)),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${AppLocalizations.instance.youOnlyHave} ${_allInventoryIngredients.length} ${AppLocalizations.instance.ingredientsCount}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 16),
              if (gaps['totalGaps'] > 0) ...[
                Text(AppLocalizations.instance.missingCategories),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if ((gaps['missingProteins'] as List).isNotEmpty)
                      _buildGapChip(AppLocalizations.instance.proteinsCategory,
                          Icons.restaurant, Colors.red),
                    if ((gaps['missingStarches'] as List).isNotEmpty)
                      _buildGapChip(AppLocalizations.instance.starchesCategory,
                          Icons.grain, Colors.amber),
                    if ((gaps['missingVegetables'] as List).isNotEmpty)
                      _buildGapChip(
                          AppLocalizations.instance.vegetablesCategory,
                          Icons.eco,
                          Colors.green),
                    if ((gaps['missingEssentials'] as List).isNotEmpty)
                      _buildGapChip(
                          AppLocalizations.instance.essentialsCategory,
                          Icons.warning,
                          Colors.green),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 16),
              Text(
                AppLocalizations.instance.whatDoYouWant,
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
        actions: [
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).pop('generate'),
            icon: const Icon(Icons.restaurant_menu),
            label: Text(AppLocalizations.instance.generateAnyway),
          ),
        ],
      ),
    );

    return userChoice == 'generate';
  }

  Widget _buildGapChip(String label, IconData icon, Color color) {
    return Chip(
      avatar: Icon(icon, size: 16, color: color),
      label: Text(label), // label is already translated
      backgroundColor: color.withOpacity(0.1),
      side: BorderSide(color: color, width: 1),
    );
  }

  // ════════════════════════════════════════════════════════════
  // SAUVEGARDE ET ACCEPTATION DE RECETTE
  // ════════════════════════════════════════════════════════════

  Future<void> _saveRecipe() async {
    if (_parsedRecipes == null || _parsedRecipes!.isEmpty) return;

    // Si plusieurs recettes, vérifier qu'au moins une est sélectionnée
    if (_numberOfRecipes > 1) {
      if (_selectedRecipeIndices.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Sélectionnez au moins une recette à sauvegarder.'),
            backgroundColor: Colors.green,
          ),
        );
        return;
      }
    }

    final prefs = await SharedPreferences.getInstance();
    List<String> savedRecipes =
        prefs.getStringList('recettes_enregistrees') ?? [];

    // Obtenir les recettes à sauvegarder
    List<RecipeData> recipesToSave;
    if (_numberOfRecipes > 1 && _selectedRecipeIndices.isNotEmpty) {
      recipesToSave = _selectedRecipeIndices
          .map((index) => _parsedRecipes![index])
          .toList();
    } else {
      recipesToSave = _parsedRecipes!;
    }

    // Formater chaque recette en texte pour la sauvegarde
    for (final recipe in recipesToSave) {
      String recipeText = _formatRecipeForSharing(recipe);
      if (_imageUrl != null && _numberOfRecipes == 1 && recipesToSave.length == 1) {
        recipeText = '$recipeText\n\n[IMAGE_URL]$_imageUrl';
      }
      if (recipeText.trim().isNotEmpty) {
        savedRecipes.add(recipeText.trim());
      }
    }
    
    await prefs.setStringList('recettes_enregistrees', savedRecipes);
    
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${recipesToSave.length} recette(s) sauvegardée(s) !'),
        backgroundColor: Colors.green,
      ),
    );
  }

  Future<void> _acceptRecipe() async {
    if (_parsedRecipes == null || _parsedRecipes!.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Générez une recette d\'abord.')),
      );
      return;
    }

    // Si plusieurs recettes, vérifier qu'au moins une est sélectionnée
    if (_numberOfRecipes > 1) {
      if (_selectedRecipeIndices.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Sélectionnez au moins une recette à accepter.'),
            backgroundColor: Colors.green,
          ),
        );
        return;
      }
    }

    final selectedCount = _numberOfRecipes > 1 
        ? _selectedRecipeIndices.length 
        : _numberOfRecipes;

    final shouldDeduct = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text('Accepter $selectedCount recette${selectedCount > 1 ? 's' : ''} ?'),
            content: SingleChildScrollView(
              child: Text(
                _numberOfRecipes > 1
                    ? 'Cela enregistrera le suivi nutritionnel et déduira les ingrédients des ${selectedCount} recette${selectedCount > 1 ? 's' : ''} sélectionnée${selectedCount > 1 ? 's' : ''} de vos inventaires.'
                    : 'Cela enregistrera le suivi nutritionnel et déduira les ingrédients de vos inventaires.',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Annuler'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Confirmer'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ) ??
        false;

    if (!shouldDeduct) return;

    // Obtenir les recettes à traiter
    List<RecipeData> recipesToProcess;
    if (_numberOfRecipes > 1 && _selectedRecipeIndices.isNotEmpty) {
      recipesToProcess = _selectedRecipeIndices
          .map((index) => _parsedRecipes![index])
          .toList();
    } else {
      recipesToProcess = _parsedRecipes!;
    }

    await _updateStorageFromParsedRecipes(recipesToProcess);
  }

  /// Met à jour le stock et le suivi nutritionnel à partir de recettes parsées
  Future<void> _updateStorageFromParsedRecipes(List<RecipeData> recipes) async {
    final prefs = await SharedPreferences.getInstance();

    int totalDeducted = 0;
    final List<ParsedIngredient> missingOverall = [];
    int recipesAddedToNutrition = 0;

    // Demander le type de repas une seule fois pour toutes les recettes
    final mealType = await _showMealTypeDialogForAccept();
    // Si l'utilisateur annule, on continue quand même avec la déduction mais sans nutrition

    for (final recipe in recipes) {
      // Convertir les ingrédients de la recette en ParsedIngredient
      final parsedIngredients = <ParsedIngredient>[];
      for (final item in recipe.allIngredients) {
        // Parser la quantité
        double quantity = 1.0;
        String unit = 'unité';
        
        try {
          final quantityMatch = RegExp(r'^(\d+(?:[.,]\d+)?)').firstMatch(item.quantite);
          if (quantityMatch != null) {
            quantity = double.parse(quantityMatch.group(1)!.replaceAll(',', '.'));
          }
        } catch (e) {
          // Si le parsing échoue, garder 1.0
        }

        parsedIngredients.add(ParsedIngredient(
          name: item.nom,
          quantity: quantity,
          unit: unit,
        ));
      }
      
      if (parsedIngredients.isEmpty) continue;

      // Déduire les ingrédients
      final result = await InventoryManager.deductFromAllInventories(
        prefs: prefs,
        usedIngredients: parsedIngredients,
      );

      totalDeducted += result.deductedCount;
      missingOverall.addAll(result.missingIngredients);

      // Enregistrer dans le suivi nutritionnel si un type de repas a été sélectionné
      if (mealType != null) {
        try {
          // Utiliser le titre de la recette parsée
          final recipeTitle = recipe.info.titre;
          
          // Calculer les valeurs nutritionnelles
          final nutrition = _calculateRecipeNutritionFromIngredients(parsedIngredients);
          
          // Estimation basée sur les ingrédients (les calories ne sont plus dans la structure JSON)
          double calories = nutrition.calories;
          if (calories == 0) {
            calories = parsedIngredients.length * 75.0;
          }

          // Utiliser les valeurs calculées ou des estimations
          final finalNutrition = nutrition.calories > 0
              ? nutrition
              : NutritionData(
                  calories: calories,
                  proteins: calories * 0.15,
                  carbs: calories * 0.50,
                  fats: calories * 0.35,
                );

          // Enregistrer dans le suivi nutritionnel
          debugPrint('📊 Enregistrement nutritionnel:');
          debugPrint('   - Recette: $recipeTitle');
          debugPrint('   - Repas: $mealType');
          debugPrint('   - Calories: ${finalNutrition.calories}');
          debugPrint('   - Protéines: ${finalNutrition.proteins}g');
          debugPrint('   - Glucides: ${finalNutrition.carbs}g');
          debugPrint('   - Lipides: ${finalNutrition.fats}g');
          
          await NutritionService.addRecipeNutrition(
            recipeName: recipeTitle,
            mealType: mealType,
            calories: finalNutrition.calories,
            proteins: finalNutrition.proteins,
            carbs: finalNutrition.carbs,
            fats: finalNutrition.fats,
          );

          debugPrint('✅ Recette enregistrée avec succès dans le suivi nutritionnel');
          recipesAddedToNutrition++;
        } catch (e, stackTrace) {
          debugPrint('❌ Erreur lors de l\'enregistrement nutritionnel: $e');
          debugPrint('Stack trace: $stackTrace');
        }
      }
    }

    if (!mounted) return;

    // Message de confirmation
    final messages = <String>[];
    if (totalDeducted > 0) {
      messages.add('$totalDeducted ingrédient(s) déduit(s)');
    }
    if (recipesAddedToNutrition > 0) {
      messages.add('$recipesAddedToNutrition recette(s) ajoutée(s) au suivi nutritionnel');
    }

    if (messages.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(messages.join(' et ')),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 3),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Aucun ingrédient trouvé dans vos inventaires'),
          backgroundColor: Colors.green,
        ),
      );
    }

    if (missingOverall.isNotEmpty) {
      _showStockOutDialog(missingOverall);
    }
  }

  Future<void> _updateStorage(String recipeText) async {
    final prefs = await SharedPreferences.getInstance();
    final recipes = recipeText.split('--- RECETTE SUIVANTE ---');

    int totalDeducted = 0;
    final List<ParsedIngredient> missingOverall = [];
    int recipesAddedToNutrition = 0;

    // Demander le type de repas une seule fois pour toutes les recettes
    final mealType = await _showMealTypeDialogForAccept();
    // Si l'utilisateur annule, on continue quand même avec la déduction mais sans nutrition

    for (final recipe in recipes) {
      if (recipe.trim().isEmpty) continue;

      final parsedIngredients = RecipeParser.extractFromRecipeText(recipe);
      if (parsedIngredients.isEmpty) continue;

      // Déduire les ingrédients
      final result = await InventoryManager.deductFromAllInventories(
        prefs: prefs,
        usedIngredients: parsedIngredients,
      );

      totalDeducted += result.deductedCount;
      missingOverall.addAll(result.missingIngredients);

      // Enregistrer dans le suivi nutritionnel si un type de repas a été sélectionné
      if (mealType != null) {
        try {
          // Extraire le titre de la recette
          final recipeTitle = _extractRecipeTitle(recipe);
          
          // Calculer les valeurs nutritionnelles
          final nutrition = _calculateRecipeNutritionFromIngredients(parsedIngredients);
          
          // Si les calories sont faibles, essayer d'extraire du texte
          double calories = nutrition.calories;
          if (calories == 0) {
            final calorieMatch = RegExp(r'(\d+)\s*(?:kcal|calories?)', caseSensitive: false)
                .firstMatch(recipe);
            if (calorieMatch != null) {
              calories = double.tryParse(calorieMatch.group(1) ?? '0') ?? 0;
            }
          }

          // Si toujours aucune calorie, estimation basée sur les ingrédients
          if (calories == 0) {
            calories = parsedIngredients.length * 75.0;
          }

          // Utiliser les valeurs calculées ou des estimations
          final finalNutrition = nutrition.calories > 0
              ? nutrition
              : NutritionData(
                  calories: calories,
                  proteins: calories * 0.15,
                  carbs: calories * 0.50,
                  fats: calories * 0.35,
                );

          // Enregistrer dans le suivi nutritionnel
          debugPrint('📊 Enregistrement nutritionnel:');
          debugPrint('   - Recette: $recipeTitle');
          debugPrint('   - Repas: $mealType');
          debugPrint('   - Calories: ${finalNutrition.calories}');
          debugPrint('   - Protéines: ${finalNutrition.proteins}g');
          debugPrint('   - Glucides: ${finalNutrition.carbs}g');
          debugPrint('   - Lipides: ${finalNutrition.fats}g');
          
          await NutritionService.addRecipeNutrition(
            recipeName: recipeTitle,
            mealType: mealType,
            calories: finalNutrition.calories,
            proteins: finalNutrition.proteins,
            carbs: finalNutrition.carbs,
            fats: finalNutrition.fats,
          );

          debugPrint('✅ Recette enregistrée avec succès dans le suivi nutritionnel');
          recipesAddedToNutrition++;
        } catch (e, stackTrace) {
          debugPrint('❌ Erreur lors de l\'enregistrement nutritionnel: $e');
          debugPrint('Stack trace: $stackTrace');
        }
      }
    }

    if (!mounted) return;

    // Message de confirmation
    final messages = <String>[];
    if (totalDeducted > 0) {
      messages.add('$totalDeducted ingrédient(s) déduit(s)');
    }
    if (recipesAddedToNutrition > 0) {
      messages.add('$recipesAddedToNutrition recette(s) ajoutée(s) au suivi nutritionnel');
    }

    if (messages.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(messages.join(' et ')),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 3),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Aucun ingrédient trouvé dans vos inventaires'),
          backgroundColor: Colors.green,
        ),
      );
    }

    if (missingOverall.isNotEmpty) {
      _showStockOutDialog(missingOverall);
    }
  }

  // Extraire le titre de la recette
  String _extractRecipeTitle(String recipeText) {
    final lines = recipeText.split('\n');
    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.startsWith('**') && trimmed.endsWith('**') && trimmed.length < 100) {
        return trimmed.replaceAll(RegExp(r'\*\*'), '').trim();
      }
      if (trimmed.isNotEmpty && trimmed.length < 50 && !trimmed.toLowerCase().contains('calor')) {
        return trimmed.replaceAll(RegExp(r'^\*+|#+\s*'), '').trim();
      }
    }
    return 'Recette';
  }

  // Comptabiliser les calories et macronutriments d'une recette
  Future<void> _countRecipeNutrition(List<RecipeData> recipes) async {
    if (recipes.isEmpty) return;
    
    // Calculer les valeurs nutritionnelles pour toutes les recettes
    NutritionData totalNutrition = const NutritionData();
    List<String> recipeTitles = [];
    
    for (final recipe in recipes) {
      recipeTitles.add(recipe.info.titre);
      
      // Convertir les ingrédients de la recette en ParsedIngredient
      final parsedIngredients = <ParsedIngredient>[];
      for (final item in recipe.allIngredients) {
        // Parser la quantité
        double quantity = 1.0;
        String unit = 'unité';
        
        try {
          final quantityMatch = RegExp(r'^(\d+(?:[.,]\d+)?)').firstMatch(item.quantite);
          if (quantityMatch != null) {
            quantity = double.parse(quantityMatch.group(1)!.replaceAll(',', '.'));
          }
        } catch (e) {
          // Si le parsing échoue, garder 1.0
        }

        parsedIngredients.add(ParsedIngredient(
          name: item.nom,
          quantity: quantity,
          unit: unit,
        ));
      }
      
      // Calculer les valeurs nutritionnelles
      final nutrition = _calculateRecipeNutritionFromIngredients(parsedIngredients);
      totalNutrition = totalNutrition + nutrition;
    }
    
    // Afficher les résultats dans un dialogue
    if (!mounted) return;
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.calculate, color: Colors.orange),
            const SizedBox(width: 8),
            const Text('Valeurs Nutritionnelles'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (recipeTitles.length == 1)
                Text(
                  'Recette: ${recipeTitles[0]}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                )
              else
                Text(
                  '${recipeTitles.length} recettes sélectionnées',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              const SizedBox(height: 16),
              _buildNutritionRow('Calories', '${totalNutrition.calories.round()}', 'kcal', Colors.orange),
              const SizedBox(height: 8),
              _buildNutritionRow('Protéines', '${totalNutrition.proteins.toStringAsFixed(1)}', 'g', Colors.red),
              const SizedBox(height: 8),
              _buildNutritionRow('Glucides', '${totalNutrition.carbs.toStringAsFixed(1)}', 'g', Colors.brown),
              const SizedBox(height: 8),
              _buildNutritionRow('Lipides', '${totalNutrition.fats.toStringAsFixed(1)}', 'g', Colors.yellow.shade700),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  /// Déduit les ingrédients d'une recette de l'inventaire
  Future<void> _deductRecipeIngredients(List<RecipeData> recipes) async {
    if (recipes.isEmpty) return;

    // Pour l'instant, on gère une seule recette à la fois
    final recipe = recipes.first;
    
    // Parser le nombre de portions de la recette
    int recipePortions = 4; // Par défaut
    final portionsMatch = RegExp(r'(\d+)').firstMatch(recipe.info.portions);
    if (portionsMatch != null) {
      recipePortions = int.tryParse(portionsMatch.group(1) ?? '4') ?? 4;
    }

    // 🎯 LOGIQUE MAGIQUE : Pré-remplir avec le nombre de personnes choisi pour la génération
    final defaultPortions = _numberOfPeople;

    // Demander le nombre de portions utilisées
    if (!mounted) return;
    
    final portionsController = TextEditingController(text: defaultPortions.toString());
    final portionsUsed = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.restaurant_menu, color: Colors.blue),
            const SizedBox(width: 8),
            Expanded(
              child: Text('Déduire les ingrédients - ${recipe.info.titre}'),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Cette recette est pour $recipePortions portions.',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: portionsController,
              decoration: const InputDecoration(
                labelText: 'Nombre de portions faites',
                hintText: 'Ex: 2',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 8),
            Text(
              'Les ingrédients seront déduits proportionnellement.',
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              final portions = int.tryParse(portionsController.text.trim()) ?? defaultPortions;
              Navigator.of(context).pop(portions);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
            ),
            child: const Text('Déduire de l\'inventaire'),
          ),
        ],
      ),
    );

    if (portionsUsed == null || !mounted) return;

    // Afficher un indicateur de chargement
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(),
      ),
    );

    try {
      // 🎯 LOGIQUE MAGIQUE : Effectuer la déduction avec le service
      final result = await RecipeDeductionService.deductRecipeIngredients(
        recipe: recipe,
        portionsCooked: portionsUsed,
      );

      if (!mounted) return;
      Navigator.of(context).pop(); // Fermer l'indicateur de chargement

      // Enregistrer dans l'historique
      final recipePortionsParsed = recipePortions; // On utilise déjà le nombre de portions parsé
      final lastDeductions = RecipeDeductionService.getLastDeductions() ?? [];
      await RecipeDeductionService.addToHistory(
        RecipeDeductionHistory(
          date: DateTime.now(),
          recipeTitle: recipe.info.titre,
          portionsUsed: portionsUsed,
          portionsRecipe: recipePortionsParsed,
          ingredientsDeducted: lastDeductions,
        ),
      );

      // 🎯 LOGIQUE MAGIQUE : Afficher le résultat de la déduction
      if (!mounted) return;
      
      // Construire le message de succès depuis les logs
      String successMessage = '';
      if (result.logs.isNotEmpty) {
        successMessage = 'Succès : ${result.logs.join(', ')} retiré${result.logs.length > 1 ? 's' : ''} de l\'inventaire !';
      }
      
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Row(
            children: [
              Icon(
                result.success ? Icons.check_circle : Icons.warning,
                color: result.success ? Colors.green : Colors.orange,
              ),
              const SizedBox(width: 8),
              Text(result.success ? 'Déduction réussie !' : 'Déduction terminée'),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Message de succès principal
                if (successMessage.isNotEmpty) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.green.withOpacity(0.3)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.check_circle, color: Colors.green, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            successMessage,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: Colors.green,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                if (result.logs.isNotEmpty) ...[
                  const Text(
                    'Détails des ingrédients déduits :',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  ...result.logs.map((log) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.check_circle,
                              size: 16,
                              color: Colors.green,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                log,
                                style: const TextStyle(
                                  color: Colors.black87,
                                ),
                              ),
                            ),
                          ],
                        ),
                      )),
                ],
                if (result.warnings.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Text(
                    'Avertissements :',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.orange,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...result.warnings.map((warning) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.info_outline,
                              size: 16,
                              color: Colors.orange,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                warning,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                      )),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context).pop(); // Fermer l'indicateur de chargement
      
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.error, color: Colors.red),
              SizedBox(width: 8),
              Text('Erreur'),
            ],
          ),
          content: Text('Une erreur est survenue lors de la déduction: $e'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    }
  }
  
  Widget _buildNutritionRow(String label, String value, String unit, Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 16),
        ),
        Row(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              unit,
              style: const TextStyle(fontSize: 14),
            ),
          ],
        ),
      ],
    );
  }

  // Calculer les valeurs nutritionnelles à partir des ingrédients parsés
  NutritionData _calculateRecipeNutritionFromIngredients(List<ParsedIngredient> ingredients) {
    NutritionData totalNutrition = const NutritionData();

    for (final ingredient in ingredients) {
      final foodItem = NutritionDatabase.findFood(ingredient.name);
      
      if (foodItem != null) {
        // Convertir la quantité en grammes
        double quantityInGrams = ingredient.quantity;
        
        if (ingredient.unit.toLowerCase().contains('kg')) {
          quantityInGrams = ingredient.quantity * 1000;
        } else if (ingredient.unit.toLowerCase().contains('g')) {
          quantityInGrams = ingredient.quantity;
        } else if (ingredient.unit.toLowerCase().contains('ml') || 
                   ingredient.unit.toLowerCase().contains('l')) {
          quantityInGrams = ingredient.quantity;
        } else {
          // Estimation pour les unités comme "pièce", "tasse", etc.
          quantityInGrams = ingredient.quantity * 100;
        }

        final nutrition = NutritionDatabase.calculateNutritionForQuantity(
          foodItem,
          quantityInGrams,
        );
        
        totalNutrition = totalNutrition + nutrition;
      }
    }

    return totalNutrition;
  }

  // Dialogue pour sélectionner le type de repas lors de l'acceptation
  Future<String?> _showMealTypeDialogForAccept() async {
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
        content: const Text('Pour quel repas souhaitez-vous enregistrer cette recette ?'),
        actions: [
          ...mealTypes.map((meal) => ListTile(
            leading: Icon(meal['icon'] as IconData),
            title: Text(
              (meal['name'] as String).substring(0, 1).toUpperCase() +
              (meal['name'] as String).substring(1),
            ),
            onTap: () => Navigator.of(context).pop(meal['name'] as String),
          )),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Annuler (déduire seulement)'),
          ),
        ],
      ),
    );
  }

  void _showStockOutDialog(List<ParsedIngredient> missing) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Rupture de stock'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                    'Certains ingrédients ne sont plus disponibles dans vos inventaires :'),
                const SizedBox(height: 12),
                ...missing.map(
                  (ingredient) => Padding(
                    padding: const EdgeInsets.only(bottom: 6), // baseUnit/φ² ≈ 6.18
                    child: Text(
                      '• ${ingredient.name} (${ingredient.quantity} ${ingredient.unit})',
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  // ════════════════════════════════════════════════════════════
  // DÉTECTION DES INGRÉDIENTS MANQUANTS POUR MODE LIBRE
  // ════════════════════════════════════════════════════════════

  bool _isWater(String ingredientName) {
    final normalized = ingredientName.toLowerCase().trim();
    return normalized == 'eau' || 
           normalized == 'water' ||
           normalized.contains('eau') ||
           normalized.contains('water');
  }

  /// Compte le nombre d'ingrédients solides dans une liste d'ingrédients
  int _countSolidIngredients(List<String> ingredients) {
    final solidIngredients = [
      'poulet', 'boeuf', 'bœuf', 'porc', 'agneau', 'veau', 'viande',
      'poisson', 'saumon', 'thon', 'cabillaud', 'crevette', 'moule',
      'œuf', 'oeuf', 'œufs', 'oeufs',
      'tofu', 'tempeh', 'seitan',
      'lentille', 'haricot', 'pois chiche', 'légumineuse',
      'riz', 'pâtes', 'pomme de terre', 'pommes de terre', 'pain', 'quinoa', 'couscous',
      'tomate', 'courgette', 'carotte', 'épinard', 'brocoli', 'chou', 'poivron',
      'oignon', 'légume', 'légumes',
      'fromage', 'yaourt', 'lait',
      'fruit', 'fruits',
    ];
    
    final spicesAndHerbs = [
      'gingembre', 'ail', 'basilic', 'paprika', 'cumin', 'curry', 'coriandre', 'persil',
      'thym', 'romarin', 'origan', 'cannelle', 'muscade', 'clou de girofle',
      'poudre de', 'épice', 'épices', 'herbe', 'herbes', 'herbes séchées',
      'sel', 'poivre', 'sucre', 'vinaigre', 'huile',
      'piment', 'piment fort', 'chili', 'curcuma', 'cardamome',
      'feuille de laurier', 'laurier', 'feuilles de laurier',
      'assaisonnement', 'assaisonnements', 'mélange d\'épices',
      'bouquet garni', 'estragon', 'cerfeuil', 'ciboulette', 'aneth',
      'fenouil', 'sauge', 'marjolaine', 'sarriette', 'livèche',
    ];
    
    int count = 0;
    for (final ingredient in ingredients) {
      final name = ingredient.toLowerCase();
      
      // Ignorer l'eau
      if (_isWater(name)) continue;
      
      // Ignorer les épices
      bool isSpice = false;
      for (final spice in spicesAndHerbs) {
        if (name.contains(spice) || spice.contains(name)) {
          isSpice = true;
          break;
        }
      }
      if (isSpice) continue;
      
      // Vérifier si c'est un ingrédient solide
      for (final solid in solidIngredients) {
        if (name.contains(solid) || solid.contains(name)) {
          count++;
          break;
        }
      }
    }
    
    return count;
  }

  /// Valide les recettes pour éviter les recettes inappropriées (infusions, boissons, etc.)
  List<RecipeData> _validateRecipes(List<RecipeData> recipes) {
    final mealType = _getDisplayedMealType().toLowerCase();
    final isMealType = mealType != 'boisson' && mealType != 'boissons';
    
    if (!isMealType) {
      // Pour les boissons, on accepte tout
      return recipes;
    }
    
    final validRecipes = <RecipeData>[];
    
    for (final recipe in recipes) {
      // Vérifier si c'est une recette inappropriée (infusion, thé, décoction, etc.)
      final titleLower = recipe.titre.toLowerCase();
      final isInvalidRecipe = 
          titleLower.contains('infusion') ||
          titleLower.contains('décoction') ||
          titleLower.contains('thé aux') ||
          titleLower.contains('eau aromatisée') ||
          titleLower.contains('eau chaude') ||
          titleLower.contains('boisson') ||
          (titleLower.contains('thé') && !titleLower.contains('théière')) ||
          titleLower.contains('tisane');
      
      if (isInvalidRecipe) {
        debugPrint('⚠️ Recette inappropriée détectée et rejetée: ${recipe.titre}');
        continue;
      }
      
      // Vérifier la cohérence du type de repas
      final recipeCategorieLower = recipe.info.categorie.toLowerCase();
      if ((recipeCategorieLower.contains('dessert') || titleLower.contains('confit')) && 
          mealType.contains('souper')) {
        debugPrint('⚠️ Dessert présenté comme souper détecté et rejeté: ${recipe.titre}');
        continue;
      }
      
      // Liste des ingrédients solides valides (protéines, légumes, féculents)
      // IMPORTANT : Les épices/herbes/condiments ne sont PAS des ingrédients principaux solides
      final solidIngredients = [
        'poulet', 'boeuf', 'bœuf', 'porc', 'agneau', 'veau', 'viande',
        'poisson', 'saumon', 'thon', 'cabillaud', 'crevette', 'moule',
        'œuf', 'oeuf', 'œufs', 'oeufs',
        'tofu', 'tempeh', 'seitan',
        'lentille', 'haricot', 'pois chiche', 'légumineuse',
        'riz', 'pâtes', 'pomme de terre', 'pommes de terre', 'pain', 'quinoa', 'couscous',
        'tomate', 'courgette', 'carotte', 'épinard', 'brocoli', 'chou', 'poivron',
        'oignon', 'légume', 'légumes',
        'fromage', 'yaourt', 'lait',
        'fruit', 'fruits',
      ];
      
      // Liste des épices/herbes/condiments qui NE SONT PAS des ingrédients principaux solides
      final spicesAndHerbs = [
        'gingembre', 'ail', 'ail en poudre', 'ail en paillettes', 'ail séché',
        'basilic', 'paprika', 'cumin', 'curry', 'coriandre', 'persil',
        'thym', 'romarin', 'origan', 'cannelle', 'muscade', 'clou de girofle',
        'poudre de', 'épice', 'épices', 'herbe', 'herbes', 'herbes séchées',
        'sel', 'poivre', 'sucre', 'vinaigre', 'huile',
        'piment', 'piment fort', 'chili', 'curcuma', 'cardamome',
        'feuille de laurier', 'laurier', 'feuilles de laurier',
        'assaisonnement', 'assaisonnements', 'mélange d\'épices',
        'bouquet garni', 'estragon', 'cerfeuil', 'ciboulette', 'aneth',
        'fenouil', 'sauge', 'marjolaine', 'sarriette', 'livèche',
      ];
      
      // Vérifier si la recette a vraiment un ingrédient principal solide
      bool hasSolidIngredient = false;
      int waterCount = 0;
      int spiceCount = 0;
      bool hasOnlySpicesAsMain = false;
      
      for (final ing in recipe.allIngredients) {
        final name = ing.nom.toLowerCase();
        
        // Compter l'eau
        if (_isWater(name)) {
          waterCount++;
          continue;
        }
        
        // Vérifier si c'est une épice/herbe/condiment
        bool isSpice = false;
        for (final spice in spicesAndHerbs) {
          if (name.contains(spice) || spice.contains(name)) {
            isSpice = true;
            break;
          }
        }
        
        if (isSpice) {
          spiceCount++;
          continue;
        }
        
        // Vérifier si c'est un ingrédient solide valide
        for (final solid in solidIngredients) {
          if (name.contains(solid) || solid.contains(name)) {
            hasSolidIngredient = true;
            break;
          }
        }
      }
      
      // Si tous les ingrédients principaux sont des épices, c'est invalide
      if (hasOnlySpicesAsMain && !hasSolidIngredient) {
        debugPrint('⚠️ Recette avec seulement des épices comme ingrédients principaux détectée et rejetée: ${recipe.titre}');
        continue;
      }
      
      // Si la recette n'a que de l'eau + épices, c'est invalide
      // Vérifier aussi si c'est une "soupe" qui n'est que de l'eau avec des épices
      final isSoup = titleLower.contains('soupe') || titleLower.contains('bouillon');
      
      if (!hasSolidIngredient && waterCount > 0 && spiceCount > 0) {
        // Si c'est une soupe mais qu'il n'y a que de l'eau + épices, c'est invalide
        if (isSoup && recipe.allIngredients.length <= waterCount + spiceCount + 2) {
          debugPrint('⚠️ Soupe sans ingrédient solide (eau + épices seulement) détectée et rejetée: ${recipe.titre}');
          continue;
        }
        // Même si ce n'est pas une soupe, si on n'a que de l'eau + épices, c'est invalide
        if (recipe.allIngredients.length <= waterCount + spiceCount + 1) {
          debugPrint('⚠️ Recette sans ingrédient solide (eau + épices seulement) détectée et rejetée: ${recipe.titre}');
          continue;
        }
      }
      
      // Si pas d'ingrédient solide détecté
      if (!hasSolidIngredient && recipe.allIngredients.isNotEmpty) {
        // Vérifier si tous les ingrédients sont des épices/herbes
        final allSpices = recipe.allIngredients.every((ing) {
          final name = ing.nom.toLowerCase();
          if (_isWater(name)) return true; // L'eau compte comme "épice" dans ce contexte
          // Vérifier contre la liste complète des épices
          for (final spice in spicesAndHerbs) {
            if (name.contains(spice) || spice.contains(name)) {
              return true;
            }
          }
          return false;
        });
        
        if (allSpices) {
          debugPrint('⚠️ Recette sans ingrédient principal détectée et rejetée: ${recipe.titre}');
          continue;
        }
      }
      
      // VALIDATION 1: Minimum d'ingrédients solides (3-4 minimum)
      int solidIngredientCount = 0;
      for (final ing in recipe.allIngredients) {
        final name = ing.nom.toLowerCase();
        if (_isWater(name)) continue;
        bool isSpice = false;
        for (final spice in spicesAndHerbs) {
          if (name.contains(spice) || spice.contains(name)) {
            isSpice = true;
            break;
          }
        }
        if (!isSpice) {
          for (final solid in solidIngredients) {
            if (name.contains(solid) || solid.contains(name)) {
              solidIngredientCount++;
              break;
            }
          }
        }
      }
      
      if (solidIngredientCount < 3) {
        debugPrint('⚠️ Recette avec trop peu d\'ingrédients solides ($solidIngredientCount < 3) détectée et rejetée: ${recipe.titre}');
        continue;
      }
      
      // VALIDATION 2: Protéines obligatoires pour repas complets
      final mealTypeLower = mealType;
      final isFullMeal = mealTypeLower.contains('déjeuner') || 
                         mealTypeLower.contains('dîner') || 
                         mealTypeLower.contains('souper') ||
                         mealTypeLower.contains('diner');
      
      if (isFullMeal) {
        final proteinKeywords = [
          'poulet', 'boeuf', 'bœuf', 'porc', 'agneau', 'veau', 'viande',
          'poisson', 'saumon', 'thon', 'cabillaud', 'crevette', 'moule', 'fruits de mer',
          'œuf', 'oeuf', 'œufs', 'oeufs',
          'tofu', 'tempeh', 'seitan',
          'lentille', 'haricot', 'pois chiche', 'légumineuse', 'fève',
          'fromage', 'yaourt', 'lait', 'fromage blanc',
        ];
        
        bool hasProtein = false;
        for (final ing in recipe.allIngredients) {
          final name = ing.nom.toLowerCase();
          for (final protein in proteinKeywords) {
            if (name.contains(protein) || protein.contains(name)) {
              hasProtein = true;
              break;
            }
          }
          if (hasProtein) break;
        }
        
        if (!hasProtein) {
          debugPrint('⚠️ Recette pour repas complet sans protéine détectée et rejetée: ${recipe.titre}');
          continue;
        }
      }
      
      // VALIDATION 3: Recettes "juste servir" (instructions trop courtes/simples)
      if (recipe.instructions.length <= 2) {
        final instructionsText = recipe.instructions.join(' ').toLowerCase();
        final simplePatterns = [
          'sortir', 'déguster', 'servir', 'manger', 'consommer',
          'prendre', 'ouvrir', 'retirer', 'extraire',
        ];
        
        bool isTooSimple = true;
        for (final pattern in simplePatterns) {
          if (instructionsText.contains(pattern)) {
            // Vérifier s'il y a d'autres actions de cuisine
            final cookingActions = [
              'couper', 'hacher', 'émincer', 'éplucher', 'peler',
              'faire revenir', 'sauter', 'mijoter', 'cuire', 'bouillir',
              'mélanger', 'remuer', 'fouetter', 'battre',
              'ajouter', 'verser', 'incorporer', 'assaisonner',
            ];
            
            bool hasCookingAction = false;
            for (final action in cookingActions) {
              if (instructionsText.contains(action)) {
                hasCookingAction = true;
                break;
              }
            }
            
            if (hasCookingAction) {
              isTooSimple = false;
              break;
            }
          }
        }
        
        if (isTooSimple && instructionsText.length < 50) {
          debugPrint('⚠️ Recette "juste servir" (instructions trop simples) détectée et rejetée: ${recipe.titre}');
          continue;
        }
      }
      
      // VALIDATION 4: Calories minimales par type de repas
      // Réutiliser isFullMeal défini plus haut
      if (isFullMeal) {
        // Calories minimales par type de repas
        int minCalories = 300; // Minimum pour un repas complet
        
        if (mealTypeLower.contains('souper') || mealTypeLower.contains('dîner')) {
          minCalories = 300; // Souper/Dîner : minimum 300 kcal
        } else if (mealTypeLower.contains('déjeuner')) {
          minCalories = 250; // Déjeuner : minimum 250 kcal
        }
        
        // NOTE: caloriesParPortion n'existe plus dans la nouvelle structure
        // Cette validation est désactivée
      } else if (mealTypeLower.contains('petit-déjeuner') || mealTypeLower.contains('petit dejeuner')) {
        // Petit-déjeuner : minimum 150 kcal
        // NOTE: caloriesParPortion n'existe plus dans la nouvelle structure
        // Cette validation est désactivée
      }
      
      validRecipes.add(recipe);
    }
    
    // Si toutes les recettes ont été rejetées
    if (validRecipes.isEmpty && recipes.isNotEmpty) {
      debugPrint('⚠️ Toutes les recettes ont été rejetées');
      
      if (mounted) {
        setState(() {
          _hasInvalidRecipes = true;
        });
        
        // Proposer une régénération automatique si on n'a pas dépassé le maximum
        if (_regenerationAttempts < _maxAutoRegenerationAttempts) {
          _regenerationAttempts++;
          
          // Attendre un peu avant de régénérer pour que l'utilisateur voie le message
          Future.delayed(const Duration(seconds: 2), () {
            if (mounted && _regenerationAttempts <= _maxAutoRegenerationAttempts) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Régénération automatique (tentative $_regenerationAttempts/$_maxAutoRegenerationAttempts)...',
                  ),
                  backgroundColor: Colors.blue,
                  duration: const Duration(seconds: 2),
                ),
              );
              
              // Régénérer automatiquement
              _generateRecipe();
            }
          });
        } else {
          // Afficher un message d'aide avec suggestions
          _showHelpDialog();
        }
      }
      
      return recipes; // On garde quand même pour que l'utilisateur voie le problème
    }
    
    // Si on a des recettes valides, réinitialiser le compteur
    if (mounted && validRecipes.isNotEmpty) {
      setState(() {
        _regenerationAttempts = 0;
        _hasInvalidRecipes = false;
      });
    }
    
    return validRecipes;
  }

  /// Affiche le dialogue de feedback pour une recette
  Future<void> _showFeedbackDialog(BuildContext context, RecipeData recipe, int index) async {
    String? selectedReason;
    final TextEditingController noteController = TextEditingController();
    
    final reasons = [
      'Pas d\'ingrédient principal solide',
      'Recette inappropriée pour ce type de repas',
      'Recette trop simple (juste de l\'eau + épices)',
      'Ingrédients manquants dans mon inventaire',
      'Ne correspond pas à mes préférences',
      'Autre raison',
    ];

    final result = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Feedback sur la recette'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pourquoi cette recette ne vous convient pas ?',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ...reasons.map((reason) {
                      return RadioListTile<String>(
                        title: Text(reason),
                        value: reason,
                        groupValue: selectedReason,
                        onChanged: (value) {
                          setState(() {
                            selectedReason = value;
                          });
                        },
                        contentPadding: EdgeInsets.zero,
                      );
                    }),
                    if (selectedReason == 'Autre raison') ...[
                      const SizedBox(height: 16),
                      TextField(
                        controller: noteController,
                        decoration: const InputDecoration(
                          labelText: 'Précisez votre raison',
                          hintText: 'Décrivez pourquoi cette recette ne convient pas...',
                          border: OutlineInputBorder(),
                        ),
                        maxLines: 3,
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: const Text('Annuler'),
                ),
                ElevatedButton(
                  onPressed: selectedReason != null
                      ? () => Navigator.of(dialogContext).pop(true)
                      : null,
                  child: const Text('Envoyer le feedback'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result == true && selectedReason != null) {
      // Enregistrer le feedback
      final ingredients = recipe.allIngredients.map((item) => item.nom).toList();
      await RecipeFeedbackManager.learnRejection(
        recipeTitle: recipe.info.titre,
        reason: selectedReason!,
        ingredients: ingredients,
        mealType: recipe.info.categorie.isNotEmpty ? recipe.info.categorie : 'Recette',
        additionalNote: noteController.text.isNotEmpty ? noteController.text : null,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Merci pour votre feedback ! L\'application apprendra de cette information.'),
            backgroundColor: Theme.of(context).colorScheme.primary,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  /// Affiche un dialogue d'aide avec des suggestions si trop d'erreurs
  Future<void> _showHelpDialog() async {
    if (!mounted) return;
    
    await showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.help_outline, color: Colors.green),
              SizedBox(width: 8),
              Text('Aide - Recettes invalides'),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Les recettes générées ne sont pas appropriées. Voici des suggestions :',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 16),
                _buildHelpSuggestion(
                  icon: Icons.inventory_2,
                  title: 'Vérifiez votre inventaire',
                  description: 'Assurez-vous d\'avoir suffisamment d\'ingrédients variés (protéines, légumes, féculents).',
                ),
                const SizedBox(height: 12),
                _buildHelpSuggestion(
                  icon: Icons.tune,
                  title: 'Ajustez les paramètres',
                  description: 'Essayez le mode "Flexible" ou "Libre" pour plus de possibilités.',
                ),
                const SizedBox(height: 12),
                _buildHelpSuggestion(
                  icon: Icons.restart_alt,
                  title: 'Régénérez manuellement',
                  description: 'Cliquez sur "Régénérer" pour essayer à nouveau avec les mêmes paramètres.',
                ),
                const SizedBox(height: 12),
                _buildHelpSuggestion(
                  icon: Icons.feedback,
                  title: 'Donnez votre avis',
                  description: 'Utilisez le bouton de feedback (⚠️) sur chaque recette pour aider l\'IA à apprendre.',
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Fermer'),
            ),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                _regenerationAttempts = 0; // Réinitialiser pour permettre une nouvelle tentative
                _generateRecipe();
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Régénérer'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildHelpSuggestion({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Formate une recette en texte pour le partage
  String _formatRecipeForSharing(RecipeData recipe) {
    final buffer = StringBuffer();
    
    // Titre
    buffer.writeln('📋 ${recipe.info.titre}');
    buffer.writeln();
    
    // Métadonnées
    if (recipe.info.categorie.isNotEmpty) {
      buffer.writeln('🍽️ Catégorie : ${recipe.info.categorie}');
    }
    if (recipe.info.tempsPrep.isNotEmpty || recipe.info.tempsCuisson.isNotEmpty) {
      buffer.writeln('⏱️ Temps : ${recipe.info.tempsPrep} (préparation) + ${recipe.info.tempsCuisson} (cuisson)');
    }
    if (recipe.info.portions.isNotEmpty) {
      buffer.writeln('👥 Portions : ${recipe.info.portions}');
    }
    buffer.writeln();
    
    // Ingrédients avec sections
    if (recipe.ingredientsSections.isNotEmpty) {
      buffer.writeln('📝 Ingrédients :');
      for (final section in recipe.ingredientsSections) {
        if (section.titreSection.isNotEmpty) {
          buffer.writeln('\n${section.titreSection} :');
        }
        for (final item in section.items) {
          final buyBadge = !item.enInventaire ? ' [À acheter]' : '';
          buffer.writeln('• ${item.nom} : ${item.quantite}$buyBadge');
        }
      }
      buffer.writeln();
    }
    
    // Instructions
    if (recipe.instructions.isNotEmpty) {
      buffer.writeln('👨‍🍳 Instructions :');
      for (int i = 0; i < recipe.instructions.length; i++) {
        buffer.writeln('${i + 1}. ${recipe.instructions[i]}');
      }
      buffer.writeln();
    }
    
    // Footer
    buffer.writeln('---');
    buffer.writeln('Généré par Alimenia 🍳');
    
    final result = buffer.toString();
    // Vérification de sécurité
    if (result.trim().isEmpty || result.trim() == recipe.info.titre) {
      debugPrint('⚠️ ATTENTION: Le texte formaté est vide ou ne contient que le titre !');
      debugPrint('Recette: ${recipe.info.titre}');
      debugPrint('Sections d\'ingrédients: ${recipe.ingredientsSections.length}');
      debugPrint('Instructions: ${recipe.instructions.length}');
    }
    
    return result;
  }

  /// Télécharge une image depuis une URL et la sauvegarde temporairement
  Future<XFile?> _downloadImageToCache(String imageUrl) async {
    try {
      final response = await http.get(Uri.parse(imageUrl));
      if (response.statusCode == 200) {
        final tempDir = await getTemporaryDirectory();
        final fileName = 'recipe_${DateTime.now().millisecondsSinceEpoch}.jpg';
        final filePath = path.join(tempDir.path, fileName);
        final file = File(filePath);
        await file.writeAsBytes(response.bodyBytes);
        return XFile(filePath);
      }
    } catch (e) {
      debugPrint('Erreur téléchargement image: $e');
    }
    return null;
  }

  /// Partage une seule recette spécifique
  Future<void> _shareSingleRecipe(RecipeData recipe) async {
    try {
      // Formater le texte
      final shareText = _formatRecipeForSharing(recipe);
      
      // Vérification de sécurité
      if (shareText.trim().isEmpty) {
        debugPrint('⚠️ ERREUR: Le texte à partager est vide !');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Erreur: Impossible de formater la recette pour le partage'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }
      
      // Créer un fichier texte temporaire
      final tempDir = await getTemporaryDirectory();
      final fileName = 'recette_${DateTime.now().millisecondsSinceEpoch}.txt';
      final filePath = path.join(tempDir.path, fileName);
      final textFile = File(filePath);
      await textFile.writeAsString(shareText, encoding: utf8);
      final textXFile = XFile(filePath);

      // Gérer l'image si disponible
      XFile? imageFile;
      if (_imageUrl != null && _imageUrl!.isNotEmpty && _numberOfRecipes == 1) {
        imageFile = await _downloadImageToCache(_imageUrl!);
      }

      // Partager
      try {
        if (imageFile != null) {
          await Share.shareXFiles(
            [textXFile, imageFile],
            text: shareText,
            subject: 'Recette : ${recipe.titre}',
          );
        } else {
          await Share.shareXFiles(
            [textXFile],
            text: shareText,
            subject: 'Recette : ${recipe.titre}',
          );
        }
      } catch (e) {
        debugPrint('❌ Erreur lors du partage: $e');
        await Share.share(
          shareText,
          subject: 'Recette : ${recipe.titre}',
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Recette partagée !'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      debugPrint('Erreur partage recette: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors du partage: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Partage une ou plusieurs recettes
  Future<void> _shareRecipes() async {
    if (_parsedRecipes == null || _parsedRecipes!.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Aucune recette à partager'),
            backgroundColor: Colors.green,
          ),
        );
      }
      return;
    }

    try {
      // Déterminer quelles recettes partager
      List<RecipeData> recipesToShare;
      if (_numberOfRecipes > 1 && _selectedRecipeIndices.isNotEmpty) {
        recipesToShare = _selectedRecipeIndices
            .map((index) => _parsedRecipes![index])
            .toList();
      } else {
        recipesToShare = _parsedRecipes!;
      }

      if (recipesToShare.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Veuillez sélectionner au moins une recette'),
              backgroundColor: Colors.green,
            ),
          );
        }
        return;
      }

      // Formater le texte
      final buffer = StringBuffer();
      for (int i = 0; i < recipesToShare.length; i++) {
        if (i > 0) {
          buffer.writeln('\n${'=' * 50}\n');
        }
        buffer.write(_formatRecipeForSharing(recipesToShare[i]));
      }

      final shareText = buffer.toString();
      
      // Vérification de sécurité
      if (shareText.trim().isEmpty) {
        debugPrint('⚠️ ERREUR: Le texte à partager est vide !');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Erreur: Impossible de formater la recette pour le partage'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }
      
      // Debug: vérifier le contenu (premiers 300 caractères)
      debugPrint('📤 Texte à partager (${shareText.length} caractères)');
      debugPrint('Début: ${shareText.substring(0, shareText.length > 300 ? 300 : shareText.length)}...');

      // Créer un fichier texte temporaire pour garantir que tout le contenu est partagé
      // (sur certaines plateformes comme Windows, Share.share() peut tronquer le texte)
      final tempDir = await getTemporaryDirectory();
      final fileName = 'recette_${DateTime.now().millisecondsSinceEpoch}.txt';
      final filePath = path.join(tempDir.path, fileName);
      final textFile = File(filePath);
      await textFile.writeAsString(shareText, encoding: utf8);
      final textXFile = XFile(filePath);

      // Gérer l'image si disponible (seulement pour 1 recette)
      XFile? imageFile;
      if (recipesToShare.length == 1 && _imageUrl != null && _imageUrl!.isNotEmpty) {
        // Télécharger l'image
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Téléchargement de l\'image...'),
              duration: Duration(seconds: 1),
            ),
          );
        }
        imageFile = await _downloadImageToCache(_imageUrl!);
      }

      // Partager
      // On utilise un fichier texte pour garantir que tout le contenu est partagé
      try {
        if (imageFile != null) {
          // Partager fichier texte + image
          await Share.shareXFiles(
            [textXFile, imageFile],
            text: shareText, // Le texte est aussi passé pour les apps qui le supportent
            subject: recipesToShare.length == 1 
                ? 'Recette : ${recipesToShare.first.titre}'
                : '${recipesToShare.length} recettes d\'Alimenia',
          );
        } else {
          // Partager le fichier texte (plus fiable que Share.share() sur certaines plateformes)
          await Share.shareXFiles(
            [textXFile],
            text: shareText, // Le texte est aussi passé pour les apps qui le supportent
            subject: recipesToShare.length == 1 
                ? 'Recette : ${recipesToShare.first.titre}'
                : '${recipesToShare.length} recettes d\'Alimenia',
          );
        }
      } catch (e) {
        debugPrint('❌ Erreur lors du partage avec fichier: $e');
        // En cas d'erreur, essayer de partager directement le texte
        try {
          await Share.share(
            shareText,
            subject: recipesToShare.length == 1 
                ? 'Recette : ${recipesToShare.first.titre}'
                : '${recipesToShare.length} recettes d\'Alimenia',
          );
        } catch (e2) {
          debugPrint('❌ Erreur partage texte direct: $e2');
          rethrow;
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${recipesToShare.length} recette(s) partagée(s) !'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      debugPrint('Erreur partage recette: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors du partage: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Normalise un nom d'ingrédient pour la comparaison
  String _normalizeIngredientName(String name) {
    return name
        .toLowerCase()
        .replaceAll(RegExp(r'[àâä]'), 'a')
        .replaceAll(RegExp(r'[éèêë]'), 'e')
        .replaceAll(RegExp(r'[îï]'), 'i')
        .replaceAll(RegExp(r'[ôö]'), 'o')
        .replaceAll(RegExp(r'[ùûü]'), 'u')
        .replaceAll(RegExp(r'[ç]'), 'c')
        .replaceAll(RegExp(r's$'), '')
        .trim();
  }

  /// Vérifie si deux noms d'ingrédients correspondent
  bool _ingredientNamesMatch(String storedName, String usedName) {
    String normalizedStored = _normalizeIngredientName(storedName);
    String normalizedUsed = _normalizeIngredientName(usedName);

    if (normalizedStored == normalizedUsed) return true;

    // Correspondance partielle pour mots longs
    if (normalizedStored.length >= 4 && normalizedUsed.length >= 4) {
      if (normalizedStored.contains(normalizedUsed) ||
          normalizedUsed.contains(normalizedStored)) {
        return true;
      }
    }

    // Correspondance par mots
    List<String> storedWords = normalizedStored.split(' ');
    List<String> usedWords = normalizedUsed.split(' ');

    for (String word in storedWords) {
      if (word.length >= 4 &&
          usedWords.any((w) => w.contains(word) || word.contains(w))) {
        return true;
      }
    }

    return false;
  }

  /// Détecte les ingrédients manquants dans la recette générée
  List<ParsedIngredient> _getMissingIngredients(String recipeText) {
    if (_ingredientMode != IngredientMode.free && 
        _ingredientMode != IngredientMode.flexible) {
      return [];
    }

    // Si plusieurs recettes, ne vérifier que les recettes sélectionnées
    String textToCheck = recipeText;
    if (_numberOfRecipes > 1 && _selectedRecipeIndices.isNotEmpty) {
      final allRecipes = recipeText.split('--- RECETTE SUIVANTE ---');
      final selectedRecipes = _selectedRecipeIndices
          .map((index) => allRecipes[index].trim())
          .where((recipe) => recipe.isNotEmpty)
          .toList();
      textToCheck = selectedRecipes.join('--- RECETTE SUIVANTE ---');
    }

    final parsedIngredients = RecipeParser.extractFromRecipeText(textToCheck);
    if (parsedIngredients.isEmpty) {
      return [];
    }

    final List<ParsedIngredient> missing = [];

    for (final ingredient in parsedIngredients) {
      bool found = false;

      // Vérifier dans l'inventaire
      for (final inventoryItem in _allInventoryIngredients) {
        if (_ingredientNamesMatch(inventoryItem, ingredient.name)) {
          found = true;
          break;
        }
      }

      // Vérifier aussi dans les ingrédients communs selon le mode
      if (!found) {
        List<String> commonIngredients = [];

        if (_ingredientMode == IngredientMode.flexible) {
          // Mode flexible : inventaire + ingrédients de base courants
          final excludeDairy = [DietId.VEGAN].contains(_loadedDietId);
          final excludeGlutenFromCommon =
              [DietId.GLUTEN_FREE].contains(_loadedDietId);

          commonIngredients = excludeDairy
              ? CommonPantryItems.allNonDairy
              : CommonPantryItems.allWithDairy;

          if (excludeGlutenFromCommon) {
            commonIngredients.removeWhere((item) =>
                item.toLowerCase().contains('farine') ||
                item.toLowerCase().contains('blé'));
          }
        } else if (_ingredientMode == IngredientMode.free) {
          // Mode libre : inventaire + ingrédients de base + suggestions IA
          commonIngredients = [
            ...CommonPantryItems.allWithDairy,
            'tofu',
            'tempeh',
            'champignon',
            'courgette',
            'aubergine',
            'poivron',
            'épinard',
            'brocoli',
            'carotte',
            'gingembre',
            'coriandre fraîche',
            'persil frais',
            'noix',
            'amande',
            'pâtes',
            'riz basmati',
            'quinoa',
            'fromage feta',
            'mozzarella',
            'yaourt grec',
            'pois chiche',
            'lentille corail',
            'haricot noir',
            'tomate cerise',
            'avocat',
            'concombre',
            'lime',
            'pain',
          ];
        }

        for (final commonItem in commonIngredients) {
          if (_ingredientNamesMatch(commonItem, ingredient.name)) {
            found = true;
            break;
          }
        }
      }

      if (!found) {
        // Filtrer l'eau - elle est toujours disponible au robinet
        final normalizedName = ingredient.name.toLowerCase().trim();
        if (normalizedName != 'eau' && 
            normalizedName != 'water' &&
            !normalizedName.contains('eau') &&
            !normalizedName.contains('water')) {
          missing.add(ingredient);
        }
      }
    }

    return missing;
  }

  /// Extrait les ingrédients à acheter des recettes parsées (filtre l'eau)
  List<ParsedIngredient> _getIngredientsToBuyFromParsedRecipes() {
    if (_parsedRecipes == null || _parsedRecipes!.isEmpty) {
      return [];
    }

    // En mode strict, aucun ingrédient à acheter
    if (_ingredientMode == IngredientMode.strict) {
      return [];
    }

    final List<ParsedIngredient> ingredientsToBuy = [];

    // Obtenir les recettes sélectionnées
    List<RecipeData> selectedRecipes;
    if (_numberOfRecipes > 1 && _selectedRecipeIndices.isNotEmpty) {
      selectedRecipes = _selectedRecipeIndices
          .map((index) => _parsedRecipes![index])
          .toList();
    } else {
      selectedRecipes = _parsedRecipes!;
    }

    for (final recipe in selectedRecipes) {
      for (final ingredient in recipe.allIngredients) {
        // Ne pas inclure les ingrédients déjà dans l'inventaire
        if (!ingredient.enInventaire) {
          // Filtrer l'eau - elle est toujours disponible au robinet
          final normalizedName = ingredient.nom.toLowerCase().trim();
          if (normalizedName != 'eau' && 
              normalizedName != 'water' &&
              !normalizedName.contains('eau') &&
              !normalizedName.contains('water')) {
            
            // Vérifier si l'ingrédient n'est pas déjà dans la liste
            final existingIndex = ingredientsToBuy.indexWhere(
              (ing) => _ingredientNamesMatch(ing.name, ingredient.nom),
            );

            if (existingIndex == -1) {
              // Parser la quantité
              double quantity = 1.0;
              String unit = 'unité';
              
              try {
                // Essayer de parser la quantité (peut être "2 poitrines", "1 c.à.s", etc.)
                final quantityMatch = RegExp(r'^(\d+(?:[.,]\d+)?)').firstMatch(ingredient.quantite);
                if (quantityMatch != null) {
                  quantity = double.parse(quantityMatch.group(1)!.replaceAll(',', '.'));
                }
              } catch (e) {
                // Si le parsing échoue, garder 1.0
              }

              ingredientsToBuy.add(ParsedIngredient(
                name: ingredient.nom,
                quantity: quantity,
                unit: unit,
              ));
            }
          }
        }
      }
    }

    return ingredientsToBuy;
  }

  /// Ancienne méthode - conservée pour référence mais non utilisée
  Widget _buildOldTextDisplay(ColorScheme colorScheme) {
    if (_generatedRecipe == null) return const SizedBox.shrink();
    
    final recipes = _generatedRecipe!.split('--- RECETTE SUIVANTE ---');
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // En-tête avec sélection
        Row(
          children: [
            Text(
              'Sélectionnez les recettes souhaitées :',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
            ),
            const Spacer(),
            if (_selectedRecipeIndices.length < recipes.length)
              TextButton(
                onPressed: () {
                  setState(() {
                    _selectedRecipeIndices = Set.from(List.generate(recipes.length, (i) => i));
                  });
                },
                child: const Text('Tout sélectionner'),
              ),
            if (_selectedRecipeIndices.isNotEmpty)
              TextButton(
                onPressed: () {
                  setState(() {
                    _selectedRecipeIndices.clear();
                  });
                },
                child: const Text('Tout désélectionner'),
              ),
          ],
        ),
        const SizedBox(height: 12),
        // Liste des recettes avec cases à cocher
        ...recipes.asMap().entries.map((entry) {
          final index = entry.key;
          final recipe = entry.value.trim();
          final isSelected = _selectedRecipeIndices.contains(index);
          
          // Extraire le titre de la recette
          final titleMatch = RegExp(r'\*\*(.+?)\*\*').firstMatch(recipe);
          final recipeTitle = titleMatch?.group(1) ?? 'Recette ${index + 1}';
          
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            elevation: isSelected ? 4 : 1,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                color: isSelected 
                    ? colorScheme.primary 
                    : colorScheme.outline.withOpacity(0.3),
                width: isSelected ? 2 : 1,
              ),
            ),
            child: InkWell(
              onTap: () {
                setState(() {
                  if (_selectedRecipeIndices.contains(index)) {
                    _selectedRecipeIndices.remove(index);
                  } else {
                    _selectedRecipeIndices.add(index);
                  }
                });
              },
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Checkbox(
                      value: isSelected,
                      onChanged: (value) {
                        setState(() {
                          if (value == true) {
                            _selectedRecipeIndices.add(index);
                          } else {
                            _selectedRecipeIndices.remove(index);
                          }
                        });
                      },
                      activeColor: colorScheme.primary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            recipeTitle,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: isSelected 
                                  ? colorScheme.primary 
                                  : colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: colorScheme.surfaceVariant.withOpacity(0.3),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: SelectableText(
                              recipe,
                              style: TextStyle(
                                fontSize: 14,
                                height: 1.6,
                                color: colorScheme.onSurface,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
        const SizedBox(height: 8),
        // Message informatif
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: colorScheme.primaryContainer.withOpacity(0.3),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: colorScheme.primary.withOpacity(0.3),
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.info_outline,
                color: colorScheme.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${_selectedRecipeIndices.length} recette${_selectedRecipeIndices.length > 1 ? 's' : ''} sélectionnée${_selectedRecipeIndices.length > 1 ? 's' : ''}. Les actions ci-dessous s\'appliqueront uniquement aux recettes sélectionnées.',
                  style: TextStyle(
                    fontSize: 13,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Construit la liste des recettes parsées (JSON) avec affichage structuré
  // DÉSACTIVÉ: Cette méthode utilise l'ancienne structure RecipeData
  // Utiliser _buildMultipleRecipesDisplay à la place
  @Deprecated('Utiliser _buildMultipleRecipesDisplay à la place')
  Widget _buildParsedRecipesList_DEPRECATED(ColorScheme colorScheme) {
    if (_parsedRecipes == null || _parsedRecipes!.isEmpty) {
      return const SizedBox.shrink();
    }
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // En-tête avec sélection
        Row(
          children: [
            Text(
              'Sélectionnez les recettes souhaitées :',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
            ),
            const Spacer(),
            if (_selectedRecipeIndices.length < _parsedRecipes!.length)
              TextButton(
                onPressed: () {
                  setState(() {
                    _selectedRecipeIndices = Set.from(List.generate(_parsedRecipes!.length, (i) => i));
                  });
                },
                child: const Text('Tout sélectionner'),
              ),
            if (_selectedRecipeIndices.isNotEmpty)
              TextButton(
                onPressed: () {
                  setState(() {
                    _selectedRecipeIndices.clear();
                  });
                },
                child: const Text('Tout désélectionner'),
              ),
          ],
        ),
        const SizedBox(height: 12),
        // Liste des recettes avec affichage structuré
        ..._parsedRecipes!.asMap().entries.map((entry) {
          final index = entry.key;
          final recipe = entry.value;
          final isSelected = _selectedRecipeIndices.contains(index);
          
          return Card(
            margin: const EdgeInsets.only(bottom: 16),
            elevation: isSelected ? 4 : 1,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: isSelected 
                    ? colorScheme.primary 
                    : colorScheme.outline.withOpacity(0.3),
                width: isSelected ? 2 : 1,
              ),
            ),
            child: InkWell(
              onTap: () {
                setState(() {
                  if (_selectedRecipeIndices.contains(index)) {
                    _selectedRecipeIndices.remove(index);
                  } else {
                    _selectedRecipeIndices.add(index);
                  }
                });
              },
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // En-tête avec checkbox et titre
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Checkbox(
                          value: isSelected,
                          onChanged: (value) {
                            setState(() {
                              if (value == true) {
                                _selectedRecipeIndices.add(index);
                              } else {
                                _selectedRecipeIndices.remove(index);
                              }
                            });
                          },
                          activeColor: colorScheme.primary,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Titre avec bouton de partage
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      recipe.info.titre,
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                        color: isSelected 
                                            ? colorScheme.primary 
                                            : colorScheme.onSurface,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.share, size: 20),
                                    onPressed: () => _shareSingleRecipe(recipe),
                                    tooltip: 'Partager cette recette',
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              // Métadonnées
                              Builder(
                                builder: (context) {
                                  final nutritionPerPortion = _getRecipeNutritionPerPortion(recipe);
                                  return Wrap(
                                    spacing: 16,
                                    runSpacing: 8,
                                    children: [
                                      if (recipe.info.categorie.isNotEmpty)
                                        _buildMetadataChip(
                                          Icons.category,
                                          recipe.info.categorie,
                                          colorScheme,
                                        ),
                                      if (recipe.info.tempsPrep.isNotEmpty)
                                        _buildMetadataChip(
                                          Icons.timer,
                                          recipe.info.tempsPrep,
                                          colorScheme,
                                        ),
                                      if (recipe.info.tempsCuisson.isNotEmpty)
                                        _buildMetadataChip(
                                          Icons.restaurant,
                                          recipe.info.tempsCuisson,
                                          colorScheme,
                                        ),
                                      if (recipe.info.portions.isNotEmpty)
                                        _buildMetadataChip(
                                          Icons.people,
                                          '${recipe.info.portions} portions',
                                          colorScheme,
                                        ),
                                      if (nutritionPerPortion != null && nutritionPerPortion.calories > 0)
                                        _buildMetadataChip(
                                          Icons.local_fire_department,
                                          '${nutritionPerPortion.calories.round()} kcal/port.',
                                          colorScheme,
                                        ),
                                      if (nutritionPerPortion != null && nutritionPerPortion.proteins > 0)
                                        _buildMetadataChip(
                                          Icons.fitness_center,
                                          '${nutritionPerPortion.proteins.toStringAsFixed(1)}g P',
                                          colorScheme,
                                        ),
                                      if (nutritionPerPortion != null && nutritionPerPortion.carbs > 0)
                                        _buildMetadataChip(
                                          Icons.eco,
                                          '${nutritionPerPortion.carbs.toStringAsFixed(1)}g G',
                                          colorScheme,
                                        ),
                                      if (nutritionPerPortion != null && nutritionPerPortion.fats > 0)
                                        _buildMetadataChip(
                                          Icons.water_drop,
                                          '${nutritionPerPortion.fats.toStringAsFixed(1)}g L',
                                          colorScheme,
                                        ),
                                    ],
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Sections d'ingrédients
                    ...recipe.ingredientsSections.asMap().entries.map((sectionEntry) {
                      final sectionIndex = sectionEntry.key;
                      final section = sectionEntry.value;
                      final isAccompagnement = section.titreSection.toLowerCase().contains('accompagnement') ||
                                             section.titreSection.toLowerCase().contains('garniture') ||
                                             section.titreSection.toLowerCase().contains('side');
                      final isPrincipal = section.titreSection == "Principal" || 
                                         (section.titreSection.isEmpty && sectionIndex == 0);
                      
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Séparateur visuel subtil avant les accompagnements (mais pas trop séparé)
                            if (isAccompagnement && sectionIndex > 0)
                              Padding(
                                padding: const EdgeInsets.only(top: 8, bottom: 8),
                                child: Divider(
                                  height: 1,
                                  thickness: 1,
                                  color: colorScheme.outline.withOpacity(0.2),
                                ),
                              ),
                            
                            // Titre de section (toujours affiché sauf pour "Principal" qui est implicite)
                            if (section.titreSection.isNotEmpty && !isPrincipal)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: isAccompagnement 
                                        ? colorScheme.secondaryContainer.withOpacity(0.4)
                                        : colorScheme.surfaceVariant.withOpacity(0.3),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: isAccompagnement
                                          ? colorScheme.secondary.withOpacity(0.3)
                                          : colorScheme.outline.withOpacity(0.1),
                                      width: isAccompagnement ? 1.5 : 1,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (isAccompagnement)
                                        Icon(
                                          Icons.restaurant_menu,
                                          size: 14,
                                          color: colorScheme.secondary,
                                        ),
                                      if (isAccompagnement)
                                        const SizedBox(width: 6),
                                      Text(
                                        section.titreSection,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: isAccompagnement
                                              ? colorScheme.secondary
                                              : colorScheme.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            
                            // Ingrédients dans un conteneur si c'est un accompagnement
                            if (isAccompagnement)
                              Container(
                                margin: const EdgeInsets.only(bottom: 6),
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: colorScheme.secondaryContainer.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: colorScheme.secondary.withOpacity(0.2),
                                    width: 1,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    ...section.items.map((item) => Padding(
                                          padding: const EdgeInsets.only(bottom: 6),
                                          child: Row(
                                            children: [
                                              Icon(
                                                item.enInventaire ? Icons.check_circle : Icons.shopping_cart,
                                                size: 16,
                                                color: item.enInventaire 
                                                    ? Colors.green 
                                                    : colorScheme.primary,
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  '${item.nom} : ${item.quantite}',
                                                  style: TextStyle(
                                                    fontSize: 14,
                                                    color: colorScheme.onSurface,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                              ),
                                              if (!item.enInventaire && !_isWater(item.nom))
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                  decoration: BoxDecoration(
                                                    color: Colors.green.withOpacity(0.2),
                                                    borderRadius: BorderRadius.circular(4),
                                                  ),
                                                  child: Text(
                                                    'À acheter',
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      color: Colors.green.shade700,
                                                      fontWeight: FontWeight.w500,
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        )).toList(),
                                  ],
                                ),
                              )
                            else
                              // Liste des ingrédients
                              ...section.items.map((item) => Padding(
                                    padding: const EdgeInsets.only(bottom: 6),
                                    child: Row(
                                      children: [
                                        Icon(
                                          item.enInventaire ? Icons.check_circle : Icons.shopping_cart,
                                          size: 16,
                                          color: item.enInventaire 
                                              ? Colors.green 
                                              : colorScheme.primary,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            '${item.nom} : ${item.quantite}',
                                            style: TextStyle(
                                              fontSize: 14,
                                              color: colorScheme.onSurface,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                        if (!item.enInventaire && !_isWater(item.nom))
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: Colors.green.withOpacity(0.2),
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              'À acheter',
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: Colors.green.shade700,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  )).toList(),
                          ],
                        ),
                      );
                    }).toList(),
                    const SizedBox(height: 16),
                    // Instructions
                    Text(
                      'Instructions :',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...recipe.instructions.asMap().entries.map((entry) {
                      final stepIndex = entry.key;
                      final instruction = entry.value;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                color: colorScheme.primary,
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: Text(
                                  '${stepIndex + 1}',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                instruction,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: colorScheme.onSurface,
                                  height: 1.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                    // Bouton de feedback
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton.icon(
                          onPressed: () => _showFeedbackDialog(context, recipe, index),
                          icon: const Icon(Icons.thumb_down_outlined, size: 18),
                          label: const Text('Cette recette ne convient pas'),
                          style: TextButton.styleFrom(
                            foregroundColor: colorScheme.error,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
        const SizedBox(height: 8),
        // Message informatif
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: colorScheme.primaryContainer.withOpacity(0.3),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: colorScheme.primary.withOpacity(0.3),
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.info_outline,
                color: colorScheme.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${_selectedRecipeIndices.length} recette${_selectedRecipeIndices.length > 1 ? 's' : ''} sélectionnée${_selectedRecipeIndices.length > 1 ? 's' : ''}. Les actions ci-dessous s\'appliqueront uniquement aux recettes sélectionnées.',
                  style: TextStyle(
                    fontSize: 13,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Construit un chip de métadonnées
  Widget _buildMetadataChip(IconData icon, String label, ColorScheme colorScheme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: colorScheme.surfaceVariant.withOpacity(0.5),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: colorScheme.onSurfaceVariant),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  /// Calcule les valeurs nutritionnelles d'une recette par portion
  NutritionData? _getRecipeNutritionPerPortion(RecipeData recipe) {
    try {
      // Convertir les ingrédients de la recette en ParsedIngredient
      final parsedIngredients = <ParsedIngredient>[];
      for (final item in recipe.allIngredients) {
        // Parser la quantité
        double quantity = 1.0;
        String unit = 'unité';
        
        try {
          final quantityMatch = RegExp(r'^(\d+(?:[.,]\d+)?)').firstMatch(item.quantite);
          if (quantityMatch != null) {
            quantity = double.parse(quantityMatch.group(1)!.replaceAll(',', '.'));
          }
          
          // Extraire l'unité
          final unitMatch = RegExp(r'\d+(?:[.,]\d+)?\s*(.+)$').firstMatch(item.quantite);
          if (unitMatch != null) {
            unit = unitMatch.group(1)?.trim() ?? 'unité';
          }
        } catch (e) {
          // Si le parsing échoue, garder les valeurs par défaut
        }

        parsedIngredients.add(ParsedIngredient(
          name: item.nom,
          quantity: quantity,
          unit: unit,
        ));
      }

      // Calculer les valeurs nutritionnelles totales
      final totalNutrition = _calculateRecipeNutritionFromIngredients(parsedIngredients);
      
      // Extraire le nombre de portions
      int portions = 2; // Par défaut
      try {
        final portionsMatch = RegExp(r'(\d+)').firstMatch(recipe.info.portions);
        if (portionsMatch != null) {
          portions = int.parse(portionsMatch.group(1)!);
        }
      } catch (e) {
        // Si le parsing échoue, garder 2 par défaut
      }
      
      // Diviser par le nombre de portions
      if (portions > 0) {
        return NutritionData(
          calories: totalNutrition.calories / portions,
          proteins: totalNutrition.proteins / portions,
          carbs: totalNutrition.carbs / portions,
          fats: totalNutrition.fats / portions,
          fiber: totalNutrition.fiber / portions,
          sugar: totalNutrition.sugar / portions,
          sodium: totalNutrition.sodium / portions,
        );
      }
      
      return totalNutrition;
    } catch (e) {
      debugPrint('Erreur lors du calcul nutritionnel: $e');
      return null;
    }
  }

  /// Construit le widget de liste d'épicerie pour les ingrédients manquants
  Widget? _buildShoppingListWidget(ColorScheme colorScheme) {
    // En mode strict, aucun ingrédient à acheter
    if (_ingredientMode == IngredientMode.strict) {
      return null;
    }

    // Vérifier qu'il y a des recettes
    if (_generatedRecipe == null) {
      return null;
    }

    // Utiliser les recettes parsées si disponibles, sinon fallback sur le texte
    List<ParsedIngredient> missingIngredients;
    if (_parsedRecipes != null && _parsedRecipes!.isNotEmpty) {
      // Vérifier qu'au moins une recette est sélectionnée si plusieurs recettes
      if (_numberOfRecipes > 1 && _selectedRecipeIndices.isEmpty) {
        return null;
      }
      missingIngredients = _getIngredientsToBuyFromParsedRecipes();
    } else {
      // Fallback sur l'ancienne méthode pour le texte brut
      missingIngredients = _getMissingIngredients(_generatedRecipe!);
    }

    if (missingIngredients.isEmpty) {
      return null;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.green.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.green.withOpacity(0.3),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.shopping_cart,
                color: Colors.green.shade700,
                size: 24,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Ingrédients à acheter',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.green.shade700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            _ingredientMode == IngredientMode.flexible
                ? '${missingIngredients.length} ingrédient${missingIngredients.length > 1 ? 's' : ''} ${missingIngredients.length > 1 ? 'ne sont pas' : "n'est pas"} dans votre inventaire ni dans les ingrédients de base courants :'
                : '${missingIngredients.length} ingrédient${missingIngredients.length > 1 ? 's' : ''} ${missingIngredients.length > 1 ? 'ne sont pas' : "n'est pas"} dans votre inventaire :',
            style: TextStyle(
              fontSize: 14,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          ...missingIngredients.take(3).map(
                (ingredient) => Padding(
                  padding: const EdgeInsets.only(left: 8, top: 4),
                  child: Text(
                    '• ${ingredient.name} (${ingredient.quantity} ${ingredient.unit})',
                    style: TextStyle(
                      fontSize: 13,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
          if (missingIngredients.length > 3)
            Padding(
              padding: const EdgeInsets.only(left: 8, top: 4),
              child: Text(
                '• ... et ${missingIngredients.length - 3} autre${missingIngredients.length - 3 > 1 ? 's' : ''}',
                style: TextStyle(
                  fontSize: 13,
                  color: colorScheme.onSurfaceVariant,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                // Sauvegarder les ingrédients manquants dans SharedPreferences
                // pour que la page de liste d'épicerie puisse les récupérer
                _saveMissingIngredientsForShoppingList(missingIngredients);

                // Naviguer vers la page de liste d'épicerie
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ShoppingListPage(),
                  ),
                );
              },
              icon: const Icon(Icons.shopping_basket, size: 20),
              label: const Text('Créer une liste d\'épicerie'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green.shade600,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Sauvegarde les ingrédients manquants pour la liste d'épicerie
  Future<void> _saveMissingIngredientsForShoppingList(
      List<ParsedIngredient> missingIngredients) async {
    final prefs = await SharedPreferences.getInstance();

    // Convertir les ingrédients manquants en format JSON
    final ingredientsJson = missingIngredients
        .map((ing) => jsonEncode({
              'name': ing.name,
              'quantity': ing.quantity,
              'unit': ing.unit,
            }))
        .toList();

    // Sauvegarder avec une clé spéciale pour la liste d'épicerie
    await prefs.setStringList(
        'pending_shopping_list_ingredients', ingredientsJson);

    // Sauvegarder aussi un flag pour indiquer que c'est depuis une recette
    await prefs.setBool('shopping_list_from_recipe', true);
  }

  // ════════════════════════════════════════════════════════════
  // INTERFACE UTILISATEUR
  // ════════════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    // Recharger l'inventaire quand la page est construite (si ce n'est pas déjà en cours de chargement)
    // Cela garantit que les nouveaux items ajoutés depuis la liste d'épicerie sont visibles
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_isLoading) {
        _loadAllInventories();
      }
    });
    
    final colorScheme = Theme.of(context).colorScheme;
    final displayIngredients = _allInventoryIngredients;

    const maxAllowedIngredients = 6.0;
    final maxIngredients = displayIngredients.isEmpty
        ? maxAllowedIngredients
        : displayIngredients.length
            .toDouble()
            .clamp(2.0, maxAllowedIngredients);

    if (_numberOfIngredients > maxIngredients.round()) {
      _numberOfIngredients = maxIngredients.round();
    }

    final sliderValue =
        _numberOfIngredients.toDouble().clamp(2.0, maxIngredients);
    final sliderDivisions = (maxIngredients - 2).round().clamp(1, 4);

    final showIngredientSlider =
        _ingredientMode != IngredientMode.free && !_allowRandomIngredients;

    return PageGuideWidget(
      pageType: PageGuideType.recipeGenerator,
      child: Scaffold(
        backgroundColor: Colors.white, // FOND BLANC PUR

        // --- APPBAR STYLE SUISSE ---
        appBar: AppBar(
          elevation: 0,
          automaticallyImplyLeading: true,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(AppLocalizations.instance.recipeGenerator.toUpperCase()),
              if (_allInventoryIngredients.isNotEmpty)
                Text(
                  '${_allInventoryIngredients.length} INGRÉDIENT${_allInventoryIngredients.length > 1 ? 'S' : ''} DISPO.',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.0,
                  ),
                ),
            ],
          ),
          actions: [
            // Bouton Régénérer (Style Texte Noir)
            if (_generatedRecipe != null)
              TextButton(
                onPressed: _isLoading ? null : _generateRecipe,
                child: Text(
                  'RÉGÉNÉRER',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: _isLoading ? Colors.black38 : Colors.black87,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),

            // Menu 3 points (Noir)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert),
              color: Colors.white,
              surfaceTintColor: Colors.white,
              shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero), // Menu Carré
              onSelected: (value) {
                switch (value) {
                  case 'preferences':
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const FoodPreferencesPage(),
                      ),
                    ).then((_) async {
                      await Future.delayed(const Duration(milliseconds: 100));
                      await _loadAllPreferences();
                      if (mounted) {
                        setState(() {
                          _preferencesCardRebuildCounter++;
                        });
                      }
                    });
                    break;
                  case 'inventory':
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const BaseStoragePage(
                          title: 'Garde-manger',
                          storageKey: 'ingredients_gardemanger',
                          itemType: 'ingrédient',
                          emptyMessage: 'Votre garde-manger est vide.',
                          icon: Icons.inventory_2_rounded,
                        ),
                      ),
                    ).then((_) {
                      _loadAllInventories();
                    });
                    break;
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'preferences',
                  child: Text(
                    AppLocalizations.instance.preferences.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                PopupMenuItem(
                  value: 'inventory',
                  child: Text(
                    AppLocalizations.instance.inventory.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),

        body: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Section Préférences (On garde ton widget, on suppose qu'il s'adapte ou on le stylisera après)
              _buildPreferencesCard(
                colorScheme: colorScheme,
              ),

              const SizedBox(height: 16),
              // Section Mode d'Ingrédients
              _buildIngredientModeCard(colorScheme),
              const SizedBox(height: 16),
              // Section Paramètres
              _buildParametersCard(
                colorScheme: colorScheme,
                sliderValue: sliderValue,
                maxIngredients: maxIngredients,
                sliderDivisions: sliderDivisions,
                showIngredientSlider: showIngredientSlider,
              ),
              const SizedBox(height: 24), // Plus d'espace avant le gros bouton

              // Bouton Générer (Style Carré Noir)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading
                      ? null
                      : () {
                          // C'EST ICI QUE LA MAGIE VA OPÉRER (PROMPT)
                          // On garde ton appel normal pour l'instant
                          _generateRecipe();
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black87, // NOIR
                    foregroundColor: Colors.white, // BLANC
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    elevation: 0,
                    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero), // CARRÉ
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          "GÉNÉRER UNE RECETTE",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 2.0,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 24),

              // Affichage de la recette
              if (_parsedRecipes != null && _parsedRecipes!.isNotEmpty)
                _buildRecipeCard(colorScheme),
              // Indicateur de chargement supplémentaire si besoin
              if (_isLoading && (_parsedRecipes == null || _parsedRecipes!.isEmpty))
                const Padding(
                  padding: EdgeInsets.only(top: 20),
                  child: Center(
                    child: Text(
                      "L'IA RÉFLÉCHIT...",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ════════════════════════════════════════════════════════════
  // WIDGETS DE CONSTRUCTION
  // ════════════════════════════════════════════════════════════

  Widget _buildPreferencesCard({
    required ColorScheme colorScheme,
  }) {
    // Lire directement depuis SharedPreferences pour avoir la valeur à jour
    return FutureBuilder<SharedPreferences>(
      key: ValueKey('prefs_card_$_preferencesCardRebuildCounter'),
      future: SharedPreferences.getInstance(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const SizedBox.shrink();
        }

        final prefs = snapshot.data!;
        
        // Lire le régime directement depuis SharedPreferences
        final savedDietIdString = prefs.getString('selected_diet_id') ?? DietId.NONE.name;
        final currentDietId = DietId.values.firstWhere(
          (e) => e.name == savedDietIdString,
          orElse: () => DietId.NONE,
        );
        final currentDietPreference = DietPreferences.all[currentDietId];
        
        // Lire Kapha depuis SharedPreferences
        final savedAyurvedic = prefs.getBool('is_ayurvedic_kapha_selected') ?? false;
        final isKaphaActive = currentDietId == DietId.AYURVEDIC_KAPHA || savedAyurvedic;
        
        final savedProteins = prefs.getStringList('selected_proteins') ?? [];
        final savedFats = prefs.getStringList('selected_fats') ?? [];
        final savedMealIDs = prefs.getStringList('selected_meals') ?? [];
        final savedComplexity = prefs.getString('recipe_complexity');

        return Container(
          decoration: BoxDecoration(
            border: Border.all(
              color: Colors.black87,
              width: 1,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        AppLocalizations.instance.dietaryPreferences.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const FoodPreferencesPage(),
                          ),
                        ).then((_) async {
                          await Future.delayed(const Duration(milliseconds: 100));
                          await _loadAllPreferences();
                          if (mounted) {
                            setState(() {
                              _preferencesCardRebuildCounter++;
                            });
                          }
                        });
                      },
                      child: Text(
                        AppLocalizations.instance.editButton.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Divider(
                  thickness: 1,
                  color: Colors.black87,
                  height: 1,
                ),
                const SizedBox(height: 16),
                const SizedBox(height: 10), // Réduit de 16 à 10

                // Résumé des préférences
                // CORRECTION : Utiliser currentDietId lu directement depuis SharedPreferences
                if (currentDietPreference != null || isKaphaActive) ...[
                  _buildPreferenceChip(
                    icon: Icons.fastfood,
                    label: AppLocalizations.instance.dietLabel,
                    value: '${_getDietDisplayLabel(currentDietId, isKaphaActive)}'
                        '${isKaphaActive && currentDietId != DietId.AYURVEDIC_KAPHA ? ' (+ Kapha)' : ''}',
                    color: isKaphaActive
                        ? Colors.deepOrange
                        : colorScheme.secondary,
                  ),
                  const SizedBox(height: 6), // Réduit de 8 à 6
                ],

                if (savedProteins.isNotEmpty) ...[
                  _buildPreferenceChip(
                    icon: Icons.restaurant,
                    label: AppLocalizations.instance.proteinsLabel,
                    value: '${savedProteins.length} ${AppLocalizations.instance.preferredCount}',
                    color: Colors.blue,
                  ),
                  const SizedBox(height: 6), // Réduit de 8 à 6
                ],

                if (savedFats.isNotEmpty) ...[
                  _buildPreferenceChip(
                    icon: Icons.water_drop,
                    label: AppLocalizations.instance.fatsLabel,
                    value: '${savedFats.length} ${AppLocalizations.instance.preferenceCount}',
                    color: Colors.amber,
                  ),
                  const SizedBox(height: 6), // Réduit de 8 à 6
                ],

                if (savedMealIDs.isNotEmpty) ...[
                  _buildPreferenceChip(
                    icon: Icons.restaurant_menu,
                    label: AppLocalizations.instance.mealTypesLabel,
                    value: '${savedMealIDs.length} ${AppLocalizations.instance.selectedCount}',
                    color: Colors.green,
                  ),
                  const SizedBox(height: 6), // Réduit de 8 à 6
                ],

                if (savedComplexity != null && savedComplexity.isNotEmpty) ...[
                  _buildPreferenceChip(
                    icon: Icons.psychology,
                    label: AppLocalizations.instance.complexityLabel,
                    value: _getComplexityLabel(savedComplexity),
                    color: Colors.purple,
                  ),
                ],

                // CORRECTION : Utiliser effectiveDietId (lu depuis SharedPreferences ou _loadedDietId)
                if (currentDietPreference == null &&
                    savedProteins.isEmpty &&
                    savedFats.isEmpty &&
                    savedMealIDs.isEmpty &&
                    (savedComplexity == null || savedComplexity.isEmpty)) ...[
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      AppLocalizations.instance.noPreferencesDefined.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.black54,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPreferenceChip({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        '${label.toUpperCase()}: ${value.toUpperCase()}',
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.black87,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Widget _buildIngredientModeCard(ColorScheme colorScheme) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(
          color: Colors.black87,
          width: 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppLocalizations.instance.ingredientMode.toUpperCase(),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 4),
            const Divider(
              thickness: 1,
              color: Colors.black87,
              height: 1,
            ),
            const SizedBox(height: 16),
            _buildIngredientModeOption(
              mode: IngredientMode.strict,
              icon: Icons.lock,
              title: AppLocalizations.instance.strictModeTitle,
              description: AppLocalizations.instance.strictModeTitleDescription,
              color: Colors.red,
            ),
            _buildIngredientModeOption(
              mode: IngredientMode.flexible,
              icon: Icons.auto_awesome,
              title: AppLocalizations.instance.flexibleModeTitle,
              description: AppLocalizations.instance.flexibleModeTitleDescription,
              color: Colors.blue,
              isRecommended: true,
            ),
            _buildIngredientModeOption(
              mode: IngredientMode.free,
              icon: Icons.all_inclusive,
              title: AppLocalizations.instance.freeModeTitle,
              description: AppLocalizations.instance.freeModeDescription,
              color: Colors.green,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIngredientModeOption({
    required IngredientMode mode,
    required IconData icon,
    required String title,
    required String description,
    required Color color,
    bool isRecommended = false,
  }) {
    final isSelected = _ingredientMode == mode;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        border: Border.all(
          color: isSelected ? Colors.black87 : Colors.black54,
          width: isSelected ? 2 : 1,
        ),
      ),
      child: InkWell(
        onTap: () async {
          setState(() {
            _ingredientMode = mode;
            if (mode == IngredientMode.free) {
              _allowRandomIngredients = true;
            } else {
              _allowRandomIngredients = false;
            }
          });

          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('ingredient_mode', mode.name);
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title.toUpperCase(),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: isSelected ? FontWeight.w900 : FontWeight.bold,
                        color: Colors.black87,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ),
                  if (isRecommended)
                    Text(
                      ' (${AppLocalizations.instance.recommended.toUpperCase()})',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.black54,
                        letterSpacing: 0.8,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.black87,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildParametersCard({
    required ColorScheme colorScheme,
    required double sliderValue,
    required double maxIngredients,
    required int sliderDivisions,
    required bool showIngredientSlider,
  }) {
    final isFrench = AppLocalizations.instance.isFrench;
    return Container(
      decoration: BoxDecoration(
        border: Border.all(
          color: Colors.black87,
          width: 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isFrench ? 'PARAMÈTRES' : 'PARAMETERS',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 4),
            const Divider(
              thickness: 1,
              color: Colors.black87,
              height: 1,
            ),
            const SizedBox(height: 16),

            // Nombre de personnes
            Text(
              isFrench
                  ? 'NOMBRE DE PERSONNES: $_numberOfPeople'
                  : 'NUMBER OF PEOPLE: $_numberOfPeople',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
                letterSpacing: 0.8,
              ),
            ),
            Slider(
              value: _numberOfPeople.toDouble(),
              min: 1,
              max: 8,
              divisions: 7,
              label: '$_numberOfPeople',
              onChanged: (value) {
                setState(() {
                  _numberOfPeople = value.round();
                });
              },
            ),

            const SizedBox(height: 10), // Réduit de 16 à 10

            // Nombre de recettes
            Row(
              children: [
                Icon(Icons.restaurant_menu,
                    color: colorScheme.primary, size: 18), // Réduit de 20 à 18
                const SizedBox(width: 6), // Réduit de 8 à 6
                Expanded(
                  child: Text(
                    isFrench
                        ? 'Nombre de recettes : $_numberOfRecipes'
                        : 'Number of recipes: $_numberOfRecipes',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13, // Réduit selon ~baseUnit*1.3
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Tooltip(
                  message: isFrench
                      ? 'Générer plusieurs variantes de recettes'
                      : 'Generate multiple recipe variants',
                  child: Icon(Icons.help_outline,
                      color: colorScheme.onSurfaceVariant, size: 16), // Réduit de 18 à 16
                ),
              ],
            ),
            Slider(
              value: _numberOfRecipes.toDouble(),
              min: 1,
              max: 2,
              divisions: 1,
              label: '$_numberOfRecipes',
              onChanged: (value) {
                setState(() {
                  _numberOfRecipes = value.round();
                });
              },
            ),
            const SizedBox(height: 10), // Réduit de 16 à 10

            // NOUVELLE OPTION : Laisser l'IA choisir le nombre d'ingrédients
            if (_ingredientMode != IngredientMode.free) ...[
              CheckboxListTile(
                dense: true, // Ajouté pour compacité
                visualDensity: VisualDensity.compact,
                title: const Text(
                  'Laisser l\'IA choisir le nombre d\'ingrédients',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13, // Réduit selon ~baseUnit*1.3
                  ),
                ),
                subtitle: const Text(
                  'L\'IA sélectionnera intelligemment les meilleurs ingrédients (max 10)',
                  style: TextStyle(fontSize: 11), // Réduit de 12 à 11
                ),
                value: _allowRandomIngredients,
                onChanged: (value) {
                  setState(() {
                    _allowRandomIngredients = value ?? false;
                  });
                },
                activeColor: colorScheme.primary,
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
              ),
            ],

            if (showIngredientSlider && !_allowRandomIngredients) ...[
              const SizedBox(height: 6), // Réduit de 8 à 6

              // Nombre d'ingrédients (slider)
              Text(
                'Nombre d\'ingrédients : $_numberOfIngredients',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13, // Réduit selon ~baseUnit*1.3
                ),
              ),
              Slider(
                value: sliderValue,
                min: 2,
                max: maxIngredients,
                divisions: sliderDivisions,
                label: '$_numberOfIngredients',
                onChanged: (value) {
                  setState(() {
                    _numberOfIngredients = value.round();
                  });
                },
              ),
            ],

            // Message informatif si l'IA choisit
            if (_allowRandomIngredients) ...[
              const SizedBox(height: 6), // Réduit de 8 à 6
              Container(
                padding: const EdgeInsets.all(10), // Réduit de 12 à 10
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(6), // Réduit de 8 à 6
                  border: Border.all(
                    color: colorScheme.primary.withOpacity(0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.auto_awesome,
                      color: colorScheme.primary,
                      size: 16, // Réduit de 20 à 16 (~baseUnit*φ)
                    ),
                    const SizedBox(width: 6), // Réduit de 8 à 6
                    Expanded(
                      child: Text(
                        'L\'IA choisira jusqu\'à 10 ingrédients optimaux',
                        style: TextStyle(
                          fontSize: 12, // Réduit de 13 à 12 (~baseUnit*1.2)
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildGenerateButton(ColorScheme colorScheme) {
    final canGenerate = !_isLoading &&
        (_allInventoryIngredients.isNotEmpty ||
            _ingredientMode == IngredientMode.free);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: canGenerate && !_isLoading
            ? [
                BoxShadow(
                  color: colorScheme.primary.withOpacity(0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: SizedBox(
        width: double.infinity,
        height: 60,
        child: ElevatedButton.icon(
          onPressed: canGenerate ? _generateRecipe : null,
          icon: _isLoading
              ? SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
              : _hasInvalidRecipes
                  ? const Icon(Icons.refresh, size: 28)
                  : const Icon(Icons.auto_awesome, size: 28),
          label: Text(
            _isLoading
                ? 'Génération en cours...'
                : _hasInvalidRecipes
                    ? 'Régénérer les Recettes'
                    : canGenerate
                        ? 'Générer les Recettes'
                        : 'Ajoutez des ingrédients d\'abord',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: _hasInvalidRecipes
                ? Colors.green
                : canGenerate
                    ? colorScheme.primary
                    : colorScheme.surfaceVariant,
            foregroundColor:
                canGenerate || _hasInvalidRecipes ? Colors.white : colorScheme.onSurfaceVariant,
            disabledBackgroundColor: colorScheme.surfaceVariant,
            disabledForegroundColor: colorScheme.onSurfaceVariant,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            elevation: (canGenerate || _hasInvalidRecipes) && !_isLoading ? 4 : 0,
          ),
        ),
      ),
    );
  }

  /// Construit l'affichage d'une seule recette parsée
  Widget _buildSingleParsedRecipe(RecipeData recipe, ColorScheme colorScheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Titre avec bouton de partage
        Row(
          children: [
            Expanded(
              child: Text(
                recipe.info.titre,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.share),
              onPressed: () => _shareSingleRecipe(recipe),
              tooltip: 'Partager cette recette',
            ),
          ],
        ),
        const SizedBox(height: 12),
        // Métadonnées
        Builder(
          builder: (context) {
            final nutritionPerPortion = _getRecipeNutritionPerPortion(recipe);
            return Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                if (recipe.info.categorie.isNotEmpty)
                  _buildMetadataChip(Icons.category, recipe.info.categorie, colorScheme),
                if (recipe.info.tempsPrep.isNotEmpty)
                  _buildMetadataChip(Icons.timer, recipe.info.tempsPrep, colorScheme),
                if (recipe.info.tempsCuisson.isNotEmpty)
                  _buildMetadataChip(Icons.restaurant, recipe.info.tempsCuisson, colorScheme),
                if (recipe.info.portions.isNotEmpty)
                  _buildMetadataChip(Icons.people, '${recipe.info.portions} portions', colorScheme),
                if (nutritionPerPortion != null && nutritionPerPortion.calories > 0)
                  _buildMetadataChip(
                    Icons.local_fire_department,
                    '${nutritionPerPortion.calories.round()} kcal/port.',
                    colorScheme,
                  ),
                if (nutritionPerPortion != null && nutritionPerPortion.proteins > 0)
                  _buildMetadataChip(
                    Icons.fitness_center,
                    '${nutritionPerPortion.proteins.toStringAsFixed(1)}g P',
                    colorScheme,
                  ),
                if (nutritionPerPortion != null && nutritionPerPortion.carbs > 0)
                  _buildMetadataChip(
                    Icons.eco,
                    '${nutritionPerPortion.carbs.toStringAsFixed(1)}g G',
                    colorScheme,
                  ),
                if (nutritionPerPortion != null && nutritionPerPortion.fats > 0)
                  _buildMetadataChip(
                    Icons.water_drop,
                    '${nutritionPerPortion.fats.toStringAsFixed(1)}g L',
                    colorScheme,
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 20),
        // Sections d'ingrédients
        ...recipe.ingredientsSections.asMap().entries.map((sectionEntry) {
          final sectionIndex = sectionEntry.key;
          final section = sectionEntry.value;
          final isAccompagnement = section.titreSection.toLowerCase().contains('accompagnement') ||
                                 section.titreSection.toLowerCase().contains('garniture') ||
                                 section.titreSection.toLowerCase().contains('side');
          final isPrincipal = section.titreSection == "Principal" || 
                             (section.titreSection.isEmpty && sectionIndex == 0);
          
          return Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Séparateur visuel subtil avant les accompagnements (mais pas trop séparé)
                if (isAccompagnement && sectionIndex > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 8, bottom: 12),
                    child: Divider(
                      height: 1,
                      thickness: 1,
                      color: colorScheme.outline.withOpacity(0.2),
                    ),
                  ),
                
                // Titre de section (toujours affiché sauf pour "Principal" qui est implicite)
                if (section.titreSection.isNotEmpty && !isPrincipal)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: isAccompagnement 
                            ? colorScheme.secondaryContainer.withOpacity(0.5)
                            : colorScheme.surfaceVariant.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isAccompagnement
                              ? colorScheme.secondary.withOpacity(0.3)
                              : colorScheme.outline.withOpacity(0.1),
                          width: isAccompagnement ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (isAccompagnement)
                            Icon(
                              Icons.restaurant_menu,
                              size: 16,
                              color: colorScheme.secondary,
                            ),
                          if (isAccompagnement)
                            const SizedBox(width: 6),
                          Text(
                            section.titreSection,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: isAccompagnement
                                  ? colorScheme.secondary
                                  : colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                
                // Ingrédients dans un conteneur si c'est un accompagnement
                if (isAccompagnement)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colorScheme.secondaryContainer.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: colorScheme.secondary.withOpacity(0.2),
                        width: 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ...section.items.map((item) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Row(
                                children: [
                                  Icon(
                                    item.enInventaire ? Icons.check_circle : Icons.shopping_cart,
                                    size: 20,
                                    color: item.enInventaire 
                                        ? Colors.green 
                                        : colorScheme.primary,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      '${item.nom} : ${item.quantite}',
                                      style: TextStyle(
                                        fontSize: 15,
                                        color: colorScheme.onSurface,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  if (!item.enInventaire && !_isWater(item.nom))
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: Colors.green.withOpacity(0.2),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        'À acheter',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.green.shade700,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            )).toList(),
                      ],
                    ),
                  )
                else
                  // Liste des ingrédients
                  ...section.items.map((item) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          children: [
                            Icon(
                              item.enInventaire ? Icons.check_circle : Icons.shopping_cart,
                              size: 20,
                              color: item.enInventaire 
                                  ? Colors.green 
                                  : colorScheme.primary,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                '${item.nom} : ${item.quantite}',
                                style: TextStyle(
                                  fontSize: 15,
                                  color: colorScheme.onSurface,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            if (!item.enInventaire && !_isWater(item.nom))
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.green.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'À acheter',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.green.shade700,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      )).toList(),
              ],
            ),
          );
        }).toList(),
        const SizedBox(height: 24),
        // Instructions
        Text(
          'Instructions',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 12),
        ...recipe.instructions.asMap().entries.map((entry) {
          final stepIndex = entry.key;
          final instruction = entry.value;
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: colorScheme.primary,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      '${stepIndex + 1}',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    instruction,
                    style: TextStyle(
                      fontSize: 15,
                      color: colorScheme.onSurface,
                      height: 1.6,
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildRecipeCard(ColorScheme colorScheme) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.primary.withOpacity(0.2), width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // En-tête avec badge de succès
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.green.withOpacity(0.3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.check_circle, color: Colors.green, size: 18),
                      const SizedBox(width: 6),
                      Text(
                        '$_numberOfRecipes Recette${_numberOfRecipes > 1 ? 's' : ''} générée${_numberOfRecipes > 1 ? 's' : ''}',
                        style: TextStyle(
                          color: Colors.green.shade700,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.share),
                  onPressed: _generatedRecipe != null ? _shareRecipes : null,
                  tooltip: 'Partager',
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Image si disponible
            if (_imageUrl != null && _numberOfRecipes == 1) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Stack(
                  children: [
                    Image.network(
                      _imageUrl!,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      height: 220,
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return Container(
                          height: 220,
                          color: colorScheme.surfaceVariant,
                          child: Center(
                            child: CircularProgressIndicator(
                              value: loadingProgress.expectedTotalBytes != null
                                  ? loadingProgress.cumulativeBytesLoaded /
                                      loadingProgress.expectedTotalBytes!
                                  : null,
                            ),
                          ),
                        );
                      },
                      errorBuilder: (context, error, stackTrace) => Container(
                        height: 220,
                        color: colorScheme.surfaceVariant,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.broken_image,
                                color: colorScheme.onSurfaceVariant, size: 48),
                            const SizedBox(height: 8),
                            Text(
                              'Image non disponible',
                              style: TextStyle(
                                  color: colorScheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],

            // Contenu de la recette - Affichage structuré avec sections
            if (_parsedRecipes != null && _parsedRecipes!.isNotEmpty && _numberOfRecipes == 1) ...[
              _buildSingleRecipeDisplay(_parsedRecipes![0], colorScheme),
            ] else if (_parsedRecipes != null && _parsedRecipes!.isNotEmpty && _numberOfRecipes > 1) ...[
              _buildMultipleRecipesDisplay(colorScheme),
            ],

            // Widget de liste d'épicerie pour ingrédients manquants (mode libre)
            Builder(
              builder: (context) {
                final shoppingWidget = _buildShoppingListWidget(colorScheme);
                return shoppingWidget ?? const SizedBox.shrink();
              },
            ),

            const SizedBox(height: 20),

            // Bouton pour générer la liste d'épicerie (si ingrédients à acheter)
            Builder(
              builder: (context) {
                final ingredientsToBuy = _parsedRecipes != null && _parsedRecipes!.isNotEmpty
                    ? _getIngredientsToBuyFromParsedRecipes()
                    : <ParsedIngredient>[];
                
                // Afficher le bouton seulement si :
                // - Pas en mode strict
                // - Des ingrédients à acheter sont détectés
                // - Des recettes sont sélectionnées (si plusieurs recettes)
                final shouldShowShoppingButton = 
                    _ingredientMode != IngredientMode.strict &&
                    ingredientsToBuy.isNotEmpty &&
                    (_numberOfRecipes == 1 || _selectedRecipeIndices.isNotEmpty);
                
                if (!shouldShowShoppingButton) {
                  return const SizedBox.shrink();
                }
                
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await _saveMissingIngredientsForShoppingList(ingredientsToBuy);
                        if (!mounted) return;
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const ShoppingListPage(),
                          ),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              '${ingredientsToBuy.length} ingrédient${ingredientsToBuy.length > 1 ? 's' : ''} ajouté${ingredientsToBuy.length > 1 ? 's' : ''} à la liste d\'épicerie',
                            ),
                            backgroundColor: Colors.green,
                          ),
                        );
                      },
                      icon: const Icon(Icons.shopping_basket),
                      label: Text(
                        'Générer liste d\'épicerie (${ingredientsToBuy.length} ingrédient${ingredientsToBuy.length > 1 ? 's' : ''})',
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        side: BorderSide(color: Colors.green.shade600, width: 2),
                      ),
                    ),
                  ),
                );
              },
            ),

            // Actions avec meilleure présentation
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _saveRecipe,
                    icon: const Icon(Icons.bookmark_add),
                    label: Text('Sauvegarder'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: _acceptRecipe,
                    icon: const Icon(Icons.check_circle),
                    label: const Text('Accepter & Déduire'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green.shade600,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Bouton pour déduire les ingrédients
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  if (_parsedRecipes == null || _parsedRecipes!.isEmpty) return;
                  List<RecipeData> recipesToDeduct;
                  if (_numberOfRecipes > 1 && _selectedRecipeIndices.isNotEmpty) {
                    recipesToDeduct = _selectedRecipeIndices
                        .map((index) => _parsedRecipes![index])
                        .toList();
                  } else {
                    recipesToDeduct = _parsedRecipes ?? [];
                  }
                  // Pour l'instant, on ne gère qu'une recette à la fois
                  if (recipesToDeduct.isNotEmpty) {
                    _deductRecipeIngredients([recipesToDeduct.first]);
                  }
                },
                icon: const Icon(Icons.restaurant_menu, size: 20),
                label: const Text("J'ai fait cette recette"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Bouton de comptabilisation
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  List<RecipeData> recipesToCount;
                  if (_numberOfRecipes > 1 && _selectedRecipeIndices.isNotEmpty) {
                    recipesToCount = _selectedRecipeIndices
                        .map((index) => _parsedRecipes![index])
                        .toList();
                  } else {
                    recipesToCount = _parsedRecipes ?? [];
                  }
                  _countRecipeNutrition(recipesToCount);
                },
                icon: const Icon(Icons.calculate, size: 20),
                label: const Text('Comptabiliser les calories et macronutriments'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Construit l'affichage d'une seule recette avec sections
  Widget _buildSingleRecipeDisplay(RecipeData recipe, ColorScheme colorScheme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Mode alimentaire au-dessus du titre
          Text(
            AppLocalizations.instance.isFrench
                ? 'MODE ALIMENTAIRE : ${_getDietDisplayLabel(_loadedDietId, _isAyurvedicKaphaActive)}'
                : 'DIET MODE: ${_getDietDisplayLabel(_loadedDietId, _isAyurvedicKaphaActive)}',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Colors.black54,
              letterSpacing: 1.4,
            ),
          ),
          const SizedBox(height: 8),
          // 1. TITRE - STYLE SUISSE
          Text(
            recipe.info.titre,
            style: const TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.w900,
              color: Colors.black87,
              height: 1.1,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 16),
          // Divider épais sous le titre
          const Divider(
            thickness: 3,
            color: Colors.black87,
            height: 1,
          ),
          const SizedBox(height: 20),

          // 2. MÉTA-DONNÉES - TEXTE EN MAJUSCULES AVEC LETTER SPACING
          Builder(
            builder: (context) {
              final nutritionPerPortion = _getRecipeNutritionPerPortion(recipe);
              final metadataParts = <String>[];
              
              if (recipe.info.tempsPrep.isNotEmpty) {
                metadataParts.add('TEMPS: ${recipe.info.tempsPrep.toUpperCase()}');
              }
              if (nutritionPerPortion != null && nutritionPerPortion.calories > 0) {
                metadataParts.add('CALORIES: ${nutritionPerPortion.calories.round()}');
              }
              if (recipe.info.portions.isNotEmpty) {
                metadataParts.add('PORTIONS: ${recipe.info.portions}');
              }
              if (nutritionPerPortion != null && nutritionPerPortion.proteins > 0) {
                metadataParts.add('PROTÉINES: ${nutritionPerPortion.proteins.toStringAsFixed(1)}G');
              }
              
              if (metadataParts.isEmpty) {
                return const SizedBox.shrink();
              }
              
              return Text(
                metadataParts.join('  •  '),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.black54,
                  letterSpacing: 1.2,
                ),
              );
            },
          ),
          const SizedBox(height: 24),

          // 3. DESCRIPTION (si présente) - Texte simple, aligné à gauche
          if (recipe.info.description.isNotEmpty) ...[
            Text(
              recipe.info.description,
              style: const TextStyle(
                fontSize: 14,
                color: Colors.black87,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 24),
          ],

          // 4. INGRÉDIENTS - TITRE EN MAJUSCULES
          const Text(
            'INGRÉDIENTS',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 4),
          const Divider(
            thickness: 1,
            color: Colors.black87,
            height: 1,
          ),
          const SizedBox(height: 16),
          
          if (recipe.ingredientsSections.isEmpty)
            const Text(
              "Aucun ingrédient listé (Erreur IA)",
              style: TextStyle(
                fontSize: 14,
                color: Colors.black54,
              ),
            ),

          // Liste des ingrédients - QUANTITÉ EN GRAS, NOM EN NORMAL
          ...recipe.ingredientsSections.asMap().entries.map((sectionEntry) {
            final section = sectionEntry.value;
            final isAccompagnement = section.titreSection.toLowerCase().contains('accompagnement') ||
                                   section.titreSection.toLowerCase().contains('garniture') ||
                                   section.titreSection.toLowerCase().contains('side');
            
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Séparateur pour accompagnement
                if (isAccompagnement && sectionEntry.key > 0) ...[
                  const SizedBox(height: 24),
                  const Divider(
                    thickness: 1,
                    color: Colors.black54,
                    height: 1,
                  ),
                  const SizedBox(height: 16),
                ],
                
                // Ingrédients - Format: "200g Farine"
                ...section.items.map((item) {
                  // Extraire quantité et nom depuis item.quantite
                  // Format attendu: "200g de Farine" ou "2 cuillères de Miel"
                  final quantite = item.quantite.trim();
                  final nom = item.nom.trim();
                  
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: RichText(
                      text: TextSpan(
                        style: const TextStyle(
                          fontSize: 15,
                          color: Colors.black87,
                          height: 1.5,
                        ),
                        children: [
                          TextSpan(
                            text: quantite,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          if (nom.isNotEmpty) ...[
                            const TextSpan(text: ' '),
                            TextSpan(
                              text: nom,
                              style: const TextStyle(fontWeight: FontWeight.normal),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                }),
              ],
            );
          }).toList(),

          const SizedBox(height: 32),
          const Divider(
            thickness: 1,
            color: Colors.black87,
            height: 1,
          ),
          const SizedBox(height: 24),

          // 5. INSTRUCTIONS - TITRE EN MAJUSCULES
          const Text(
            'PRÉPARATION',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 4),
          const Divider(
            thickness: 1,
            color: Colors.black87,
            height: 1,
          ),
          const SizedBox(height: 20),
          
          // Instructions avec numérotation en gros chiffres
          ...recipe.instructions.asMap().entries.map((entry) {
            final stepNumber = (entry.key + 1).toString().padLeft(2, '0');
            return Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Gros chiffre gris pâle
                  Text(
                    stepNumber,
                    style: const TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.w300,
                      color: Colors.black26,
                      height: 1.0,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        entry.value,
                        style: const TextStyle(
                          fontSize: 15,
                          color: Colors.black87,
                          height: 1.6,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),

          // 6. ACCOMPAGNEMENT (si présent) - Style suisse également
          if (recipe.accompagnement != null) ...[
            const SizedBox(height: 32),
            const Divider(
              thickness: 2,
              color: Colors.black87,
              height: 1,
            ),
            const SizedBox(height: 24),
            
            // Titre accompagnement
            Text(
              recipe.accompagnement!.titre.toUpperCase(),
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: Colors.black87,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 16),
            
            // Ingrédients accompagnement
            const Text(
              'INGRÉDIENTS',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 4),
            const Divider(
              thickness: 1,
              color: Colors.black54,
              height: 1,
            ),
            const SizedBox(height: 12),
            
            ...recipe.accompagnement!.ingredients.map((item) {
              final quantite = item.quantite.trim();
              final nom = item.nom.trim();
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: RichText(
                  text: TextSpan(
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.black87,
                      height: 1.5,
                    ),
                    children: [
                      TextSpan(
                        text: quantite,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      if (nom.isNotEmpty) ...[
                        const TextSpan(text: ' '),
                        TextSpan(
                          text: nom,
                          style: const TextStyle(fontWeight: FontWeight.normal),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }),
            
            const SizedBox(height: 20),
            
            // Instructions accompagnement
            const Text(
              'PRÉPARATION',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 4),
            const Divider(
              thickness: 1,
              color: Colors.black54,
              height: 1,
            ),
            const SizedBox(height: 16),
            
            ...recipe.accompagnement!.instructions.asMap().entries.map((entry) {
              final stepNumber = (entry.key + 1).toString().padLeft(2, '0');
              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      stepNumber,
                      style: const TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.w300,
                        color: Colors.black26,
                        height: 1.0,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          entry.value,
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.black87,
                            height: 1.6,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ],

          // 7. SUGGESTIONS DU CHEF (si présentes) - Style suisse
          if (recipe.suggestions.isNotEmpty) ...[
            const SizedBox(height: 32),
            const Divider(
              thickness: 1,
              color: Colors.black87,
              height: 1,
            ),
            const SizedBox(height: 20),
            
            const Text(
              'SUGGESTIONS',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 16),
            
            ...recipe.suggestions.map((suggestion) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    suggestion,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.black87,
                      height: 1.6,
                    ),
                  ),
                )),
          ],

          // Espace final
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  /// Construit l'affichage pour plusieurs recettes avec sélection
  Widget _buildMultipleRecipesDisplay(ColorScheme colorScheme) {
    if (_parsedRecipes == null || _parsedRecipes!.isEmpty) {
      return const SizedBox.shrink();
    }
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // En-tête avec sélection
        Row(
          children: [
            Text(
              'Sélectionnez les recettes souhaitées :',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
            ),
            const Spacer(),
            if (_selectedRecipeIndices.length < _parsedRecipes!.length)
              TextButton(
                onPressed: () {
                  setState(() {
                    _selectedRecipeIndices = Set.from(List.generate(_parsedRecipes!.length, (i) => i));
                  });
                },
                child: const Text('Tout sélectionner'),
              ),
            if (_selectedRecipeIndices.isNotEmpty)
              TextButton(
                onPressed: () {
                  setState(() {
                    _selectedRecipeIndices.clear();
                  });
                },
                child: const Text('Tout désélectionner'),
              ),
          ],
        ),
        const SizedBox(height: 12),
        // Liste des recettes avec cases à cocher
        ..._parsedRecipes!.asMap().entries.map((entry) {
          final index = entry.key;
          final recipe = entry.value;
          final isSelected = _selectedRecipeIndices.contains(index);
          
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            elevation: isSelected ? 4 : 1,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                color: isSelected 
                    ? colorScheme.primary 
                    : colorScheme.outline.withOpacity(0.3),
                width: isSelected ? 2 : 1,
              ),
            ),
            child: InkWell(
              onTap: () {
                setState(() {
                  if (_selectedRecipeIndices.contains(index)) {
                    _selectedRecipeIndices.remove(index);
                  } else {
                    _selectedRecipeIndices.add(index);
                  }
                });
              },
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Checkbox(
                          value: isSelected,
                          onChanged: (value) {
                            setState(() {
                              if (value == true) {
                                _selectedRecipeIndices.add(index);
                              } else {
                                _selectedRecipeIndices.remove(index);
                              }
                            });
                          },
                          activeColor: colorScheme.primary,
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppLocalizations.instance.isFrench
                                    ? 'MODE ALIMENTAIRE : ${_getDietDisplayLabel(_loadedDietId, _isAyurvedicKaphaActive)}'
                                    : 'DIET MODE: ${_getDietDisplayLabel(_loadedDietId, _isAyurvedicKaphaActive)}',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.onSurfaceVariant,
                                  letterSpacing: 1.1,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                recipe.info.titre,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.share),
                          onPressed: () => _shareSingleRecipe(recipe),
                          tooltip: 'Partager',
                        ),
                      ],
                    ),
                    if (isSelected) ...[
                      const SizedBox(height: 12),
                      _buildSingleRecipeDisplay(recipe, colorScheme),
                    ],
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ],
    );
  }

  Widget _buildLoadingIndicator() {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 24),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Theme.of(context).colorScheme.primary.withOpacity(0.2),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(
              Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Génération en cours...',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'L\'IA crée vos recettes personnalisées',
            style: TextStyle(
              fontSize: 13,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
