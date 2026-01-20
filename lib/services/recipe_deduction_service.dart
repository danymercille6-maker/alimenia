// recipe_deduction_service.dart
// Service pour déduire automatiquement les ingrédients de l'inventaire lorsqu'une recette est utilisée
// LOGIQUE MAGIQUE ALIMENIA : Scan → Inventaire → Recette → Déduction Automatique

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../pages/inventory/base_storage_page.dart';
import '../pages/recipes/generateur_ia.dart';

/// Représente une déduction d'ingrédient
class IngredientDeduction {
  final String name;
  final double quantityRequested; // Quantité demandée par la recette
  final double quantityDeducted; // Quantité réellement déduite
  final String unit;
  final String storageKey; // Où était stocké l'ingrédient
  final bool wasSufficient; // True si la quantité disponible était suffisante

  IngredientDeduction({
    required this.name,
    required this.quantityRequested,
    required this.quantityDeducted,
    required this.unit,
    required this.storageKey,
    required this.wasSufficient,
  });

  Map<String, dynamic> toMap() => {
        'name': name,
        'quantityRequested': quantityRequested,
        'quantityDeducted': quantityDeducted,
        'unit': unit,
        'storageKey': storageKey,
        'wasSufficient': wasSufficient,
      };

  factory IngredientDeduction.fromMap(Map<String, dynamic> map) => IngredientDeduction(
        name: map['name'] ?? '',
        quantityRequested: (map['quantityRequested'] as num).toDouble(),
        quantityDeducted: (map['quantityDeducted'] as num).toDouble(),
        unit: map['unit'] ?? '',
        storageKey: map['storageKey'] ?? '',
        wasSufficient: map['wasSufficient'] ?? false,
      );
}

/// Représente une entrée dans l'historique de déduction
class RecipeDeductionHistory {
  final DateTime date;
  final String recipeTitle;
  final int portionsUsed; // Nombre de portions réellement faites
  final int portionsRecipe; // Nombre de portions de la recette originale
  final List<IngredientDeduction> ingredientsDeducted;

  RecipeDeductionHistory({
    required this.date,
    required this.recipeTitle,
    required this.portionsUsed,
    required this.portionsRecipe,
    required this.ingredientsDeducted,
  });

  Map<String, dynamic> toMap() => {
        'date': date.toIso8601String(),
        'recipeTitle': recipeTitle,
        'portionsUsed': portionsUsed,
        'portionsRecipe': portionsRecipe,
        'ingredientsDeducted': ingredientsDeducted.map((ing) => ing.toMap()).toList(),
      };

  factory RecipeDeductionHistory.fromMap(Map<String, dynamic> map) => RecipeDeductionHistory(
        date: DateTime.tryParse(map['date'] ?? '') ?? DateTime.now(),
        recipeTitle: map['recipeTitle'] ?? '',
        portionsUsed: map['portionsUsed'] ?? 1,
        portionsRecipe: map['portionsRecipe'] ?? 1,
        ingredientsDeducted: (map['ingredientsDeducted'] as List<dynamic>?)
                ?.map((ing) => IngredientDeduction.fromMap(ing as Map<String, dynamic>))
                .toList() ??
            [],
      );
}

/// Résultat d'une opération de déduction
class DeductionResult {
  final bool success;
  final List<String> logs; // Messages de succès (ex: "-200g Farine")
  final List<String> warnings; // Messages d'erreur (ex: "Lait non trouvé" ou "Unité incompatible")

  DeductionResult({
    required this.success,
    required this.logs,
    required this.warnings,
  });
}

/// Service pour gérer la déduction d'ingrédients depuis les recettes
/// LOGIQUE MAGIQUE : Déduction automatique proportionnelle selon les portions cuisinées
class RecipeDeductionService {
  static const String _historyKey = 'recipe_deduction_history';

  // Variable temporaire pour stocker les déductions de la dernière opération (pour l'historique)
  static List<IngredientDeduction>? _lastDeductions;

  // Clés de stockage des inventaires
  static const List<String> _storageKeys = [
    'ingredients_frigo',
    'ingredients_gardemanger',
    'ingredients_epices',
  ];
  
  /// Récupère les déductions détaillées de la dernière opération (pour l'historique)
  static List<IngredientDeduction>? getLastDeductions() => _lastDeductions;

