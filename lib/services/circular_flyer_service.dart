import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Représente un rabais provenant d'une circulaire hebdomadaire.
class CircularDeal {
  final String id;
  final String storeCode;
  final String provinceCode;
  final String name;
  final List<String> keywords;
  final String quantity;
  final double regularPrice;
  final double salePrice;
  final DateTime validFrom;
  final DateTime validTo;
  final String source;
  final String flyerUrl;

  CircularDeal({
    required this.id,
    required this.storeCode,
    required this.provinceCode,
    required this.name,
    required this.keywords,
    required this.quantity,
    required this.regularPrice,
    required this.salePrice,
    required this.validFrom,
    required this.validTo,
    required this.source,
    required this.flyerUrl,
  });

  bool get isActive {
    final now = DateTime.now();
    return (now.isAfter(validFrom) || now.isAtSameMomentAs(validFrom)) &&
        now.isBefore(validTo);
  }

  String get normalizedName => _normalize(name);

  bool matches(String normalizedItemName) {
    // Correspondance exacte du nom
    if (normalizedItemName.contains(normalizedName)) return true;
    
    // Correspondance par mots-clés
    for (final keyword in keywords) {
      final normalizedKeyword = _normalize(keyword);
      if (normalizedItemName.contains(normalizedKeyword)) {
        return true;
      }
    }
    
    // Correspondance partielle : vérifier si des mots importants du nom sont présents
    final nameWords = normalizedName.split(RegExp(r'[\s\-]+'))
        .where((word) => word.length > 3) // Ignorer les mots courts
        .toList();
    int matchCount = 0;
    for (final word in nameWords) {
      if (normalizedItemName.contains(word)) {
        matchCount++;
      }
    }
    // Si au moins 50% des mots importants correspondent
    if (nameWords.isNotEmpty && matchCount >= (nameWords.length / 2).ceil()) {
      return true;
    }
    
    return false;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'storeCode': storeCode,
        'provinceCode': provinceCode,
        'name': name,
        'keywords': keywords,
        'quantity': quantity,
        'regularPrice': regularPrice,
        'salePrice': salePrice,
        'validFrom': validFrom.toIso8601String(),
        'validTo': validTo.toIso8601String(),
        'source': source,
        'flyerUrl': flyerUrl,
      };

  static CircularDeal fromJson(Map<String, dynamic> json) => CircularDeal(
        id: json['id'] as String,
        storeCode: json['storeCode'] as String,
        provinceCode: json['provinceCode'] as String,
        name: json['name'] as String,
        keywords:
            (json['keywords'] as List).map((e) => e.toString()).toList(),
        quantity: json['quantity'] as String,
        regularPrice: (json['regularPrice'] as num).toDouble(),
        salePrice: (json['salePrice'] as num).toDouble(),
        validFrom: DateTime.parse(json['validFrom'] as String),
        validTo: DateTime.parse(json['validTo'] as String),
        source: json['source'] as String,
        flyerUrl: json['flyerUrl'] as String,
      );

  static String _normalize(String value) {
    return value
        .toLowerCase()
        .replaceAll(RegExp(r'[àáâãäå]'), 'a')
        .replaceAll(RegExp(r'[èéêë]'), 'e')
        .replaceAll(RegExp(r'[ìíîï]'), 'i')
        .replaceAll(RegExp(r'[òóôõö]'), 'o')
        .replaceAll(RegExp(r'[ùúûü]'), 'u')
        .replaceAll(RegExp(r'[ç]'), 'c')
        .trim();
  }
}

/// Service simplifié qui simule la récupération périodique des circulaires.
class CircularFlyerService {
  static const _cachePrefix = 'cached_circular_deals_v1';
  static const _cacheTspPrefix = 'cached_circular_deals_ts_v1';
  static const _cacheValidity = Duration(hours: 12);

  /// Recherche la meilleure offre pour un article donné.
  static Future<CircularDeal?> findDealForItem({
    required String itemName,
    required String provinceCode,
    String? storeCode,
  }) async {
    final normalized = CircularDeal._normalize(itemName);
    final deals = await _loadDealsForProvince(provinceCode);
    final now = DateTime.now();

    // Priorité: magasin sélectionné + offre active.
    CircularDeal? bestMatch;
    for (final deal in deals) {
      if (!deal.matches(normalized)) continue;
      final bool storeMatches =
          storeCode == null || deal.storeCode == storeCode;
      if (!storeMatches) continue;
      if (!deal.isActive) continue;
      if (bestMatch == null ||
          deal.salePrice < bestMatch.salePrice ||
          deal.validTo.isBefore(bestMatch.validTo)) {
        bestMatch = deal;
      }
    }

    // Si rien pour ce magasin, accepter une autre bannière active.
    if (bestMatch == null && storeCode != null) {
      for (final deal in deals) {
        if (!deal.matches(normalized) || !deal.isActive) continue;
        if (bestMatch == null ||
            deal.salePrice < bestMatch.salePrice ||
            deal.validTo.isBefore(bestMatch.validTo)) {
          bestMatch = deal;
        }
      }
    }

    // En dernier recours, retourner même une offre à venir pour informer l'utilisateur.
    if (bestMatch == null) {
      for (final deal in deals) {
        if (!deal.matches(normalized)) continue;
        if (bestMatch == null ||
            deal.salePrice < bestMatch.salePrice ||
            (deal.validFrom.difference(now).abs() <
                bestMatch.validFrom.difference(now).abs())) {
          bestMatch = deal;
        }
      }
    }

    return bestMatch;
  }

