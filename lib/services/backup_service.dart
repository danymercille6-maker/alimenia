// backup_service.dart - Service de sauvegarde manuelle (Export JSON)
// Permet à l'utilisateur d'exporter toutes ses données pour sécurisation

import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';
import 'package:file_picker/file_picker.dart';

/// Service de sauvegarde des données utilisateur
class BackupService {
  /// Exporte toutes les données utilisateur dans un fichier JSON et le partage
  /// 
  /// Retourne true si l'export a réussi, false sinon
  Future<bool> exportUserData() async {
    try {
      debugPrint('📦 Début de l\'export des données utilisateur...');

      // 1. Récupérer les préférences (SharedPreferences)
      final preferencesData = await _exportSharedPreferences();
      debugPrint('✅ Préférences exportées: ${preferencesData.length} clés');

      // 2. Construire le JSON complet
      final backupData = {
        'metadata': {
          'app': 'Alimentia',
          'version': '1.1',
          'date': DateTime.now().toIso8601String(),
          'exported_at': DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.now()),
        },
        'preferences': preferencesData,
        'database': {
          'note': 'Les données de la base de données SQLite sont stockées dans SharedPreferences pour cette version',
        },
      };

      // 3. Convertir en JSON formaté
      final jsonString = const JsonEncoder.withIndent('  ').convert(backupData);
      debugPrint('✅ JSON généré (${jsonString.length} caractères)');

      // 4. Créer le fichier temporaire
      final tempDir = await getTemporaryDirectory();
      final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final fileName = 'alimentia_backup_$timestamp.json';
      final file = File('${tempDir.path}/$fileName');

      // 5. Écrire le JSON dans le fichier
      await file.writeAsString(jsonString);
      debugPrint('✅ Fichier créé: ${file.path}');

      // 6. Partager le fichier
      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Sauvegarde Alimentia - $timestamp',
        subject: 'Sauvegarde de mes données Alimentia',
      );