  /// 🎯 MÉTHODE PRINCIPALE : Déduit les ingrédients d'une recette de l'inventaire
  /// 
  /// [recipe] : La recette avec ses ingrédients (RecipeData)
  /// [portionsCooked] : Nombre de portions réellement cuisinées/mangées
  /// 
  /// Retourne un DeductionResult avec les détails de la déduction
  static Future<DeductionResult> deductRecipeIngredients({
    required RecipeData recipe,
    required int portionsCooked,
  }) async {
    final logs = <String>[]; // Messages de succès (ex: "-200g Farine")
    final warnings = <String>[]; // Messages d'erreur
    final deductionsForHistory = <IngredientDeduction>[]; // Pour l'historique uniquement

    try {
      // 1. CALCUL DU FACTEUR DE DÉDUCTION (Règle de Trois)
      final portionsRecette = _parsePortions(recipe.info.portions);
      if (portionsRecette <= 0) {
        return DeductionResult(
          success: false,
          logs: [],
          warnings: ['Nombre de portions invalide dans la recette'],
        );
      }

      // Ratio = portionsCooked / portionsRecette
      // Ex: Recette pour 4, cuisiné pour 2 -> Ratio 0.5
      final ratio = portionsCooked / portionsRecette;
      debugPrint('🎯 LOGIQUE MAGIQUE: Ratio de déduction = $portionsCooked / $portionsRecette = $ratio');

      // 2. PARSING INTELLIGENT DES INGRÉDIENTS
      // Récupérer tous les ingrédients de la recette (sections + accompagnement)
      final allIngredients = <IngredientItem>[];
      for (final section in recipe.ingredientsSections) {
        allIngredients.addAll(section.items);
      }
      if (recipe.accompagnement != null) {
        allIngredients.addAll(recipe.accompagnement!.ingredients);
      }

      // 3. TRAITER CHAQUE INGRÉDIENT
      for (final recipeIngredient in allIngredients) {
        // 🎯 PARSING AMÉLIORÉ : Essayer d'extraire quantité, unité et nom depuis le texte complet
        String name = recipeIngredient.nom.trim();
        String quantityText = recipeIngredient.quantite.trim();
        
        // Si le nom est vide ou trop court, essayer d'extraire depuis la quantité
        if (name.isEmpty || name.length < 2) {
          // Pattern pour extraire nom depuis "quantité unité de nom"
          final namePattern = RegExp(r"(?:de|d')\s*([a-zàâäéèêëîïôùûüç\s]+)$", caseSensitive: false);
          final nameMatch = namePattern.firstMatch(quantityText);
          if (nameMatch != null) {
            name = nameMatch.group(1)?.trim() ?? recipeIngredient.nom.trim();
          }
        }
        
        // Parser la quantité depuis le texte (ex: "200g", "5 unité de cumin")
        final parsed = _parseIngredientText(quantityText);
        if (parsed == null) {
          warnings.add('${name.isNotEmpty ? name : recipeIngredient.nom} - Impossible de parser la quantité: $quantityText');
          debugPrint('⚠️ Échec parsing: nom="$name", quantite="$quantityText"');
          continue;
        }

        double quantity = parsed['quantity'] as double;
        String unit = parsed['unit'] as String;
        
        // S'assurer que le nom n'est pas vide
        if (name.isEmpty) {
          name = recipeIngredient.nom.trim();
        }
        
        if (name.isEmpty) {
          warnings.add('Ingrédient sans nom: $quantityText');
          continue;
        }

        // Appliquer le ratio de déduction
        double quantityToDeduct = quantity * ratio;
        
        // 🥚 LOGIQUE SPÉCIALE POUR LES ŒUFS : On ne peut pas couper un œuf en deux !
        // Arrondir vers le haut pour les œufs (ex: 0.5 œuf → 1 œuf, 1.3 œuf → 2 œufs)
        final normalizedName = _normalizeIngredientName(name);
        final normalizedUnit = _normalizeUnit(unit);
        if (_isEgg(normalizedName, normalizedUnit)) {
          quantityToDeduct = quantityToDeduct.ceilToDouble();
          debugPrint('🥚 Œuf détecté: Arrondi vers le haut ${quantity * ratio} → $quantityToDeduct');
        }
        
        debugPrint('🔍 Recherche: "$name" (quantité: $quantity $unit, à déduire: $quantityToDeduct $unit)');

        // 4. RECHERCHE DANS L'INVENTAIRE (MATCHING FLOU AMÉLIORÉ)
        final matchResult = await _findMatchingIngredient(name, _storageKeys);
        if (matchResult == null) {
          warnings.add('$name ($quantityText) - Non trouvé dans l\'inventaire');
          debugPrint('❌ Échec recherche: "$name" non trouvé');
          continue;
        }

        final inventoryIngredient = matchResult['ingredient'] as Ingredient;
        final storageKey = matchResult['storageKey'] as String;

        // 5. ACTION DE DÉDUCTION AVEC GESTION DES UNITÉS
        final deductionResult = await _deductIngredient(
          inventoryIngredient,
          quantityToDeduct,
          unit,
          storageKey,
        );

        if (deductionResult['success'] as bool) {
          final deductedQuantity = deductionResult['quantityDeducted'] as double;
          final finalUnit = deductionResult['unit'] as String;
          final wasSufficient = deductionResult['wasSufficient'] as bool;

          // Ajouter un log de succès (ex: "-200g Farine")
          logs.add('-${deductedQuantity.toStringAsFixed(1)}$finalUnit ${inventoryIngredient.name}');

          // Créer aussi un IngredientDeduction pour l'historique
          deductionsForHistory.add(IngredientDeduction(
            name: inventoryIngredient.name,
            quantityRequested: quantityToDeduct,
            quantityDeducted: deductedQuantity,
            unit: finalUnit,
            storageKey: storageKey,
            wasSufficient: wasSufficient,
          ));

          if (!wasSufficient) {
            warnings.add('${recipeIngredient.nom} - Quantité insuffisante (demandé: ${quantityToDeduct.toStringAsFixed(2)} $unit, disponible: ${inventoryIngredient.quantity} ${inventoryIngredient.unit})');
          }
    } else {
          // Erreur de déduction (unité incompatible, etc.)
          final errorMsg = deductionResult['error'] as String? ?? 'Erreur inconnue';
          warnings.add('${recipeIngredient.nom} - $errorMsg');
        }
      }

      // Stocker les déductions pour l'historique
      _lastDeductions = deductionsForHistory;
      
      return DeductionResult(
        success: logs.isNotEmpty, // true si au moins 1 ingrédient a été déduit
        logs: logs,
        warnings: warnings,
      );
    } catch (e, stackTrace) {
      debugPrint('❌ Erreur lors de la déduction: $e');
      debugPrint('Stack trace: $stackTrace');
      _lastDeductions = deductionsForHistory; // Stocker même en cas d'erreur partielle
      return DeductionResult(
        success: false,
        logs: logs,
        warnings: [...warnings, 'Erreur système: ${e.toString()}'],
      );
    }
  }

