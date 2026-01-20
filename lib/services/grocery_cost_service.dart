import 'package:flutter/material.dart';

/// Article d'épicerie sans logique de prix (système temporairement désactivé).
class GroceryItem {
  final String name;
  final String quantity;
  final double regularPrice;
  final double price;
  final double? salePrice;
  final String formattedPrice;
  final String? formattedRegularPrice;
  final double? savings;
  final double? discountPercent;
  final DateTime? saleStartDate;
  final DateTime? saleEndDate;
  final GroceryStore? store;
  final bool isBestPrice;
  final bool isHistoricalPrice;
  final bool needsVerification;

  const GroceryItem({
    required this.name,
    required this.quantity,
    this.regularPrice = 0,
    this.price = 0,
    this.salePrice,
    this.formattedPrice = '--',
    this.formattedRegularPrice,
    this.savings,
    this.discountPercent,
    this.saleStartDate,
    this.saleEndDate,
    this.store,
    this.isBestPrice = false,
    this.isHistoricalPrice = false,
    this.needsVerification = false,
  });

  bool get isSaleValid => false;
  bool get isSaleExpiringSoon => false;
}

enum Province {
  quebec,
  ontario,
  alberta,
  britishColumbia,
  manitoba,
  saskatchewan,
  novaScotia,
  newBrunswick,
  newfoundland,
  princeEdwardIsland,
  yukon,
  northwestTerritories,
  nunavut,
}

enum GroceryStore {
  provigo,
  maxi,
  superC,
  iga,
  metro,
  walmart,
  costco,
  loblaws,
  nofrills,
  realCanadianSuperstore,
  saveOnFoods,
  safeway,
  sobeys,
  independent,
  foodBasics,
  freshCo,
  tnt,
  adonis,
  pa,
  generic,
}

class StoreInfo {
  final GroceryStore store;
  final String frenchName;
  final String englishName;
  final String logoEmoji;
  final Color primaryColor;
  final String description;
  final double priceMultiplier;

  const StoreInfo({
    required this.store,
    required this.frenchName,
    required this.englishName,
    required this.logoEmoji,
    required this.primaryColor,
    required this.description,
    this.priceMultiplier = 1.0,
  });
}

