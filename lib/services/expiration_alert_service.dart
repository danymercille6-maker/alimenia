// expiration_alert_service.dart - Service pour gérer les alertes de péremption

import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../pages/inventory/base_storage_page.dart';

/// Modèle pour une alerte de péremption
class ExpirationAlert {
  final Ingredient ingredient;
  final String storageKey;
  final int daysUntilExpiration;
  final ExpirationStatus status;

  ExpirationAlert({
    required this.ingredient,
    required this.storageKey,
    required this.daysUntilExpiration,
    required this.status,
  });
}

/// Service pour gérer les alertes de péremption
class ExpirationAlertService {
  /// Récupère toutes les alertes de péremption depuis tous les inventaires
  static Future<List<ExpirationAlert>> getAllAlerts() async {
    final List<ExpirationAlert> alerts = [];
    
    // Vérifier les 3 types d'inventaires
    final storageKeys = [
      'ingredients_frigo',
      'ingredients_gardemanger',
      'epices',
    ];

    for (final storageKey in storageKeys) {
      final items = await _loadItemsFromStorage(storageKey);
      for (final item in items) {
        if (item.expirationDate != null) {
          final status = item.expirationStatus;
          // Inclure seulement les alertes (expiré, critique, warning)
          if (status != ExpirationStatus.safe && status != ExpirationStatus.unknown) {
            final days = item.daysUntilExpiration ?? 0;
            alerts.add(ExpirationAlert(
              ingredient: item,
              storageKey: storageKey,
              daysUntilExpiration: days,
              status: status,
            ));
          }
        }
      }
    }

    // Trier par urgence (expiré d'abord, puis critique, puis warning)
    alerts.sort((a, b) {
      // D'abord par statut
      final statusOrder = {
        ExpirationStatus.expired: 0,
        ExpirationStatus.critical: 1,
        ExpirationStatus.warning: 2,
      };
      final aOrder = statusOrder[a.status] ?? 99;
      final bOrder = statusOrder[b.status] ?? 99;
      if (aOrder != bOrder) return aOrder.compareTo(bOrder);
      
      // Ensuite par jours restants (moins de jours = plus urgent)
      return a.daysUntilExpiration.compareTo(b.daysUntilExpiration);
    });

    return alerts;
  }

  /// Récupère les alertes critiques (expiré ou expire aujourd'hui)
  static Future<List<ExpirationAlert>> getCriticalAlerts() async {
    final allAlerts = await getAllAlerts();
    return allAlerts.where((alert) => 
      alert.status == ExpirationStatus.expired || 
      alert.status == ExpirationStatus.critical
    ).toList();
  }

  /// Récupère les alertes de warning (expire dans 1-3 jours)
  static Future<List<ExpirationAlert>> getWarningAlerts() async {
    final allAlerts = await getAllAlerts();
    return allAlerts.where((alert) => 
      alert.status == ExpirationStatus.warning
    ).toList();
  }

  /// Compte le nombre total d'alertes
  static Future<int> getAlertCount() async {
    final alerts = await getAllAlerts();
    return alerts.length;
  }

  /// Compte le nombre d'alertes critiques
  static Future<int> getCriticalAlertCount() async {
    final alerts = await getCriticalAlerts();
    return alerts.length;
  }

  /// Charge les ingrédients depuis SharedPreferences
  static Future<List<Ingredient>> _loadItemsFromStorage(String storageKey) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final List<String> itemsJson = prefs.getStringList(storageKey) ?? [];
      
      return itemsJson.map((itemJson) {
        return Ingredient.fromJson(json.decode(itemJson));
      }).toList();
    } catch (e) {
      return [];
    }
  }

  /// Obtient le nom d'affichage du type de stockage
  static String getStorageDisplayName(String storageKey) {
    switch (storageKey) {
      case 'ingredients_frigo':
        return 'Frigo';
      case 'ingredients_gardemanger':
        return 'Garde-manger';
      case 'epices':
        return 'Épices';
      default:
        return storageKey;
    }
  }

  /// Récupère la liste des noms d'ingrédients proches de l'expiration (pour suggestions de recettes)
  /// [maxDays] : Nombre maximum de jours avant expiration (par défaut 3)
  /// Retourne une liste de noms d'ingrédients à utiliser en priorité
  static Future<List<String>> getPriorityIngredients({int maxDays = 3}) async {
    final alerts = await getAllAlerts();
    // Filtrer les alertes qui expirent dans maxDays jours ou moins
    final priorityAlerts = alerts.where((alert) => 
      alert.daysUntilExpiration <= maxDays
    ).toList();
    
    // Extraire les noms d'ingrédients uniques
    final ingredientNames = priorityAlerts
        .map((alert) => alert.ingredient.name)
        .toSet()
        .toList();
    
    return ingredientNames;
  }

  /// Récupère les ingrédients proches de l'expiration avec leurs détails
  /// Utile pour afficher plus d'informations dans l'interface
  static Future<List<Ingredient>> getPriorityIngredientsWithDetails({int maxDays = 3}) async {
    final alerts = await getAllAlerts();
    final priorityAlerts = alerts.where((alert) => 
      alert.daysUntilExpiration <= maxDays
    ).toList();
    
    // Retourner les ingrédients uniques (par nom)
    final Map<String, Ingredient> uniqueIngredients = {};
    for (final alert in priorityAlerts) {
      if (!uniqueIngredients.containsKey(alert.ingredient.name)) {
        uniqueIngredients[alert.ingredient.name] = alert.ingredient;
      }
    }
    
    return uniqueIngredients.values.toList();
  }
}