  /// Parse le texte d'un ingrédient pour extraire quantité, unité et nom
  /// Exemple: "- 200g de Farine" → {quantity: 200.0, unit: "g"}
  /// Exemple: "- 2 cuillères à soupe de miel" → {quantity: 2.0, unit: "cuillère à soupe"}
  /// Exemple: "5 unité de cumin" → {quantity: 5.0, unit: "unité"}
  static Map<String, dynamic>? _parseIngredientText(String ingredientText) {
    final text = ingredientText.trim();
    if (text.isEmpty) return null;

    // Nettoyer le texte (enlever les tirets et autres caractères de début)
    String cleanText = text.replaceFirst(RegExp(r'^[-•\s]+'), '').trim();
    
    // Pattern amélioré pour extraire quantité et unité (mais pas le nom)
    // Supporte: "200g", "2 cuillères", "1/2 tasse", "500 ml", "5 unité de cumin"
    final patterns = [
      // Pattern 1: Nombre décimal + unité simple (ex: "200g", "500ml", "1.5 kg")
      RegExp(r'^(\d+\.?\d*)\s*(g|kg|ml|l|L|gousse|gousses|cuillère|cuillères|tasse|tasses|pièce|pièces|unité|unités)\b', caseSensitive: false),
      // Pattern 2: Nombre décimal + unité + "de" + nom (ex: "5 unité de cumin")
      RegExp(r'^(\d+\.?\d*)\s*([a-zàâäéèêëîïôùûüç\s]+?)(?:\s+de\s|$)', caseSensitive: false),
      // Pattern 3: Fraction + unité (ex: "1/2 tasse", "3/4 cuillère")
      RegExp(r'^(\d+)\s*/\s*(\d+)\s*([a-zàâäéèêëîïôùûüç\s]+?)(?:\s+de\s|$)', caseSensitive: false),
    ];

    for (final pattern in patterns) {
      final match = pattern.firstMatch(cleanText.toLowerCase());
      if (match != null) {
        double quantity;
        String unit;

        if (match.groupCount == 2) {
          // Pattern 1 ou 2: nombre décimal
          quantity = double.tryParse(match.group(1) ?? '0') ?? 0.0;
          unit = match.group(2)?.trim() ?? '';
        } else if (match.groupCount == 3) {
          // Pattern 3: fraction
          final numerator = int.tryParse(match.group(1) ?? '0') ?? 0;
          final denominator = int.tryParse(match.group(2) ?? '1') ?? 1;
          quantity = numerator / denominator;
          unit = match.group(3)?.trim() ?? '';
        } else {
          continue;
        }

        if (quantity > 0 && unit.isNotEmpty) {
          // Nettoyer l'unité (enlever les mots après "de")
          unit = unit.split(RegExp(r'\s+de\s+'))[0].trim();
          // Normaliser l'unité
    unit = _normalizeUnit(unit);
    return {'quantity': quantity, 'unit': unit};
        }
      }
    }

    // Si aucun pattern ne correspond, essayer d'extraire juste un nombre
    final numberMatch = RegExp(r'(\d+\.?\d*)').firstMatch(cleanText);
    if (numberMatch != null) {
      final quantity = double.tryParse(numberMatch.group(1) ?? '0') ?? 0.0;
      return {'quantity': quantity, 'unit': 'unité'};
    }

    return null;
  }