      debugPrint('✅ Export réussi!');
      return true;
    } catch (e, stackTrace) {
      debugPrint('❌ Erreur lors de l\'export: $e');
      debugPrint('Stack trace: $stackTrace');
      return false;
    }
  }

  /// Exporte toutes les clés importantes de SharedPreferences
  Future<Map<String, dynamic>> _exportSharedPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    final allKeys = prefs.getKeys();
    
    final exportedData = <String, dynamic>{};

    // Liste des clés importantes à exporter
    final importantKeys = [
      // Préférences utilisateur
      'app_language',
      'is_french',
      'user_name',
      'user_email',
      'user_logged_in',
      'user_registered',
      
      // Préférences alimentaires
      'selected_proteins',
      'selected_allergens',
      'number_of_people',
      'number_of_ingredients',
      'recipe_complexity',
      'selected_diet_id',
      'excluded_ingredients',
      
      // Apprentissage et préférences
      'preferences_learning_liked_tags',
      'preferences_learning_disliked_tags',
      'preferences_learning_liked_style_tags',
      'recipe_feedback_memory',
      
      // Nutrition
      'consumed_foods',
      'nutrition_goals',
      'user_profile',
      
      // Autres préférences
      'save_credentials',
      'saved_email',
    ];

    // Exporter les clés importantes
    for (final key in importantKeys) {
      if (allKeys.contains(key)) {
        final value = prefs.get(key);
        if (value != null) {
          // Convertir en format JSON-friendly
          if (value is List<String>) {
            exportedData[key] = value;
          } else if (value is String) {
            exportedData[key] = value;
          } else if (value is bool) {
            exportedData[key] = value;
          } else if (value is int) {
            exportedData[key] = value;
          } else if (value is double) {
            exportedData[key] = value;
          }
        }
      }
    }

    // Exporter aussi toutes les autres clés (au cas où)
    final otherKeys = allKeys.where((key) => !importantKeys.contains(key)).toList();
    if (otherKeys.isNotEmpty) {
      exportedData['_other_keys'] = {};
      for (final key in otherKeys) {
        try {
          final value = prefs.get(key);
          if (value != null) {
            if (value is List<String>) {
              exportedData['_other_keys']![key] = value;
            } else if (value is String) {
              exportedData['_other_keys']![key] = value;
            } else if (value is bool) {
              exportedData['_other_keys']![key] = value;
            } else if (value is int) {
              exportedData['_other_keys']![key] = value;
            } else if (value is double) {
              exportedData['_other_keys']![key] = value;
            }
          }
        } catch (e) {
          debugPrint('⚠️ Erreur lors de l\'export de la clé $key: $e');
        }
      }
    }

    return exportedData;
  }

  /// Restaure les données utilisateur depuis un fichier JSON de sauvegarde
  /// 
  /// Retourne true si la restauration a réussi, false sinon
  Future<bool> restoreUserData() async {
    try {
      debugPrint('📥 Début de la restauration des données...');

      // 1. Sélectionner le fichier
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
        withData: false,
      );

      if (result == null || result.files.single.path == null) {
        debugPrint('⚠️ Aucun fichier sélectionné');
        return false;
      }

      final filePath = result.files.single.path!;
      debugPrint('📄 Fichier sélectionné: $filePath');

      // 2. Lire et valider le fichier
      final file = File(filePath);
      if (!await file.exists()) {
        debugPrint('❌ Le fichier n\'existe pas');
        return false;
      }

      final jsonString = await file.readAsString();
      debugPrint('✅ Fichier lu (${jsonString.length} caractères)');

      // 3. Parser le JSON
      final Map<String, dynamic> backupData;
      try {
        backupData = jsonDecode(jsonString) as Map<String, dynamic>;
      } catch (e) {
        debugPrint('❌ Erreur lors du parsing JSON: $e');
        return false;
      }

      // 4. Valider que c'est bien un backup Alimentia
      if (backupData['metadata'] == null ||
          backupData['metadata']['app'] != 'Alimentia') {
        debugPrint('❌ Ce fichier n\'est pas un backup Alimentia valide');
        return false;
      }

      debugPrint('✅ Fichier valide - App: ${backupData['metadata']['app']}');

      // 5. Restaurer les préférences
      if (backupData['preferences'] != null) {
        await _restoreSharedPreferences(
            backupData['preferences'] as Map<String, dynamic>);
        debugPrint('✅ Préférences restaurées');
      }

      // 6. Restaurer la base de données (si nécessaire dans le futur)
      if (backupData['database'] != null) {
        // Pour l'instant, les données sont dans SharedPreferences
        // Si SQLite est utilisé plus tard, ajouter la restauration ici
        debugPrint('✅ Section database trouvée (pas encore implémentée pour SQLite)');
      }

      debugPrint('✅ Restauration réussie!');
      return true;
    } catch (e, stackTrace) {
      debugPrint('❌ Erreur lors de la restauration: $e');
      debugPrint('Stack trace: $stackTrace');
      return false;
    }
  }

  /// Restaure les préférences depuis les données exportées
  Future<void> _restoreSharedPreferences(
      Map<String, dynamic> preferencesData) async {
    final prefs = await SharedPreferences.getInstance();

    // Vider toutes les préférences actuelles
    await prefs.clear();
    debugPrint('🗑️ Préférences actuelles supprimées');

    // Restaurer les préférences depuis le JSON
    for (final entry in preferencesData.entries) {
      final key = entry.key;
      final value = entry.value;

      try {
        // Ignorer la clé _other_keys pour l'instant (gérer séparément)
        if (key == '_other_keys') {
          if (value is Map<String, dynamic>) {
            // Restaurer les autres clés
            for (final otherEntry in value.entries) {
              await _setPreference(prefs, otherEntry.key, otherEntry.value);
            }
          }
          continue;
        }

        // Restaurer la clé
        await _setPreference(prefs, key, value);
      } catch (e) {
        debugPrint('⚠️ Erreur lors de la restauration de la clé $key: $e');
      }
    }

    debugPrint('✅ ${preferencesData.length} préférences restaurées');
  }

  /// Définit une valeur dans SharedPreferences selon son type
  Future<void> _setPreference(
      SharedPreferences prefs, String key, dynamic value) async {
    if (value is String) {
      await prefs.setString(key, value);
    } else if (value is bool) {
      await prefs.setBool(key, value);
    } else if (value is int) {
      await prefs.setInt(key, value);
    } else if (value is double) {
      await prefs.setDouble(key, value);
    } else if (value is List) {
      // Vérifier que c'est une liste de strings
      if (value.isNotEmpty && value.first is String) {
        await prefs.setStringList(key, List<String>.from(value));
      } else {
        debugPrint('⚠️ Clé $key: liste non-string ignorée');
      }
    } else {
      debugPrint('⚠️ Clé $key: type non supporté (${value.runtimeType})');
    }
  }
}

