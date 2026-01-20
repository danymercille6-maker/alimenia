// preferences_learning_service.dart - Service d'apprentissage des préférences utilisateur
// Mémoire à Long Terme pour l'IA culinaire

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PreferencesLearningService {
  static const String _likedTagsKey = 'preferences_learning_liked_tags';
  static const String _dislikedTagsKey = 'preferences_learning_disliked_tags';
  static const String _likedStyleTagsKey = 'preferences_learning_liked_style_tags';
  static const int _maxTagsPerList = 20; // Limite de tags pour éviter de surcharger le prompt

  /// Apprend des feedbacks utilisateur
  /// 
  /// [isPositive] : true si l'utilisateur a aimé, false s'il a détesté
  /// [tags] : Liste de tags/descripteurs de la recette (ex: ["piquant", "épicé", "curry", "légumes"])
  static Future<void> learnFromFeedback({
    required bool isPositive,
    required List<String> tags,
  }) async {
    if (tags.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    final key = isPositive ? _likedTagsKey : _dislikedTagsKey;
    
    // Récupérer la liste actuelle
    List<String> currentTags = prefs.getStringList(key) ?? [];
    
    // Ajouter les nouveaux tags (en minuscules pour normaliser)
    final normalizedTags = tags.map((tag) => tag.toLowerCase().trim()).where((tag) => tag.isNotEmpty).toList();
    
    for (final tag in normalizedTags) {
      // Éviter les doublons
      if (!currentTags.contains(tag)) {
        currentTags.add(tag);
      }
    }
    
    // Garder uniquement les N derniers tags (FIFO - First In First Out)
    if (currentTags.length > _maxTagsPerList) {
      // Garder les N derniers (les plus récents)
      currentTags = currentTags.sublist(currentTags.length - _maxTagsPerList);
    }
    
    // Sauvegarder
    await prefs.setStringList(key, currentTags);
    
    debugPrint('📚 Apprentissage: ${isPositive ? "AIME" : "ÉVITE"} - Tags ajoutés: ${normalizedTags.join(", ")}');
    debugPrint('📚 Total tags ${isPositive ? "aimés" : "évités"}: ${currentTags.length}');
  }

  /// Retourne un résumé formaté des préférences pour injection dans le prompt LLM
  /// 
  /// Format: "L'utilisateur AIME : [tag1, tag2]. L'utilisateur ÉVITE : [tag3]."
  /// Retourne une string vide si les listes sont vides
  static Future<String> getProfileSummary() async {
    final prefs = await SharedPreferences.getInstance();
    
    final likedTags = prefs.getStringList(_likedTagsKey) ?? [];
    final dislikedTags = prefs.getStringList(_dislikedTagsKey) ?? [];
    
    // Si les deux listes sont vides, retourner une string vide
    if (likedTags.isEmpty && dislikedTags.isEmpty) {
      return '';
    }
    
    // Construire le résumé formaté
    final List<String> summaryParts = [];
    
    if (likedTags.isNotEmpty) {
      summaryParts.add('L\'utilisateur AIME : ${likedTags.join(", ")}.');
    }
    
    if (dislikedTags.isNotEmpty) {
      summaryParts.add('L\'utilisateur ÉVITE : ${dislikedTags.join(", ")}.');
    }
    
    return summaryParts.join(' ');
  }

  /// Réinitialise complètement la mémoire (supprime tous les tags)
  static Future<void> clearMemory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_likedTagsKey);
    await prefs.remove(_dislikedTagsKey);
    await prefs.remove(_likedStyleTagsKey);
    debugPrint('🗑️ Mémoire utilisateur réinitialisée');
  }

  /// Retourne les tags aimés (pour debug/affichage)
  static Future<List<String>> getLikedTags() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_likedTagsKey) ?? [];
  }

  /// Retourne les tags évités (pour debug/affichage)
  static Future<List<String>> getDislikedTags() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_dislikedTagsKey) ?? [];
  }

  // ═══════════════════════════════════════════════════════════════
  // MÉMOIRE DE STYLE (TEXTURES, SAVEURS, MÉTHODES)
  // ═══════════════════════════════════════════════════════════════

  /// Apprend les styles aimés par l'utilisateur
  /// 
  /// [tags] : Liste de tags de style (texture, saveur, méthode)
  /// Exemples : ["Croustillant", "Épicé", "Mijoté", "Crémeux", "Acide", "Réconfortant"]
  static Future<void> learnLikedStyles(List<String> tags) async {
    if (tags.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    
    // Récupérer la liste actuelle
    List<String> currentTags = prefs.getStringList(_likedStyleTagsKey) ?? [];
    
    // Ajouter les nouveaux tags (en minuscules pour normaliser)
    final normalizedTags = tags.map((tag) => tag.toLowerCase().trim()).where((tag) => tag.isNotEmpty).toList();
    
    for (final tag in normalizedTags) {
      // Éviter les doublons
      if (!currentTags.contains(tag)) {
        currentTags.add(tag);
      }
    }
    
    // Garder uniquement les N derniers tags (FIFO - First In First Out)
    if (currentTags.length > _maxTagsPerList) {
      // Garder les N derniers (les plus récents)
      currentTags = currentTags.sublist(currentTags.length - _maxTagsPerList);
    }
    
    // Sauvegarder
    await prefs.setStringList(_likedStyleTagsKey, currentTags);
    
    debugPrint('🎨 Mémoire de Style: Tags ajoutés: ${normalizedTags.join(", ")}');
    debugPrint('🎨 Total tags de style aimés: ${currentTags.length}');
  }

  /// Retourne un résumé formaté des styles préférés pour injection dans le prompt LLM
  /// 
  /// Format: "L'utilisateur aime les textures et styles suivants : [Croustillant, Épicé, Mijoté...]."
  /// Retourne une string vide si la liste est vide
  static Future<String> getStyleProfileSummary() async {
    final prefs = await SharedPreferences.getInstance();
    
    final likedStyleTags = prefs.getStringList(_likedStyleTagsKey) ?? [];
    
    // Si la liste est vide, retourner une string vide
    if (likedStyleTags.isEmpty) {
      return '';
    }
    
    // Capitaliser la première lettre de chaque tag pour l'affichage
    final capitalizedTags = likedStyleTags.map((tag) {
      if (tag.isEmpty) return tag;
      return tag[0].toUpperCase() + tag.substring(1);
    }).toList();
    
    return 'L\'utilisateur aime les textures et styles suivants : ${capitalizedTags.join(", ")}.';
  }

  /// Réinitialise la mémoire de style (supprime tous les tags de style)
  static Future<void> clearStyleMemory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_likedStyleTagsKey);
    debugPrint('🗑️ Mémoire de style réinitialisée');
  }

  /// Retourne les tags de style aimés (pour debug/affichage)
  static Future<List<String>> getLikedStyleTags() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_likedStyleTagsKey) ?? [];
  }
}
