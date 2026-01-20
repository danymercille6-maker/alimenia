// real_price_service.dart - Service pour récupérer des prix réels d'épicerie
//
// Ce service permet d'intégrer différentes sources de prix réels :
// - APIs de prix (Flipp, Reebee, etc.)
// - Web scraping des sites de magasins
// - Base de données externe
// - Historique des prix

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'grocery_cost_service.dart' show Province, GroceryStore;

/// Modèle pour un prix réel d'un article
class RealPrice {
  final String itemName;
  final double price;
  final double? salePrice;
  final GroceryStore store;
  final Province province;
  final DateTime? saleStartDate;
  final DateTime? saleEndDate;
  final double? discountPercent;
  final DateTime fetchedAt; // Date de récupération du prix
  final String? source; // Source du prix (API, scraping, etc.)
  final String? barcode; // Code-barres si disponible

  RealPrice({
    required this.itemName,
    required this.price,
    this.salePrice,
    required this.store,
    required this.province,
    this.saleStartDate,
    this.saleEndDate,
    this.discountPercent,
    required this.fetchedAt,
    this.source,
    this.barcode,
  });

  Map<String, dynamic> toJson() => {
        'itemName': itemName,
        'price': price,
        'salePrice': salePrice,
        'store': store.toString(),
        'province': province.toString(),
        'saleStartDate': saleStartDate?.toIso8601String(),
        'saleEndDate': saleEndDate?.toIso8601String(),
        'discountPercent': discountPercent,
        'fetchedAt': fetchedAt.toIso8601String(),
        'source': source,
        'barcode': barcode,
      };

  factory RealPrice.fromJson(Map<String, dynamic> json) => RealPrice(
        itemName: json['itemName'],
        price: (json['price'] as num).toDouble(),
        salePrice: json['salePrice'] != null ? (json['salePrice'] as num).toDouble() : null,
        store: GroceryStore.values.firstWhere(
          (e) => e.toString() == json['store'],
          orElse: () => GroceryStore.generic,
        ),
        province: Province.values.firstWhere(
          (e) => e.toString() == json['province'],
          orElse: () => Province.quebec,
        ),
        saleStartDate: json['saleStartDate'] != null ? DateTime.parse(json['saleStartDate']) : null,
        saleEndDate: json['saleEndDate'] != null ? DateTime.parse(json['saleEndDate']) : null,
        discountPercent: json['discountPercent'] != null ? (json['discountPercent'] as num).toDouble() : null,
        fetchedAt: DateTime.parse(json['fetchedAt']),
        source: json['source'],
        barcode: json['barcode'],
      );

  /// Vérifie si le prix est encore valide (pas trop vieux)
  bool get isValid {
    final age = DateTime.now().difference(fetchedAt);
    return age.inDays < 7; // Prix valide pendant 7 jours
  }

  /// Vérifie si la promotion est encore active
  bool get isSaleActive {
    if (salePrice == null) return false;
    final now = DateTime.now();
    if (saleStartDate != null && now.isBefore(saleStartDate!)) return false;
    if (saleEndDate != null && now.isAfter(saleEndDate!)) return false;
    return true;
  }
}

/// Interface abstraite pour les sources de prix
abstract class PriceDataSource {
  /// Nom de la source
  String get sourceName;

  /// Récupère le prix d'un article
  Future<RealPrice?> fetchPrice({
    required String itemName,
    required GroceryStore store,
    required Province province,
    String? barcode,
  });

  /// Récupère les prix de plusieurs articles
  Future<List<RealPrice>> fetchPrices({
    required List<String> itemNames,
    required GroceryStore store,
    required Province province,
  });

  /// Vérifie si la source est disponible
  Future<bool> isAvailable();
}

/// Source de prix via API Flipp (exemple d'implémentation)
class FlippPriceDataSource implements PriceDataSource {
  final String? apiKey;
  final http.Client _client;

  FlippPriceDataSource({this.apiKey, http.Client? client})
      : _client = client ?? http.Client();

  @override
  String get sourceName => 'Flipp API';

