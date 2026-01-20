// price_history_service.dart - Service de gestion des prix historiques basé sur la communauté
//
// Phase 1 (MVP) : Prix historique/suggéré
// - Stocke les prix extraits des factures scannées
// - Utilise les prix les plus récents pour estimer les coûts
// - Affiche "Prix historique (à vérifier)" si la donnée est vieille de plus de 7 jours

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'grocery_cost_service.dart' show Province, GroceryStore;

/// Modèle pour un prix historique
class HistoricalPrice {
  final String itemName;
  final double price;
  final String? quantity; // Ex: "500g", "1L", "2 pièces"
  final GroceryStore store;
  final Province province;
  final DateTime date; // Date d'achat (extrait de la facture)
  final DateTime recordedAt; // Date d'enregistrement dans l'app
  final String? receiptId; // ID unique de la facture (optionnel)
  final bool isVerified; // Si l'utilisateur a vérifié le prix

  HistoricalPrice({
    required this.itemName,
    required this.price,
    this.quantity,
    required this.store,
    required this.province,
    required this.date,
    required this.recordedAt,
    this.receiptId,
    this.isVerified = false,
  });

  Map<String, dynamic> toJson() => {
        'itemName': itemName,
        'price': price,
        'quantity': quantity,
        'store': store.toString(),
        'province': province.toString(),
        'date': date.toIso8601String(),
        'recordedAt': recordedAt.toIso8601String(),
        'receiptId': receiptId,
        'isVerified': isVerified,
      };

  factory HistoricalPrice.fromJson(Map<String, dynamic> json) => HistoricalPrice(
        itemName: json['itemName'],
        price: (json['price'] as num).toDouble(),
        quantity: json['quantity'],
        store: GroceryStore.values.firstWhere(
          (e) => e.toString() == json['store'],
          orElse: () => GroceryStore.generic,
        ),
        province: Province.values.firstWhere(
          (e) => e.toString() == json['province'],
          orElse: () => Province.quebec,
        ),
        date: DateTime.parse(json['date']),
        recordedAt: DateTime.parse(json['recordedAt']),
        receiptId: json['receiptId'],
        isVerified: json['isVerified'] ?? false,
      );

  /// Vérifie si le prix est encore valide (moins de 7 jours)
  bool get isValid {
    final age = DateTime.now().difference(date);
    return age.inDays < 7;
  }

  /// Vérifie si le prix est récent (moins de 3 jours)
  bool get isRecent {
    final age = DateTime.now().difference(date);
    return age.inDays < 3;
  }
}

/// Service pour gérer les prix historiques basés sur la communauté
class PriceHistoryService {
  static const String _storageKey = 'price_history';
  static const int _maxHistorySize = 10000; // Maximum 10 000 entrées
  static const int _maxAgeDays = 90; // Supprimer les prix de plus de 90 jours

  /// Enregistre un prix depuis une facture scannée
  static Future<void> recordPriceFromReceipt({
    required String itemName,
    required double price,
    String? quantity,
    required GroceryStore store,
    required Province province,
    DateTime? purchaseDate,
    String? receiptId,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final historyJson = prefs.getStringList(_storageKey) ?? [];
      
      final historicalPrice = HistoricalPrice(
        itemName: itemName.toLowerCase().trim(),
        price: price,
        quantity: quantity,
        store: store,
        province: province,
        date: purchaseDate ?? DateTime.now(),
        recordedAt: DateTime.now(),
        receiptId: receiptId,
        isVerified: false,
      );

      historyJson.add(json.encode(historicalPrice.toJson()));
      
      // Nettoyer l'historique si nécessaire
      if (historyJson.length > _maxHistorySize) {
        await _cleanOldPrices(prefs, historyJson);
      } else {
        await prefs.setStringList(_storageKey, historyJson);
      }
    } catch (e) {
      debugPrint('Erreur enregistrement prix historique: $e');
    }
  }