  /// Normalise les unités communes
  static String _normalizeUnit(String unit) {
    unit = unit.toLowerCase().trim();

    // Unités de poids
    if (unit.contains('kg') || unit.contains('kilogramme')) return 'kg';
    if (unit.contains('g') && !unit.contains('gousse')) return 'g';

    // Unités de volume
    if (unit.contains('l') || unit.contains('litre')) return 'L';
    if (unit.contains('ml') || unit.contains('millilitre')) return 'ml';
    if (unit.contains('tasse')) return 'tasse(s)';
    if (unit.contains('c. à soupe') || unit.contains('cuillère à soupe') || unit.contains('càs') || unit.contains('cas')) {
      return 'c. à soupe';
    }
    if (unit.contains('c. à thé') || unit.contains('cuillère à thé') || unit.contains('càt') || unit.contains('cat')) {
      return 'c. à thé';
    }
    if (unit.contains('cuillère')) return 'cuillère(s)';

    // Unités de compte
    if (unit.contains('gousse')) return 'gousse(s)';
    if (unit.contains('tranche')) return 'tranche(s)';
    if (unit.contains('filet')) return 'filet(s)';
    if (unit.contains('steak')) return 'steak(s)';
    if (unit.contains('poitrine')) return 'poitrine(s)';
    if (unit.contains('moyenne')) return 'moyenne(s)';
    if (unit.contains('tête')) return 'tête';
    if (unit.contains('œuf') || unit.contains('oeuf')) return 'pièce(s)';
    if (unit.contains('pièce')) return 'pièce(s)';
    // Normaliser "unité" et "unités" en "unité"
    if (unit == 'unité' || unit == 'unités') return 'unité';

    // Par défaut
    if (unit.isEmpty) return 'unité';
    return unit;
  }