  @override
  Future<bool> isAvailable() async {
    // Vérifier si l'API est accessible
    try {
      // TODO: Implémenter la vérification réelle de l'API Flipp
      // Pour l'instant, retourner false car on n'a pas de clé API
      return apiKey != null && apiKey!.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  @override
  Future<RealPrice?> fetchPrice({
    required String itemName,
    required GroceryStore store,
    required Province province,
    String? barcode,
  }) async {
    if (!await isAvailable()) return null;

    try {
      // TODO: Implémenter l'appel réel à l'API Flipp
      // Exemple de structure d'appel :
      /*
      final response = await _client.get(
        Uri.parse('https://api.flipp.com/v1/prices'),
        headers: {
          'Authorization': 'Bearer $apiKey',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        // Parser la réponse et créer un RealPrice
      }
      */
      
      // Pour l'instant, retourner null (pas implémenté)
      return null;
    } catch (e) {
      debugPrint('Erreur Flipp API: $e');
      return null;
    }
  }

  @override
  Future<List<RealPrice>> fetchPrices({
    required List<String> itemNames,
    required GroceryStore store,
    required Province province,
  }) async {
    final prices = <RealPrice>[];
    for (final itemName in itemNames) {
      final price = await fetchPrice(
        itemName: itemName,
        store: store,
        province: province,
      );
      if (price != null) {
        prices.add(price);
      }
    }
    return prices;
  }
}

/// Source de prix via Web Scraping (exemple d'implémentation)
class WebScrapingPriceDataSource implements PriceDataSource {
  final http.Client _client;

  WebScrapingPriceDataSource({http.Client? client})
      : _client = client ?? http.Client();

  @override
  String get sourceName => 'Web Scraping';

  @override
  Future<bool> isAvailable() async {
    // Vérifier si on peut accéder aux sites web
    try {
      // TODO: Vérifier l'accessibilité des sites
      return true;
    } catch (e) {
      return false;
    }
  }

  @override
  Future<RealPrice?> fetchPrice({
    required String itemName,
    required GroceryStore store,
    required Province province,
    String? barcode,
  }) async {
    if (!await isAvailable()) return null;

    try {
      // TODO: Implémenter le web scraping
      // Exemple de structure :
      /*
      final url = _getStoreUrl(store, province);
      final response = await _client.get(Uri.parse(url));
      
      if (response.statusCode == 200) {
        // Parser le HTML et extraire le prix
        // Utiliser un package comme html ou flutter_html
      }
      */
      
      // Pour l'instant, retourner null (pas implémenté)
      return null;
    } catch (e) {
      debugPrint('Erreur Web Scraping: $e');
      return null;
    }
  }

  @override
  Future<List<RealPrice>> fetchPrices({
    required List<String> itemNames,
    required GroceryStore store,
    required Province province,
  }) async {
    final prices = <RealPrice>[];
    for (final itemName in itemNames) {
      final price = await fetchPrice(
        itemName: itemName,
        store: store,
        province: province,
      );
      if (price != null) {
        prices.add(price);
      }
    }
    return prices;
  }

  /// Obtient l'URL du site web d'un magasin
  String? _getStoreUrl(GroceryStore store, Province province) {
    // TODO: Implémenter la logique pour obtenir les URLs des sites
    switch (store) {
      case GroceryStore.provigo:
        return 'https://www.provigo.ca';
      case GroceryStore.maxi:
        return 'https://www.maxi.ca';
      case GroceryStore.superC:
        return 'https://www.superc.ca';
      case GroceryStore.iga:
        return 'https://www.iga.net';
      case GroceryStore.metro:
        return 'https://www.metro.ca';
      default:
        return null;
    }
  }
}

/// Source de prix via base de données externe (exemple d'implémentation)
class DatabasePriceDataSource implements PriceDataSource {
  final String? databaseUrl;
  final String? apiKey;

  DatabasePriceDataSource({this.databaseUrl, this.apiKey});

  @override
  String get sourceName => 'Database API';

  @override
  Future<bool> isAvailable() async {
    if (databaseUrl == null || databaseUrl!.isEmpty) return false;
    try {
      // TODO: Vérifier la connexion à la base de données
      return true;
    } catch (e) {
      return false;
    }
  }

  @override
  Future<RealPrice?> fetchPrice({
    required String itemName,
    required GroceryStore store,
    required Province province,
    String? barcode,
  }) async {
    if (!await isAvailable()) return null;

    try {
      // TODO: Implémenter l'appel à la base de données
      // Exemple :
      /*
      final response = await http.get(
        Uri.parse('$databaseUrl/prices'),
        headers: {
          'Authorization': 'Bearer $apiKey',
        },
      );
      */
      
      return null;
    } catch (e) {
      debugPrint('Erreur Database API: $e');
      return null;
    }
  }

  @override
  Future<List<RealPrice>> fetchPrices({
    required List<String> itemNames,
    required GroceryStore store,
    required Province province,
  }) async {
    final prices = <RealPrice>[];
    for (final itemName in itemNames) {
      final price = await fetchPrice(
        itemName: itemName,
        store: store,
        province: province,
      );
      if (price != null) {
        prices.add(price);
      }
    }
    return prices;
  }
}

/// Service principal pour gérer les prix réels
class RealPriceService {
  static const String _cacheKey = 'real_prices_cache';
  static const String _historyKey = 'price_history';
  static const int _cacheValidityDays = 7;

  final List<PriceDataSource> _dataSources;
  final Map<String, RealPrice> _cache = {};
  final List<RealPrice> _history = [];

  RealPriceService({List<PriceDataSource>? dataSources})
      : _dataSources = dataSources ?? [];

  /// Initialise le service et charge le cache
  Future<void> initialize() async {
    await _loadCache();
    await _loadHistory();
  }

  /// Charge le cache depuis SharedPreferences
  Future<void> _loadCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cacheJson = prefs.getString(_cacheKey);
      if (cacheJson != null) {
        final cacheData = json.decode(cacheJson) as Map<String, dynamic>;
        _cache.clear();
        cacheData.forEach((key, value) {
          try {
            _cache[key] = RealPrice.fromJson(value as Map<String, dynamic>);
          } catch (e) {
            debugPrint('Erreur chargement cache prix: $e');
          }
        });
        // Nettoyer les prix expirés
        _cache.removeWhere((key, price) => !price.isValid);
      }
    } catch (e) {
      debugPrint('Erreur chargement cache: $e');
    }
  }