/// Service simplifié : seules les informations de base (noms, provinces, parsing)
/// sont conservées. Toute la logique de prix est désactivée temporairement.
class GroceryCostService {
  static const Map<GroceryStore, StoreInfo> _storeInfo = {
    GroceryStore.provigo: StoreInfo(
      store: GroceryStore.provigo,
      frenchName: 'Provigo',
      englishName: 'Provigo',
      logoEmoji: '🛒',
      primaryColor: Color(0xFF0066CC),
      description: 'Magasin premium avec produits de qualité',
      priceMultiplier: 1.15,
    ),
    GroceryStore.maxi: StoreInfo(
      store: GroceryStore.maxi,
      frenchName: 'Maxi',
      englishName: 'Maxi',
      logoEmoji: '💰',
      primaryColor: Color(0xFFE60012),
      description: 'Magasin discount avec prix compétitifs',
      priceMultiplier: 0.85,
    ),
    GroceryStore.superC: StoreInfo(
      store: GroceryStore.superC,
      frenchName: 'Super C',
      englishName: 'Super C',
      logoEmoji: '🏪',
      primaryColor: Color(0xFF00A859),
      description: 'Magasin économique avec excellents prix',
      priceMultiplier: 0.80,
    ),
    GroceryStore.iga: StoreInfo(
      store: GroceryStore.iga,
      frenchName: 'IGA',
      englishName: 'IGA',
      logoEmoji: '🛍️',
      primaryColor: Color(0xFFE31E24),
      description: 'Magasin de quartier avec produits frais',
      priceMultiplier: 1.10,
    ),
    GroceryStore.metro: StoreInfo(
      store: GroceryStore.metro,
      frenchName: 'Metro',
      englishName: 'Metro',
      logoEmoji: '🏬',
      primaryColor: Color(0xFFED1C24),
      description: 'Magasin premium avec large sélection',
      priceMultiplier: 1.20,
    ),
    GroceryStore.walmart: StoreInfo(
      store: GroceryStore.walmart,
      frenchName: 'Walmart',
      englishName: 'Walmart',
      logoEmoji: '🛒',
      primaryColor: Color(0xFF004C91),
      description: 'Grande surface avec prix compétitifs',
      priceMultiplier: 0.90,
    ),
    GroceryStore.costco: StoreInfo(
      store: GroceryStore.costco,
      frenchName: 'Costco',
      englishName: 'Costco',
      logoEmoji: '📦',
      primaryColor: Color(0xFFE31837),
      description: 'Magasin-entrepôt pour achats en gros',
      priceMultiplier: 0.75,
    ),
    GroceryStore.loblaws: StoreInfo(
      store: GroceryStore.loblaws,
      frenchName: 'Loblaws',
      englishName: 'Loblaws',
      logoEmoji: '🛒',
      primaryColor: Color(0xFF0066CC),
      description: 'Magasin premium avec produits de qualité',
      priceMultiplier: 1.10,
    ),
    GroceryStore.nofrills: StoreInfo(
      store: GroceryStore.nofrills,
      frenchName: 'No Frills',
      englishName: 'No Frills',
      logoEmoji: '💵',
      primaryColor: Color(0xFFFEDB00),
      description: 'Magasin discount avec prix bas',
      priceMultiplier: 0.85,
    ),
    GroceryStore.realCanadianSuperstore: StoreInfo(
      store: GroceryStore.realCanadianSuperstore,
      frenchName: 'Real Canadian Superstore',
      englishName: 'Real Canadian Superstore',
      logoEmoji: '🇨🇦',
      primaryColor: Color(0xFFE60012),
      description: 'Grande surface canadienne polyvalente',
      priceMultiplier: 0.95,
    ),
    GroceryStore.saveOnFoods: StoreInfo(
      store: GroceryStore.saveOnFoods,
      frenchName: 'Save-On-Foods',
      englishName: 'Save-On-Foods',
      logoEmoji: '🥦',
      primaryColor: Color(0xFF0066CC),
      description: 'Magasin avec produits frais',
      priceMultiplier: 1.05,
    ),
    GroceryStore.safeway: StoreInfo(
      store: GroceryStore.safeway,
      frenchName: 'Safeway',
      englishName: 'Safeway',
      logoEmoji: '🛒',
      primaryColor: Color(0xFFE60012),
      description: 'Magasin standard',
      priceMultiplier: 1.00,
    ),
    GroceryStore.sobeys: StoreInfo(
      store: GroceryStore.sobeys,
      frenchName: 'Sobeys',
      englishName: 'Sobeys',
      logoEmoji: '🛍️',
      primaryColor: Color(0xFF0066CC),
      description: 'Magasin avec produits variés',
      priceMultiplier: 1.05,
    ),
    GroceryStore.independent: StoreInfo(
      store: GroceryStore.independent,
      frenchName: 'Independent',
      englishName: 'Independent',
      logoEmoji: '🏪',
      primaryColor: Color(0xFF0066CC),
      description: 'Épicerie indépendante',
      priceMultiplier: 1.08,
    ),
    GroceryStore.foodBasics: StoreInfo(
      store: GroceryStore.foodBasics,
      frenchName: 'Food Basics',
      englishName: 'Food Basics',
      logoEmoji: '💰',
      primaryColor: Color(0xFFE60012),
      description: 'Magasin discount',
      priceMultiplier: 0.88,
    ),
    GroceryStore.freshCo: StoreInfo(
      store: GroceryStore.freshCo,
      frenchName: 'FreshCo',
      englishName: 'FreshCo',
      logoEmoji: '🥬',
      primaryColor: Color(0xFF00A859),
      description: 'Magasin axé sur les produits frais',
      priceMultiplier: 0.90,
    ),
    GroceryStore.tnt: StoreInfo(
      store: GroceryStore.tnt,
      frenchName: 'T&T Supermarket',
      englishName: 'T&T Supermarket',
      logoEmoji: '🥟',
      primaryColor: Color(0xFFE60012),
      description: 'Supermarché asiatique',
      priceMultiplier: 0.95,
    ),
    GroceryStore.adonis: StoreInfo(
      store: GroceryStore.adonis,
      frenchName: 'Adonis',
      englishName: 'Adonis',
      logoEmoji: '🌍',
      primaryColor: Color(0xFF0066CC),
      description: 'Supermarché méditerranéen',
      priceMultiplier: 0.92,
    ),
    GroceryStore.pa: StoreInfo(
      store: GroceryStore.pa,
      frenchName: 'PA',
      englishName: 'PA',
      logoEmoji: '🏪',
      primaryColor: Color(0xFFE60012),
      description: 'Marché urbain abordable',
      priceMultiplier: 0.87,
    ),
    GroceryStore.generic: StoreInfo(
      store: GroceryStore.generic,
      frenchName: 'Prix moyen',
      englishName: 'Average Price',
      logoEmoji: '📊',
      primaryColor: Color(0xFF757575),
      description: 'Valeur moyenne du marché',
      priceMultiplier: 1.00,
    ),
  };

  static const Map<Province, String> _provinceNamesFr = {
    Province.quebec: 'Québec',
    Province.ontario: 'Ontario',
    Province.alberta: 'Alberta',
    Province.britishColumbia: 'Colombie-Britannique',
    Province.manitoba: 'Manitoba',
    Province.saskatchewan: 'Saskatchewan',
    Province.novaScotia: 'Nouvelle-Écosse',
    Province.newBrunswick: 'Nouveau-Brunswick',
    Province.newfoundland: 'Terre-Neuve-et-Labrador',
    Province.princeEdwardIsland: 'Île-du-Prince-Édouard',
    Province.yukon: 'Yukon',
    Province.northwestTerritories: 'Territoires du Nord-Ouest',
    Province.nunavut: 'Nunavut',
  };