  /// 🎯 RECHERCHE DANS L'INVENTAIRE AVEC MATCHING FLOU AMÉLIORÉ
  /// 
  /// Recherche flexible qui ignore :
  /// - Les accents (é = e)
  /// - Les pluriels (Oeufs = Oeuf)
  /// - La casse (FARINE = farine)
  /// - Les mots partiels (cumin = cu min = min)
  /// 
  /// Retourne {ingredient: Ingredient, storageKey: String} ou null si non trouvé
  static Future<Map<String, dynamic>?> _findMatchingIngredient(
    String ingredientName,
    List<String> storageKeys,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final normalizedSearchName = _normalizeIngredientName(ingredientName);

    // Extraire les mots clés importants (ignorer les mots courts comme "de", "le", "la")
    final searchWords = normalizedSearchName
        .split(RegExp(r'\s+'))
        .where((word) => word.length >= 2)
        .toList();

    debugPrint('🔍 Recherche: "$ingredientName" (normalisé: "$normalizedSearchName", mots: $searchWords)');

    // Premier passage : recherche exacte ou contient
    for (final storageKey in storageKeys) {
      final itemsJson = prefs.getStringList(storageKey) ?? [];
      for (final itemJson in itemsJson) {
        try {
          final itemData = json.decode(itemJson) as Map<String, dynamic>;
          final ingredient = Ingredient.fromJson(itemData);
          final normalizedItemName = _normalizeIngredientName(ingredient.name);
          final itemWords = normalizedItemName
              .split(RegExp(r'\s+'))
              .where((word) => word.length >= 2)
              .toList();

          // Matching exact
          if (normalizedItemName == normalizedSearchName) {
            debugPrint('  ✅ Trouvé (exact): "${ingredient.name}" dans $storageKey');
            return {
              'ingredient': ingredient,
              'storageKey': storageKey,
            };
          }
          
          // Matching contient (un contient l'autre)
          if (normalizedItemName.contains(normalizedSearchName) ||
              normalizedSearchName.contains(normalizedItemName)) {
            debugPrint('  ✅ Trouvé (contient): "${ingredient.name}" dans $storageKey');
            return {
              'ingredient': ingredient,
              'storageKey': storageKey,
            };
          }
          
          // Matching par mots : si au moins un mot important correspond
          if (searchWords.isNotEmpty && itemWords.isNotEmpty) {
            bool hasMatchingWord = false;
            for (final searchWord in searchWords) {
              for (final itemWord in itemWords) {
                if (itemWord.contains(searchWord) || searchWord.contains(itemWord)) {
                  // Vérifier que le mot fait au moins 3 caractères pour éviter les faux positifs
                  if (searchWord.length >= 3 || itemWord.length >= 3) {
                    hasMatchingWord = true;
                    break;
                  }
                }
              }
              if (hasMatchingWord) break;
            }
            
            if (hasMatchingWord) {
              debugPrint('  ✅ Trouvé (mots): "${ingredient.name}" dans $storageKey');
              return {
                'ingredient': ingredient,
                'storageKey': storageKey,
              };
            }
          }
        } catch (e) {
          debugPrint('⚠️ Erreur parsing item: $e');
        }
      }
    }

    debugPrint('  ❌ Non trouvé: "$ingredientName" (cherché dans ${storageKeys.length} catégories)');
    return null;
  }

  /// Vérifie si un ingrédient est un œuf (matching flou)
  /// Prend en compte : "oeuf", "œuf", "oeufs", "œufs", "egg", etc.
  static bool _isEgg(String normalizedName, String normalizedUnit) {
    // Vérifier dans le nom normalisé
    final eggKeywords = ['oeuf', 'egg'];
    for (final keyword in eggKeywords) {
      if (normalizedName.contains(keyword)) {
        return true;
      }
    }
    
    // Vérifier dans l'unité (certaines recettes peuvent utiliser "1 pièce d'œuf")
    // Mais l'unité normalisée devrait déjà être "pièce(s)" ou "unité"
    // Donc on se base principalement sur le nom
    
    return false;
  }

  /// Normalise un nom d'ingrédient pour la comparaison (matching flou)
  /// - Enlève les accents (é → e)
  /// - Enlève les pluriels à la fin (oeufs → oeuf)
  /// - Lowercase et trim
  static String _normalizeIngredientName(String name) {
    var normalized = name
        .toLowerCase()
        .trim()
        // Normaliser les caractères spéciaux
        .replaceAll('œ', 'oe')
        .replaceAll('æ', 'ae')
        .replaceAll(RegExp(r'[àáâãäå]'), 'a')
        .replaceAll(RegExp(r'[èéêë]'), 'e')
        .replaceAll(RegExp(r'[ìíîï]'), 'i')
        .replaceAll(RegExp(r'[òóôõö]'), 'o')
        .replaceAll(RegExp(r'[ùúûü]'), 'u')
        .replaceAll(RegExp(r'[ç]'), 'c')
        .replaceAll(RegExp(r'[ñ]'), 'n')
        // Enlever la ponctuation
        .replaceAll(RegExp(r'[^\w\s]'), ' ')
        // Normaliser les espaces
        .replaceAll(RegExp(r'\s+'), ' ');

    // Enlever les pluriels communs à la fin
    final pluralPatterns = [
      RegExp(r's$'), // "oeufs" → "oeuf"
      RegExp(r'x$'), // "choux" → "chou"
      RegExp(r'aux$'), // "trousseaux" → "trousseau"
    ];

    for (final pattern in pluralPatterns) {
      if (pattern.hasMatch(normalized) && normalized.length > 3) {
        normalized = normalized.replaceFirst(pattern, '');
        break; // Un seul pattern à la fois
      }
    }

    return normalized.trim();
  }