  /// Sauvegarde le cache dans SharedPreferences
  Future<void> _saveCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cacheData = <String, dynamic>{};
      _cache.forEach((key, price) {
        cacheData[key] = price.toJson();
      });
      await prefs.setString(_cacheKey, json.encode(cacheData));
    } catch (e) {
      debugPrint('Erreur sauvegarde cache: $e');
    }
  }

  /// Charge l'historique depuis SharedPreferences
  Future<void> _loadHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final historyJson = prefs.getStringList(_historyKey) ?? [];
      _history.clear();
      for (final jsonStr in historyJson) {
        try {
          final price = RealPrice.fromJson(json.decode(jsonStr) as Map<String, dynamic>);
          _history.add(price);
        } catch (e) {
          debugPrint('Erreur chargement historique: $e');
        }
      }
      // Garder seulement les 1000 dernières entrées
      if (_history.length > 1000) {
        _history.removeRange(0, _history.length - 1000);
      }
    } catch (e) {
      debugPrint('Erreur chargement historique: $e');
    }
  }

  /// Sauvegarde l'historique dans SharedPreferences
  Future<void> _saveHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final historyJson = _history.map((price) => json.encode(price.toJson())).toList();
      await prefs.setStringList(_historyKey, historyJson);
    } catch (e) {
      debugPrint('Erreur sauvegarde historique: $e');
    }
  }

  /// Génère une clé de cache pour un article
  String _getCacheKey(String itemName, GroceryStore store, Province province) {
    return '${itemName.toLowerCase()}_${store.toString()}_${province.toString()}';
  }

  /// Récupère le prix d'un article (depuis le cache ou les sources)
  Future<RealPrice?> getPrice({
    required String itemName,
    required GroceryStore store,
    required Province province,
    String? barcode,
    bool forceRefresh = false,
  }) async {
    final cacheKey = _getCacheKey(itemName, store, province);

    // Vérifier le cache d'abord (si pas de force refresh)
    if (!forceRefresh && _cache.containsKey(cacheKey)) {
      final cachedPrice = _cache[cacheKey]!;
      if (cachedPrice.isValid) {
        return cachedPrice;
      } else {
        // Prix expiré, le retirer du cache
        _cache.remove(cacheKey);
      }
    }

    // Essayer de récupérer depuis les sources de données
    for (final source in _dataSources) {
      if (await source.isAvailable()) {
        try {
          final price = await source.fetchPrice(
            itemName: itemName,
            store: store,
            province: province,
            barcode: barcode,
          );

          if (price != null) {
            // Mettre en cache
            _cache[cacheKey] = price;
            await _saveCache();

            // Ajouter à l'historique
            _history.add(price);
            await _saveHistory();

            return price;
          }
        } catch (e) {
          debugPrint('Erreur récupération prix depuis ${source.sourceName}: $e');
          // Continuer avec la source suivante
        }
      }
    }

    // Aucune source n'a retourné de prix
    return null;
  }

  /// Récupère les prix de plusieurs articles
  Future<Map<String, RealPrice?>> getPrices({
    required List<String> itemNames,
    required GroceryStore store,
    required Province province,
    bool forceRefresh = false,
  }) async {
    final prices = <String, RealPrice?>{};
    
    for (final itemName in itemNames) {
      prices[itemName] = await getPrice(
        itemName: itemName,
        store: store,
        province: province,
        forceRefresh: forceRefresh,
      );
    }

    return prices;
  }

  /// Obtient l'historique des prix pour un article
  List<RealPrice> getPriceHistory({
    required String itemName,
    GroceryStore? store,
    Province? province,
    int? limit,
  }) {
    var history = _history.where((price) => 
      price.itemName.toLowerCase() == itemName.toLowerCase() &&
      (store == null || price.store == store) &&
      (province == null || price.province == province)
    ).toList();

    // Trier par date (plus récent en premier)
    history.sort((a, b) => b.fetchedAt.compareTo(a.fetchedAt));

    if (limit != null && limit > 0) {
      history = history.take(limit).toList();
    }

    return history;
  }

  /// Détecte les tendances de prix (hausse/baisse)
  PriceTrend? getPriceTrend({
    required String itemName,
    GroceryStore? store,
    Province? province,
  }) {
    final history = getPriceHistory(
      itemName: itemName,
      store: store,
      province: province,
      limit: 10, // Derniers 10 prix
    );

    if (history.length < 2) return null;

    final recent = history.first;
    final older = history.last;

    final change = recent.price - older.price;
    final changePercent = (change / older.price) * 100;

    return PriceTrend(
      itemName: itemName,
      currentPrice: recent.price,
      previousPrice: older.price,
      change: change,
      changePercent: changePercent,
      isIncreasing: change > 0,
      trendDuration: recent.fetchedAt.difference(older.fetchedAt),
    );
  }

  /// Trouve les meilleures promotions actives
  List<RealPrice> getBestDeals({
    required Province province,
    GroceryStore? store,
    int limit = 10,
  }) {
    final deals = _history.where((price) =>
      price.province == province &&
      (store == null || price.store == store) &&
      price.isSaleActive &&
      price.isValid
    ).toList();

    // Trier par pourcentage de réduction (meilleures promotions en premier)
    deals.sort((a, b) {
      final discountA = a.discountPercent ?? 0;
      final discountB = b.discountPercent ?? 0;
      return discountB.compareTo(discountA);
    });

    return deals.take(limit).toList();
  }

  /// Nettoie le cache des prix expirés
  Future<void> cleanExpiredCache() async {
    _cache.removeWhere((key, price) => !price.isValid);
    await _saveCache();
  }

  /// Nettoie l'historique (garde seulement les 1000 dernières entrées)
  Future<void> cleanHistory() async {
    if (_history.length > 1000) {
      _history.sort((a, b) => b.fetchedAt.compareTo(a.fetchedAt));
      _history.removeRange(1000, _history.length);
      await _saveHistory();
    }
  }
}

/// Modèle pour les tendances de prix
class PriceTrend {
  final String itemName;
  final double currentPrice;
  final double previousPrice;
  final double change;
  final double changePercent;
  final bool isIncreasing;
  final Duration trendDuration;

  PriceTrend({
    required this.itemName,
    required this.currentPrice,
    required this.previousPrice,
    required this.change,
    required this.changePercent,
    required this.isIncreasing,
    required this.trendDuration,
  });

  String get trendDescription {
    if (changePercent.abs() < 1) {
      return 'Prix stable';
    } else if (isIncreasing) {
      return 'Hausse de ${changePercent.toStringAsFixed(1)}%';
    } else {
      return 'Baisse de ${changePercent.abs().toStringAsFixed(1)}%';
    }
  }
}