  /// Enregistre plusieurs prix depuis une facture
  static Future<void> recordPricesFromReceipt({
    required List<Map<String, dynamic>> items, // [{name, price, quantity?, store, province, date?}]
    String? receiptId,
  }) async {
    for (final item in items) {
      await recordPriceFromReceipt(
        itemName: item['name'] as String,
        price: (item['price'] as num).toDouble(),
        quantity: item['quantity'] as String?,
        store: item['store'] as GroceryStore? ?? GroceryStore.generic,
        province: item['province'] as Province? ?? Province.quebec,
        purchaseDate: item['date'] != null ? DateTime.parse(item['date']) : null,
        receiptId: receiptId,
      );
    }
  }

  /// Obtient le prix historique le plus récent pour un article
  static Future<HistoricalPrice?> getLatestPrice({
    required String itemName,
    GroceryStore? store,
    Province? province,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final historyJson = prefs.getStringList(_storageKey) ?? [];
      
      final normalizedName = itemName.toLowerCase().trim();
      final prices = <HistoricalPrice>[];

      for (final jsonStr in historyJson) {
        try {
          final price = HistoricalPrice.fromJson(json.decode(jsonStr) as Map<String, dynamic>);
          
          // Filtrer par nom, magasin et province
          if (price.itemName == normalizedName &&
              (store == null || price.store == store) &&
              (province == null || price.province == province)) {
            prices.add(price);
          }
        } catch (e) {
          debugPrint('Erreur parsing prix historique: $e');
        }
      }

      if (prices.isEmpty) return null;

      // Trier par date (plus récent en premier)
      prices.sort((a, b) => b.date.compareTo(a.date));
      
      return prices.first;
    } catch (e) {
      debugPrint('Erreur récupération prix historique: $e');
      return null;
    }
  }

  /// Obtient le prix moyen pour un article (basé sur l'historique)
  static Future<double?> getAveragePrice({
    required String itemName,
    GroceryStore? store,
    Province? province,
    int? maxDays, // Limiter aux X derniers jours
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final historyJson = prefs.getStringList(_storageKey) ?? [];
      
      final normalizedName = itemName.toLowerCase().trim();
      final prices = <double>[];
      final cutoffDate = maxDays != null 
          ? DateTime.now().subtract(Duration(days: maxDays))
          : null;

      for (final jsonStr in historyJson) {
        try {
          final price = HistoricalPrice.fromJson(json.decode(jsonStr) as Map<String, dynamic>);
          
          // Filtrer
          if (price.itemName == normalizedName &&
              (store == null || price.store == store) &&
              (province == null || price.province == province) &&
              (cutoffDate == null || price.date.isAfter(cutoffDate))) {
            prices.add(price.price);
          }
        } catch (e) {
          // Ignorer les erreurs de parsing
        }
      }

      if (prices.isEmpty) return null;

      // Calculer la moyenne
      final sum = prices.fold(0.0, (a, b) => a + b);
      return sum / prices.length;
    } catch (e) {
      debugPrint('Erreur calcul prix moyen: $e');
      return null;
    }
  }

  /// Obtient le meilleur prix (le plus bas) pour un article
  static Future<HistoricalPrice?> getBestPrice({
    required String itemName,
    Province? province,
    int? maxDays,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final historyJson = prefs.getStringList(_storageKey) ?? [];
      
      final normalizedName = itemName.toLowerCase().trim();
      final prices = <HistoricalPrice>[];
      final cutoffDate = maxDays != null 
          ? DateTime.now().subtract(Duration(days: maxDays))
          : null;

      for (final jsonStr in historyJson) {
        try {
          final price = HistoricalPrice.fromJson(json.decode(jsonStr) as Map<String, dynamic>);
          
          if (price.itemName == normalizedName &&
              (province == null || price.province == province) &&
              (cutoffDate == null || price.date.isAfter(cutoffDate))) {
            prices.add(price);
          }
        } catch (e) {
          // Ignorer
        }
      }

      if (prices.isEmpty) return null;

      // Trier par prix (plus bas en premier)
      prices.sort((a, b) => a.price.compareTo(b.price));
      
      return prices.first;
    } catch (e) {
      debugPrint('Erreur récupération meilleur prix: $e');
      return null;
    }
  }