  /// Déduit une quantité d'un ingrédient dans l'inventaire
  /// Gère les conversions d'unités et la suppression si quantité = 0
  static Future<Map<String, dynamic>> _deductIngredient(
    Ingredient inventoryIngredient,
    double quantityToDeduct,
    String requestedUnit,
    String storageKey,
  ) async {
    try {
      // Convertir les unités si nécessaire
      final conversionResult = _convertUnits(
        quantityToDeduct,
          requestedUnit,
        inventoryIngredient.quantity,
        inventoryIngredient.unit,
      );

      if (conversionResult['success'] != true) {
        return {
          'success': false,
          'error': 'Unités incompatibles: $requestedUnit vs ${inventoryIngredient.unit}',
        };
      }

      final convertedQuantity = conversionResult['quantity'] as double;
        final finalUnit = conversionResult['unit'] as String;

      // Vérifier si quantité suffisante
      final wasSufficient = inventoryIngredient.quantity >= convertedQuantity;
      final quantityToDeductFinal = wasSufficient
          ? convertedQuantity
          : inventoryIngredient.quantity; // Déduire seulement ce qui est disponible

      // Mettre à jour l'inventaire
      final prefs = await SharedPreferences.getInstance();
      final itemsJson = prefs.getStringList(storageKey) ?? [];
      final normalizedIngredientName = _normalizeIngredientName(inventoryIngredient.name);
      bool found = false;

      for (int i = 0; i < itemsJson.length; i++) {
        try {
          final itemData = json.decode(itemsJson[i]) as Map<String, dynamic>;
          final item = Ingredient.fromJson(itemData);

          // Match par nom normalisé
          if (_normalizeIngredientName(item.name) == normalizedIngredientName &&
              item.quantity == inventoryIngredient.quantity &&
              item.unit == inventoryIngredient.unit) {
            // Déduire la quantité
            final newQuantity = (item.quantity - quantityToDeductFinal).clamp(0.0, double.infinity);

            if (newQuantity <= 0) {
              // Supprimer l'ingrédient si quantité = 0
              itemsJson.removeAt(i);
              debugPrint('  🗑️ Supprimé: ${item.name} (quantité = 0)');
            } else {
              // Mettre à jour la quantité
              item.quantity = newQuantity;
              itemsJson[i] = json.encode(item.toJson());
              debugPrint('  ✅ Mis à jour: ${item.name} → ${newQuantity.toStringAsFixed(2)} ${item.unit}');
            }

            await prefs.setStringList(storageKey, itemsJson);
            found = true;
            break;
          }
        } catch (e) {
          debugPrint('⚠️ Erreur lors de la déduction: $e');
        }
      }

      if (!found) {
        return {
          'success': false,
          'error': 'Ingrédient non trouvé dans l\'inventaire pour mise à jour',
        };
      }

      return {
        'success': true,
        'quantityDeducted': quantityToDeductFinal,
        'unit': finalUnit,
        'wasSufficient': wasSufficient,
      };
    } catch (e) {
      return {
        'success': false,
        'error': 'Erreur lors de la déduction: $e',
      };
    }
  }

