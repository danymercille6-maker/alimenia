// recipe_feedback_manager.dart - Système d'apprentissage des préférences de recettes
// Basé sur le système CategoryManager existant

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

/// Gestionnaire de feedback et d'apprentissage pour les recettes
class RecipeFeedbackManager {
  // ========== SYSTÈME D'APPRENTISSAGE ==========
  
  /// Clé pour stocker la mémoire des rejets dans SharedPreferences
  static String _getMemoryKey() {
    return 'recipe_feedback_memory';
  }

  /// Structure d'un rejet de recette
  static Map<String, dynamic> _createRejectionRecord({
    required String recipeTitle,
    required String reason,
    required List<String> ingredients,
    required String mealType,
    String? additionalNote,
  }) {
    return {
      'title': recipeTitle,
      'reason': reason,
      'ingredients': ingredients,
      'meal_type': mealType,
      'note': additionalNote ?? '',
      'date': DateTime.now().toIso8601String(),
      'pattern': _extractPattern(recipeTitle, ingredients, reason),
    };
  }

  /// Extrait un pattern réutilisable du rejet
  static String _extractPattern(String title, List<String> ingredients, String reason) {
    final titleLower = title.toLowerCase();
    final ingredientsLower = ingredients.map((i) => i.toLowerCase()).toList();
    
    // Patterns communs
    if (reason.contains('pas d\'ingrédient principal') || reason.contains('ingrédient principal')) {
      // Vérifier si c'est une soupe/boisson
      if (titleLower.contains('soupe') || titleLower.contains('eau') || titleLower.contains('infusion')) {
        return 'soupe_sans_ingredient_solide';
      }
      // Vérifier si ce sont seulement des épices
      final hasOnlySpices = ingredientsLower.every((ing) => 
        ing.contains('gingembre') || 
        ing.contains('ail') || 
        ing.contains('basilic') || 
        ing.contains('paprika') || 
        ing.contains('curry') ||
        ing.contains('épice') ||
        ing == 'sel' || 
        ing == 'poivre'
      );
      if (hasOnlySpices && ingredientsLower.any((ing) => ing.contains('eau'))) {
        return 'eau_plus_epices_seulement';
      }
    }
    
    if (reason.contains('inappropriée') || reason.contains('inapproprié')) {
      if (titleLower.contains('infusion') || titleLower.contains('thé') || titleLower.contains('tisane')) {
        return 'infusion_pour_repas';
      }
      if (titleLower.contains('eau aromatisée') || titleLower.contains('eau chaude')) {
        return 'eau_aromatisee_pour_repas';
      }
    }
    
    return 'autre';
  }