  /// Obtient l'historique complet d'un article
  static Future<List<HistoricalPrice>> getPriceHistory({
    required String itemName,
    GroceryStore? store,
    Province? province,
    int? limit,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final historyJson = prefs.getStringList(_storageKey) ?? [];
      
      final normalizedName = itemName.toLowerCase().trim();
      final prices = <HistoricalPrice>[];

      for (final jsonStr in historyJson) {
        try {
          final price = HistoricalPrice.fromJson(json.decode(jsonStr) as Map<String, dynamic>);
          
          if (price.itemName == normalizedName &&
              (store == null || price.store == store) &&
              (province == null || price.province == province)) {
            prices.add(price);
          }
        } catch (e) {
          // Ignorer
        }
      }

      // Trier par date (plus récent en premier)
      prices.sort((a, b) => b.date.compareTo(a.date));

      if (limit != null && limit > 0) {
        return prices.take(limit).toList();
      }

      return prices;
    } catch (e) {
      debugPrint('Erreur récupération historique: $e');
      return [];
    }
  }

  /// Nettoie les prix anciens (plus de 90 jours)
  static Future<void> _cleanOldPrices(
    SharedPreferences prefs,
    List<String> historyJson,
  ) async {
    final cutoffDate = DateTime.now().subtract(Duration(days: _maxAgeDays));
    final cleaned = <String>[];
    final prices = <HistoricalPrice>[];

    // Parser et filtrer
    for (final jsonStr in historyJson) {
      try {
        final price = HistoricalPrice.fromJson(json.decode(jsonStr) as Map<String, dynamic>);
        if (price.date.isAfter(cutoffDate)) {
          prices.add(price);
        }
      } catch (e) {
        // Ignorer les erreurs
      }
    }

    // Trier par date et garder les plus récents
    prices.sort((a, b) => b.date.compareTo(a.date));
    final toKeep = prices.take(_maxHistorySize).toList();

    // Reconvertir en JSON
    for (final price in toKeep) {
      cleaned.add(json.encode(price.toJson()));
    }

    await prefs.setStringList(_storageKey, cleaned);
  }

  /// Nettoie l'historique (peut être appelé manuellement)
  static Future<void> cleanHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final historyJson = prefs.getStringList(_storageKey) ?? [];
      await _cleanOldPrices(prefs, historyJson);
    } catch (e) {
      debugPrint('Erreur nettoyage historique: $e');
    }
  }

  /// Obtient les statistiques de l'historique
  static Future<Map<String, dynamic>> getStatistics() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final historyJson = prefs.getStringList(_storageKey) ?? [];
      
      int totalEntries = 0;
      int validEntries = 0; // Moins de 7 jours
      int recentEntries = 0; // Moins de 3 jours
      final uniqueItems = <String>{};
      final stores = <GroceryStore>{};
      final provinces = <Province>{};

      for (final jsonStr in historyJson) {
        try {
          final price = HistoricalPrice.fromJson(json.decode(jsonStr) as Map<String, dynamic>);
          totalEntries++;
          uniqueItems.add(price.itemName);
          stores.add(price.store);
          provinces.add(price.province);
          
          if (price.isValid) validEntries++;
          if (price.isRecent) recentEntries++;
        } catch (e) {
          // Ignorer
        }
      }

      return {
        'totalEntries': totalEntries,
        'validEntries': validEntries,
        'recentEntries': recentEntries,
        'uniqueItems': uniqueItems.length,
        'stores': stores.length,
        'provinces': provinces.length,
      };
    } catch (e) {
      debugPrint('Erreur calcul statistiques: $e');
      return {};
    }
  }
}