  /// Convertit les unités pour permettre la déduction
  /// Supporte: kg ↔ g, L ↔ ml, tasse(s) ↔ L/ml
  static Map<String, dynamic> _convertUnits(
    double requestedQuantity,
    String requestedUnit,
    double inventoryQuantity,
    String inventoryUnit,
  ) {
    final normalizedRequested = _normalizeUnit(requestedUnit);
    final normalizedInventory = _normalizeUnit(inventoryUnit);

    // Si unités identiques, pas de conversion
    if (normalizedRequested == normalizedInventory) {
      return {
        'success': true,
        'quantity': requestedQuantity,
        'unit': normalizedInventory,
      };
    }

    // Conversion kg ↔ g
    if (normalizedRequested == 'kg' && normalizedInventory == 'g') {
      return {
        'success': true,
        'quantity': requestedQuantity * 1000, // kg → g
        'unit': 'g',
      };
    }
    if (normalizedRequested == 'g' && normalizedInventory == 'kg') {
      return {
        'success': true,
        'quantity': requestedQuantity / 1000, // g → kg
        'unit': 'kg',
      };
    }

    // Conversion L ↔ ml
    if (normalizedRequested == 'L' && normalizedInventory == 'ml') {
      return {
        'success': true,
        'quantity': requestedQuantity * 1000, // L → ml
        'unit': 'ml',
      };
    }
    if (normalizedRequested == 'ml' && normalizedInventory == 'L') {
      return {
        'success': true,
        'quantity': requestedQuantity / 1000, // ml → L
        'unit': 'L',
      };
    }

    // Conversion tasse(s) ↔ L/ml
    // 1 tasse = 250ml = 0.25L (standard culinaire)
    if (normalizedRequested.contains('tasse') && normalizedInventory == 'L') {
      return {
        'success': true,
        'quantity': requestedQuantity * 0.25, // tasse → L
        'unit': 'L',
      };
    }
    if (normalizedRequested.contains('tasse') && normalizedInventory == 'ml') {
      return {
        'success': true,
        'quantity': requestedQuantity * 250, // tasse → ml
        'unit': 'ml',
      };
    }
    if (normalizedRequested == 'L' && normalizedInventory.contains('tasse')) {
      return {
        'success': true,
        'quantity': requestedQuantity / 0.25, // L → tasse
        'unit': normalizedInventory,
      };
    }
    if (normalizedRequested == 'ml' && normalizedInventory.contains('tasse')) {
      return {
        'success': true,
        'quantity': requestedQuantity / 250, // ml → tasse
        'unit': normalizedInventory,
      };
    }

    // Conversion entre unités de comptage équivalentes
    // "unité", "unités", "pièce(s)", "pièce" sont équivalents
    final countingUnits = ['poitrine(s)', 'moyenne(s)', 'moyennes', 'moyenne', 'pièce(s)', 'pièce', 'unité', 'unités', 'gousse(s)', 'tranche(s)', 'filet(s)', 'steak(s)', 'tête'];
    final genericCountingUnits = ['pièce(s)', 'pièce', 'unité', 'unités'];
    
    // Si les deux sont des unités de comptage génériques, on les considère équivalentes
    final isRequestedGenericCounting = genericCountingUnits.contains(normalizedRequested);
    final isInventoryGenericCounting = genericCountingUnits.contains(normalizedInventory);
    
    if (isRequestedGenericCounting && isInventoryGenericCounting) {
      // Conversion 1:1 entre unités de comptage génériques
      return {
        'success': true,
        'quantity': requestedQuantity,
        'unit': normalizedInventory,
      };
    }
    
    // Si les deux sont des unités de comptage spécifiques identiques, on les accepte
    if (countingUnits.contains(normalizedRequested) && 
        countingUnits.contains(normalizedInventory) &&
        normalizedRequested == normalizedInventory) {
      return {
        'success': true,
        'quantity': requestedQuantity,
        'unit': normalizedInventory,
      };
    }

    // Pour les unités de comptage vs poids/volume, on accepte sans conversion
    // car on ne peut pas convertir de manière fiable
    final weightUnits = ['kg', 'g'];
    final volumeUnits = ['L', 'ml', 'tasse(s)', 'cuillère(s)', 'c. à soupe', 'c. à thé'];
    
    final isRequestedCounting = countingUnits.contains(normalizedRequested);
    final isInventoryCounting = countingUnits.contains(normalizedInventory);
    final isRequestedWeight = weightUnits.contains(normalizedRequested);
    final isInventoryWeight = weightUnits.contains(normalizedInventory);
    final isRequestedVolume = volumeUnits.contains(normalizedRequested);
    final isInventoryVolume = volumeUnits.contains(normalizedInventory);

    // Si une unité est de comptage et l'autre de poids/volume, on accepte sans conversion
    // (on considère que l'utilisateur doit gérer manuellement)
    if ((isRequestedCounting && (isInventoryWeight || isInventoryVolume)) ||
        (isInventoryCounting && (isRequestedWeight || isRequestedVolume))) {
      // Accepter sans conversion - l'utilisateur devra ajuster manuellement
      return {
        'success': true,
        'quantity': requestedQuantity,
        'unit': normalizedInventory,
      };
    }

    // Unités incompatibles
    return {
      'success': false,
      'quantity': requestedQuantity,
      'unit': normalizedRequested,
    };
  }