  /// Charge la mémoire des rejets
  static Future<List<Map<String, dynamic>>> _loadMemory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final memoryJson = prefs.getString(_getMemoryKey());
      if (memoryJson != null) {
        final decoded = json.decode(memoryJson) as List<dynamic>;
        return decoded.map((item) => item as Map<String, dynamic>).toList();
      }
    } catch (e) {
      debugPrint('Erreur chargement mémoire feedback recettes: $e');
    }
    return [];
  }

  /// Sauvegarde la mémoire des rejets
  static Future<void> _saveMemory(List<Map<String, dynamic>> memory) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // Limiter à 100 rejets pour éviter un fichier trop gros
      final limitedMemory = memory.length > 100 
          ? memory.sublist(memory.length - 100) 
          : memory;
      await prefs.setString(_getMemoryKey(), json.encode(limitedMemory));
    } catch (e) {
      debugPrint('Erreur sauvegarde mémoire feedback recettes: $e');
    }
  }

  /// Apprend un rejet de recette
  static Future<void> learnRejection({
    required String recipeTitle,
    required String reason,
    required List<String> ingredients,
    required String mealType,
    String? additionalNote,
  }) async {
    final memory = await _loadMemory();
    final record = _createRejectionRecord(
      recipeTitle: recipeTitle,
      reason: reason,
      ingredients: ingredients,
      mealType: mealType,
      additionalNote: additionalNote,
    );
    memory.add(record);
    await _saveMemory(memory);
    debugPrint('📚 Apprentissage rejet recette: "$recipeTitle" - Raison: "$reason"');
  }

  /// Analyse les patterns de rejet et génère des règles pour le prompt
  /// LIMITES pour éviter la surcharge du prompt :
  /// - Maximum 4 règles
  /// - Maximum 500 caractères au total
  /// - Priorité aux patterns les plus fréquents
  static Future<List<String>> getLearnedRules() async {
    final memory = await _loadMemory();
    if (memory.isEmpty) return [];

    // Compter les patterns avec leurs dates (priorité aux plus récents)
    final Map<String, int> patternCounts = {};
    final Map<String, DateTime> patternLastSeen = {};
    
    for (final record in memory) {
      final pattern = record['pattern'] as String? ?? 'autre';
      patternCounts[pattern] = (patternCounts[pattern] ?? 0) + 1;
      
      // Garder la date la plus récente pour chaque pattern
      try {
        final dateStr = record['date'] as String?;
        if (dateStr != null) {
          final date = DateTime.parse(dateStr);
          final currentLastSeen = patternLastSeen[pattern];
          if (currentLastSeen == null || date.isAfter(currentLastSeen)) {
            patternLastSeen[pattern] = date;
          }
        }
      } catch (e) {
        // Ignorer les erreurs de parsing de date
      }
    }

    // Générer des règles basées sur les patterns fréquents (au moins 2 occurrences)
    final List<MapEntry<String, String>> ruleCandidates = [];
    
    if ((patternCounts['soupe_sans_ingredient_solide'] ?? 0) >= 2) {
      ruleCandidates.add(const MapEntry('soupe_sans_ingredient_solide', 
        'L\'utilisateur a rejeté plusieurs soupes sans ingrédient solide. Les soupes DOIVENT contenir des légumes, protéines ou féculents.'));
    }
    
    if ((patternCounts['eau_plus_epices_seulement'] ?? 0) >= 2) {
      ruleCandidates.add(const MapEntry('eau_plus_epices_seulement', 
        'L\'utilisateur a rejeté plusieurs recettes eau+épices. TOUJOURS inclure un ingrédient principal solide.'));
    }
    
    if ((patternCounts['infusion_pour_repas'] ?? 0) >= 2) {
      ruleCandidates.add(const MapEntry('infusion_pour_repas', 
        'L\'utilisateur a rejeté plusieurs infusions/thés présentés comme repas. Les infusions sont pour "BOISSON", pas pour les repas.'));
    }
    
    if ((patternCounts['eau_aromatisee_pour_repas'] ?? 0) >= 2) {
      ruleCandidates.add(const MapEntry('eau_aromatisee_pour_repas', 
        'L\'utilisateur a rejeté plusieurs "eaux aromatisées" présentées comme repas. Les eaux aromatisées sont des boissons, pas des plats.'));
    }

    // Trier par fréquence (décroissant) puis par date récente
    ruleCandidates.sort((a, b) {
      final countA = patternCounts[a.key] ?? 0;
      final countB = patternCounts[b.key] ?? 0;
      if (countA != countB) {
        return countB.compareTo(countA); // Plus fréquent en premier
      }
      // Si même fréquence, plus récent en premier
      final dateA = patternLastSeen[a.key];
      final dateB = patternLastSeen[b.key];
      if (dateA != null && dateB != null) {
        return dateB.compareTo(dateA);
      }
      return 0;
    });

    // Appliquer les limites : max 4 règles, max 500 caractères
    final List<String> rules = [];
    int totalChars = 0;
    const int maxRules = 4;
    const int maxTotalChars = 500;

    for (final entry in ruleCandidates) {
      if (rules.length >= maxRules) break;
      
      final ruleText = entry.value;
      final ruleLength = ruleText.length;
      
      // Vérifier si on peut ajouter cette règle sans dépasser la limite
      if (totalChars + ruleLength + 10 <= maxTotalChars) { // +10 pour le formatage
        rules.add(ruleText);
        totalChars += ruleLength + 10;
      } else {
        // Si on ne peut pas ajouter cette règle, on s'arrête
        break;
      }
    }

    return rules;
  }

  /// Obtient les statistiques de feedback
  static Future<Map<String, dynamic>> getStats() async {
    final memory = await _loadMemory();
    final Map<String, int> reasonCounts = {};
    final Map<String, int> patternCounts = {};
    
    for (final record in memory) {
      final reason = record['reason'] as String? ?? 'autre';
      final pattern = record['pattern'] as String? ?? 'autre';
      reasonCounts[reason] = (reasonCounts[reason] ?? 0) + 1;
      patternCounts[pattern] = (patternCounts[pattern] ?? 0) + 1;
    }
    
    return {
      'total_rejections': memory.length,
      'reason_counts': reasonCounts,
      'pattern_counts': patternCounts,
    };
  }

  /// Efface toute la mémoire (pour reset)
  static Future<void> clearMemory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_getMemoryKey());
      debugPrint('🗑️ Mémoire feedback recettes effacée');
    } catch (e) {
      debugPrint('Erreur effacement mémoire feedback: $e');
    }
  }
}