  static Future<List<CircularDeal>> _loadDealsForProvince(
    String provinceCode,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final cacheKey = '$_cachePrefix\_$provinceCode';
    final tsKey = '$_cacheTspPrefix\_$provinceCode';

    final cachedJson = prefs.getString(cacheKey);
    final cachedTs = prefs.getString(tsKey);

    if (cachedJson != null && cachedTs != null) {
      final cachedDate = DateTime.tryParse(cachedTs);
      if (cachedDate != null &&
          DateTime.now().difference(cachedDate) < _cacheValidity) {
        final decoded = jsonDecode(cachedJson) as List;
        return decoded
            .map((entry) => CircularDeal.fromJson(entry))
            .toList();
      }
    }

    final freshDeals = _simulateFetch(provinceCode);
    await prefs.setString(
        cacheKey, jsonEncode(freshDeals.map((d) => d.toJson()).toList()));
    await prefs.setString(tsKey, DateTime.now().toIso8601String());
    return freshDeals;
  }

  /// Simule la récupération d'un flux public (ex: JSON d'une bannière).
  /// 
  /// NOTE: Pour intégrer de vraies promotions :
  /// 1. Remplacer cette méthode par un appel à une API (Flipp, Reebee, etc.)
  /// 2. Ou implémenter du web scraping des sites de magasins
  /// 3. Ou utiliser une base de données externe de promotions
  /// 
  /// Exemple d'intégration API :
  /// ```dart
  /// final response = await http.get(
  ///   Uri.parse('https://api.flipp.com/v1/flyers?province=$provinceCode'),
  /// );
  /// final data = json.decode(response.body);
  /// return data['deals'].map((deal) => CircularDeal.fromJson(deal)).toList();
  /// ```
  static List<CircularDeal> _simulateFetch(String provinceCode) {
    final now = DateTime.now();
    final startOfWeek =
        DateTime(now.year, now.month, now.day).subtract(Duration(days: now.weekday - 1));
    final endOfWeek = startOfWeek.add(const Duration(days: 7));

    final templates = _sampleDealsByProvince[provinceCode] ??
        _sampleDealsByProvince['quebec']!;

    return templates.map((template) {
      return CircularDeal(
        id: '${template['store']}_${template['name']}_${startOfWeek.toIso8601String()}',
        storeCode: template['store'] as String,
        provinceCode: provinceCode,
        name: template['name'] as String,
        keywords:
            (template['keywords'] as List).map((e) => e.toString()).toList(),
        quantity: template['quantity'] as String,
        regularPrice: (template['regularPrice'] as num).toDouble(),
        salePrice: (template['salePrice'] as num).toDouble(),
        validFrom: startOfWeek,
        validTo: endOfWeek,
        source: template['source'] as String,
        flyerUrl: template['flyerUrl'] as String,
      );
    }).toList();
  }

  static final Map<String, List<Map<String, dynamic>>> _sampleDealsByProvince =
      {
    'quebec': [
      {
        'store': 'maxi',
        'name': 'Poitrines de poulet désossées',
        'keywords': ['poulet', 'poitrine', 'volaille'],
        'quantity': '1 kg',
        'regularPrice': 14.99,
        'salePrice': 8.99,
        'source': 'Circulaire Maxi',
        'flyerUrl': 'https://www.maxi.ca/fr/flyer',
      },
      {
        'store': 'iga',
        'name': 'Saumon Atlantique frais',
        'keywords': ['saumon', 'poisson'],
        'quantity': '1 kg',
        'regularPrice': 27.99,
        'salePrice': 19.99,
        'source': 'IGA Semaine',
        'flyerUrl': 'https://www.iga.net/fr/circulaire',
      },
      {
        'store': 'superC',
        'name': 'Fraises du Québec',
        'keywords': ['fraise', 'fruit'],
        'quantity': '1 casseau',
        'regularPrice': 4.99,
        'salePrice': 2.99,
        'source': 'Super C Hebdo',
        'flyerUrl': 'https://www.superc.ca/fr/circulaire',
      },
      {
        'store': 'metro',
        'name': 'Mélange de légumes surgelés',
        'keywords': ['legume', 'surgelé', 'mélange'],
        'quantity': '750 g',
        'regularPrice': 5.99,
        'salePrice': 3.99,
        'source': 'Metro Promo',
        'flyerUrl': 'https://www.metro.ca/circulaire',
      },
    ],
    'ontario': [
      {
        'store': 'nofrills',
        'name': 'Boeuf haché maigre',
        'keywords': ['boeuf', 'haché', 'viande'],
        'quantity': '1 kg',
        'regularPrice': 12.99,
        'salePrice': 8.49,
        'source': 'No Frills Flyer',
        'flyerUrl': 'https://www.nofrills.ca/flyer',
      },
      {
        'store': 'loblaws',
        'name': 'Pommes Gala',
        'keywords': ['pomme', 'fruit'],
        'quantity': '3 lb',
        'regularPrice': 6.99,
        'salePrice': 3.99,
        'source': 'Loblaws Weekly',
        'flyerUrl': 'https://www.loblaws.ca/flyer',
      },
    ],
  };
}