  /// Parse le nombre de portions depuis une string (ex: "4 portions", "2 personnes")
  static int _parsePortions(String portionsString) {
    final numberPattern = RegExp(r'(\d+)');
    final match = numberPattern.firstMatch(portionsString);
    if (match != null) {
      return int.tryParse(match.group(1) ?? '1') ?? 1;
    }
    return 1; // Par défaut 1 portion
  }

  /// Ajoute une entrée à l'historique
  static Future<void> addToHistory(RecipeDeductionHistory history) async {
    final prefs = await SharedPreferences.getInstance();
    final historyList = await getHistory();
    historyList.add(history);

    // Garder seulement les 100 dernières entrées
    if (historyList.length > 100) {
      historyList.removeRange(0, historyList.length - 100);
    }

    final historyJson = historyList.map((h) => json.encode(h.toMap())).toList();
    await prefs.setStringList(_historyKey, historyJson);
  }

  /// Récupère l'historique complet
  static Future<List<RecipeDeductionHistory>> getHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final historyJson = prefs.getStringList(_historyKey) ?? [];
    return historyJson
        .map((json) => RecipeDeductionHistory.fromMap(jsonDecode(json) as Map<String, dynamic>))
        .toList();
  }

  /// Récupère la dernière déduction
  static Future<RecipeDeductionHistory?> getLastDeduction() async {
    final history = await getHistory();
    if (history.isEmpty) return null;
    return history.last;
  }

  /// Annule la dernière déduction (remet les ingrédients dans l'inventaire)
  static Future<bool> undoLastDeduction() async {
    final lastDeduction = await getLastDeduction();
    if (lastDeduction == null) return false;

    final history = await getHistory();
    if (history.isEmpty) return false;
    
    // Annuler la dernière déduction (index = history.length - 1)
    return await undoDeductionAtIndex(history.length - 1);
  }

  /// Annule une déduction spécifique par son index dans l'historique (remet les ingrédients dans l'inventaire)
  /// [index] : Index de la déduction dans l'historique (0 = plus ancienne, length-1 = plus récente)
  static Future<bool> undoDeductionAtIndex(int index) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final history = await getHistory();
      
      if (index < 0 || index >= history.length) {
        debugPrint('❌ Index invalide pour annuler la déduction: $index (historique: ${history.length} entrées)');
        return false;
      }

      final deductionToUndo = history[index];

      // Remettre chaque ingrédient dans l'inventaire
      for (final deduction in deductionToUndo.ingredientsDeducted.reversed) {
        final itemsJson = prefs.getStringList(deduction.storageKey) ?? [];

        // Chercher si l'ingrédient existe encore
        bool found = false;
        for (int i = 0; i < itemsJson.length; i++) {
          try {
            final itemData = json.decode(itemsJson[i]) as Map<String, dynamic>;
            final item = Ingredient.fromJson(itemData);

            if (_normalizeIngredientName(item.name) == _normalizeIngredientName(deduction.name)) {
              // Ajouter la quantité déduite
              item.quantity += deduction.quantityDeducted;
              itemsJson[i] = json.encode(item.toJson());
              debugPrint('  ✅ Restauré: ${item.name} → ${item.quantity.toStringAsFixed(2)} ${item.unit}');
              found = true;
              break;
            }
          } catch (e) {
            debugPrint('⚠️ Erreur lors de l\'annulation: $e');
          }
        }

        // Si l'ingrédient n'existe plus, le recréer
        if (!found) {
          final restoredIngredient = Ingredient(
            name: deduction.name,
            quantity: deduction.quantityDeducted,
            unit: deduction.unit,
            purchaseDate: DateTime.now(),
          );
          itemsJson.add(json.encode(restoredIngredient.toJson()));
          debugPrint('  ✅ Recréé: ${restoredIngredient.name} → ${restoredIngredient.quantity.toStringAsFixed(2)} ${restoredIngredient.unit}');
        }

        await prefs.setStringList(deduction.storageKey, itemsJson);
      }

      // Retirer l'entrée de l'historique
      history.removeAt(index);
        final historyJson = history.map((h) => json.encode(h.toMap())).toList();
        await prefs.setStringList(_historyKey, historyJson);

      debugPrint('✅ Déduction annulée avec succès (index: $index, recette: ${deductionToUndo.recipeTitle})');
      return true;
    } catch (e) {
      debugPrint('❌ Erreur lors de l\'annulation de la déduction: $e');
      return false;
    }
  }
}