  static const Map<Province, String> _provinceNamesEn = {
    Province.quebec: 'Quebec',
    Province.ontario: 'Ontario',
    Province.alberta: 'Alberta',
    Province.britishColumbia: 'British Columbia',
    Province.manitoba: 'Manitoba',
    Province.saskatchewan: 'Saskatchewan',
    Province.novaScotia: 'Nova Scotia',
    Province.newBrunswick: 'New Brunswick',
    Province.newfoundland: 'Newfoundland and Labrador',
    Province.princeEdwardIsland: 'Prince Edward Island',
    Province.yukon: 'Yukon',
    Province.northwestTerritories: 'Northwest Territories',
    Province.nunavut: 'Nunavut',
  };

  static final RegExp _quantityPattern = RegExp(
    r'(\d+[.,]?\d*\s*(?:kg|g|ml|l|lb|oz|unite|unit|pièce|piece|tasse|cup|cas|cac|c\.à\.s|c\.à\.c|tbs|tsp)?)',
    caseSensitive: false,
  );

  static List<StoreInfo> getAllStores() => _storeInfo.values.toList();

  static String formatCost(double cost, bool isFrench) =>
      isFrench ? '--' : '--';

  static String getBudgetMessage(double cost, bool isFrench) =>
      isFrench ? 'Suivi des prix désactivé' : 'Pricing disabled';

  static StoreInfo? getStoreInfo(GroceryStore store) => _storeInfo[store];

  static String getStoreName(GroceryStore store, bool isFrench) {
    final info = _storeInfo[store];
    if (info == null) return store.name;
    return isFrench ? info.frenchName : info.englishName;
  }

  static String getProvinceName(Province province, bool isFrench) {
    return isFrench
        ? _provinceNamesFr[province] ?? province.name
        : _provinceNamesEn[province] ?? province.name;
  }

  static Province? provinceFromString(String? value) {
    if (value == null) return null;
    try {
      return Province.values.firstWhere(
        (element) => element.name == value,
      );
    } catch (_) {
      return null;
    }
  }

  static GroceryStore? storeFromString(String? value) {
    if (value == null) return null;
    try {
      return GroceryStore.values.firstWhere(
        (element) => element.name == value,
      );
    } catch (_) {
      return null;
    }
  }

  static Future<List<GroceryItem>> parseGroceryList(
    String groceryListText,
    Province province, {
    bool isFrench = true,
    GroceryStore? store,
  }) async {
    final items = <GroceryItem>[];
    final lines = groceryListText.split('\n');
    bool inListSection = false;

    bool isCategoryHeader(String text) =>
        text.contains('PROTÉINES') ||
        text.contains('PROTEINS') ||
        text.contains('FÉCULENTS') ||
        text.contains('STARCHES') ||
        text.contains('LÉGUMES') ||
        text.contains('VEGETABLES') ||
        text.contains('ÉPICES') ||
        text.contains('SPICES') ||
        text.contains('ESSENTIELS') ||
        text.contains('ESSENTIALS');

    bool isTipsHeader(String text) =>
        text.contains('Conseils') || text.contains('Tips');

    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;

      if (isCategoryHeader(trimmed)) {
        inListSection = true;
        continue;
      }
      if (isTipsHeader(trimmed) && !trimmed.startsWith('-')) {
        inListSection = false;
        continue;
      }

      if (inListSection && trimmed.startsWith('-')) {
        final parsed = await _parseLine(
          trimmed.substring(1).trim(),
          store,
          province,
        );
        if (parsed != null) {
          items.add(parsed);
        }
      }
    }

    return items;
  }

  static Future<GroceryItem?> _parseLine(
    String raw,
    GroceryStore? store,
    Province province,
  ) async {
    var name = raw;
    var quantity = '';

    // Retirer "(promo)" du nom s'il est présent (l'IA peut l'ajouter)
    final promoPattern = RegExp(r'\s*\(promo\)\s*$', caseSensitive: false);
    name = name.replaceAll(promoPattern, '').trim();

    final quantityMatch = _quantityPattern.firstMatch(raw);
    if (quantityMatch != null) {
      quantity = quantityMatch.group(0)?.trim() ?? '';
      name = name.replaceFirst(quantityMatch.group(0) ?? '', '').trim();
    }

    if (name.isEmpty) return null;

    const defaultPriceLabel = '--';

    return GroceryItem(
      name: name,
      quantity: quantity.isNotEmpty ? quantity : '1',
      formattedPrice: defaultPriceLabel,
      formattedRegularPrice: defaultPriceLabel,
      store: store,
    );
  }

  static Future<double> calculateTotalCost(
    String groceryListText,
    Province province, {
    bool isFrench = true,
    GroceryStore? store,
  }) async {
    return 0.0;
  }

  static List<GroceryItem> comparePricesAcrossStores(
    String itemName,
    String quantity,
    Province province, {
    bool isFrench = true,
    List<GroceryStore>? stores,
  }) {
    return const [];
  }

  static Future<Map<GroceryStore, double>> findBestStoreForList(
    String groceryListText,
    Province province, {
    bool isFrench = true,
    List<GroceryStore>? stores,
  }) async {
    return {};
  }
}

