import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app_localizations.dart';
import '../../services/expiration_service.dart';
import '../../services/firestore_service.dart';
import '../guides/page_guide_widget.dart';
import 'barcode_scanner_page.dart';
import 'ingredient_categories.dart';

class Ingredient {
  String name;
  double quantity;
  String unit;
  String? formatDetail;
  DateTime purchaseDate;
  String category; // Nouvelle propriété pour la catégorie
  DateTime? expirationDate; // Date de péremption (optionnel)
  int? shelfLifeDays; // Durée de conservation en jours (optionnel)
  String?
      userSelectedStorage; // Emplacement choisi manuellement par l'utilisateur

  Ingredient({
    required this.name,
    required this.quantity,
    required this.unit,
    this.formatDetail,
    required this.purchaseDate,
    String? category, // Optionnel pour compatibilité
    this.expirationDate, // Optionnel pour compatibilité
    this.shelfLifeDays, // Optionnel pour compatibilité
    this.userSelectedStorage, // Optionnel pour compatibilité
  }) : category = category ?? 'divers'; // Par défaut "divers"

  Map<String, dynamic> toJson() => {
        'name': name,
        'quantity': quantity,
        'unit': unit,
        'formatDetail': formatDetail,
        'purchaseDate': purchaseDate.toIso8601String(),
        'category': category, // Sauvegarder la catégorie
        'expirationDate': expirationDate
            ?.toIso8601String(), // Sauvegarder la date de péremption
        'shelfLifeDays': shelfLifeDays, // Sauvegarder la durée de conservation
        'userSelectedStorage':
            userSelectedStorage, // Sauvegarder l'emplacement choisi manuellement
      };

  factory Ingredient.fromJson(Map<String, dynamic> json) => Ingredient(
        name: json['name'],
        quantity: (json['quantity'] as num).toDouble(),
        unit: json['unit'] ?? 'pièce(s)',
        formatDetail: json['formatDetail'] as String?,
        purchaseDate:
            DateTime.tryParse(json['purchaseDate'] ?? '') ?? DateTime.now(),
        category: json['category']
            as String?, // Charger la catégorie (peut être null pour anciens items)
        expirationDate: json['expirationDate'] != null
            ? DateTime.tryParse(json['expirationDate'])
            : null, // Charger la date de péremption si présente
        shelfLifeDays: json['shelfLifeDays']
            as int?, // Charger la durée de conservation si présente
        userSelectedStorage: json['userSelectedStorage']
            as String?, // Charger l'emplacement choisi manuellement
      );

  /// Calcule le nombre de jours restants avant expiration
  /// Retourne null si pas de date de péremption
  int? get daysUntilExpiration {
    if (expirationDate == null) return null;
    final now = DateTime.now();
    final difference = expirationDate!.difference(now).inDays;
    return difference;
  }

  /// Retourne true si le produit est expiré
  bool get isExpired {
    if (expirationDate == null) return false;
    return DateTime.now().isAfter(expirationDate!);
  }

  /// Retourne le statut d'expiration (safe, warning, critical, expired)
  ExpirationStatus get expirationStatus {
    if (expirationDate == null) return ExpirationStatus.unknown;
    final days = daysUntilExpiration;
    if (days == null) return ExpirationStatus.unknown;
    if (days < 0) return ExpirationStatus.expired;
    if (days == 0) return ExpirationStatus.critical;
    if (days <= 3) return ExpirationStatus.warning;
    return ExpirationStatus.safe;
  }
}

/// Statut d'expiration d'un ingrédient
enum ExpirationStatus {
  unknown, // Pas de date de péremption
  safe, // > 3 jours restants
  warning, // 1-3 jours restants
  critical, // Expire aujourd'hui
  expired, // Expiré
}

class BaseStoragePage extends StatefulWidget {
  final String title;
  final String storageKey;
  final String itemType;
  final String emptyMessage;
  final IconData icon;

  const BaseStoragePage({
    super.key,
    required this.title,
    required this.storageKey,
    required this.itemType,
    required this.emptyMessage,
    required this.icon,
  });

  @override
  State<BaseStoragePage> createState() => _BaseStoragePageState();
}

class _BaseStoragePageState extends State<BaseStoragePage> {
  List<Ingredient> _items = [];
  List<String> _itemDocIds = [];
  Map<String, String> _itemDocIdByKey = {};
  String _itemsFingerprint = '';
  final FirestoreService _firestoreService = FirestoreService();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _quantityController = TextEditingController();
  final TextEditingController _formatController = TextEditingController();
  DateTime? _selectedPurchaseDate;
  DateTime? _selectedExpirationDate; // Date de péremption sélectionnée
  bool _autoCalculateExpiration = true; // Calcul automatique activé par défaut
  String? _selectedCategory; // Catégorie sélectionnée
  String?
      _selectedDestination; // Destination sélectionnée (pour déplacer entre inventaires)
  final Map<String, bool> _expandedCategories =
      {}; // État d'expansion des catégories

  final List<String> _units = const [
    'pièce(s)',
    'canne(s)',
    'boîte(s)',
    'paquet(s)',
    'sachet(s)',
    'bouteille(s)',
    'g',
    'kg',
    'ml',
    'L',
    'tasse(s)',
    'c. à soupe',
    'c. à thé',
  ];
  String? _selectedUnit;

  @override
  void initState() {
    super.initState();
    _loadItems();
    // AUTO-CORRECTION : Migrer les items mal placés au démarrage
    _migrateMisplacedItems();
  }

  Map<String, dynamic> _normalizeFirestoreData(Map<String, dynamic> data) {
    final normalized = Map<String, dynamic>.from(data);

    void normalizeDateField(String key) {
      final value = normalized[key];
      if (value is Timestamp) {
        normalized[key] = value.toDate().toIso8601String();
      } else if (value is DateTime) {
        normalized[key] = value.toIso8601String();
      }
    }

    normalizeDateField('purchaseDate');
    normalizeDateField('expirationDate');

    return normalized;
  }

  void _syncFirestoreItems(List<Ingredient> items, List<String> docIds) {
    if (!mounted) return;
    final fingerprint = _computeItemsFingerprint(items, docIds);
    if (fingerprint == _itemsFingerprint) return;
    final mappedDocIds = <String, String>{};
    for (var i = 0; i < items.length; i++) {
      if (i < docIds.length) {
        mappedDocIds[_buildItemKey(items[i])] = docIds[i];
      }
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        _items = items;
        _itemDocIds = docIds;
        _itemDocIdByKey = mappedDocIds;
        _itemsFingerprint = fingerprint;
      });
    });
  }

  String _computeItemsFingerprint(
      List<Ingredient> items, List<String> docIds) {
    final buffer = StringBuffer();
    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      buffer
        ..write(i < docIds.length ? docIds[i] : '')
        ..write('|')
        ..write(item.name)
        ..write('|')
        ..write(item.quantity)
        ..write('|')
        ..write(item.unit)
        ..write('|')
        ..write(item.category)
        ..write('|')
        ..write(item.purchaseDate.toIso8601String())
        ..write('|')
        ..write(item.expirationDate?.toIso8601String() ?? '')
        ..write('|')
        ..write(item.shelfLifeDays ?? '')
        ..write('|')
        ..write(item.userSelectedStorage ?? '')
        ..write(';');
    }
    return buffer.toString();
  }

  String _buildItemKey(Ingredient item) {
    return [
      item.name.toLowerCase(),
      item.quantity.toString(),
      item.unit,
      item.purchaseDate.toIso8601String(),
    ].join('|');
  }

  int _findIndexForItem(Ingredient item) {
    final key = _buildItemKey(item);
    return _items.indexWhere((i) => _buildItemKey(i) == key);
  }

  /// Vérifie si un item est une épice (pour séparation stricte)
  bool _isSpice(String itemName) {
    final name = itemName.toLowerCase();
    final spiceKeywords = [
      'sel',
      'poivre',
      'cannelle',
      'paprika',
      'curcuma',
      'cumin',
      'gingembre',
      'muscade',
      'girofle',
      'cardamome',
      'anis',
      'fenouil',
      'safran',
      'vanille',
      'thym',
      'romarin',
      'origan',
      'basilic',
      'persil',
      'laurier',
      'sauge',
      'menthe',
      'estragon',
      'cerfeuil',
      'aneth',
      'ciboulette',
      'herbe',
      'épice',
      'epice',
      'piment',
      'harissa',
      'curry',
      'garam masala',
      'ras el hanout',
      'quatre épices',
      'cinq épices',
      'herbes de provence',
      'piment de cayenne',
      'pimenton',
      'sumac',
      'zaatar',
      'baharat'
    ];
    return spiceKeywords.any((keyword) => name.contains(keyword));
  }

  /// Convertit un nom de catégorie (affichage) vers l'ID de catégorie (CategoryManager)
  String _normalizeCategoryId(String categoryName) {
    // Pour les épices, ne pas normaliser car elles ont déjà les bons IDs
    if (widget.storageKey == 'ingredients_epices') {
      // Vérifier si c'est déjà un ID valide pour les épices
      final validEpiceIds = [
        'epices_douces',
        'epices_fortes',
        'herbes',
        'melanges_epices',
        'sel_poivre',
        'divers'
      ];
      if (validEpiceIds.contains(categoryName)) {
        return categoryName;
      }
      // Si c'est un nom d'affichage, essayer de le convertir
      final epiceNameMap = {
        'Épices douces': 'epices_douces',
        'Épices fortes': 'epices_fortes',
        'Herbes séchées': 'herbes',
        'Mélanges d\'épices': 'melanges_epices',
        'Sel & Poivre': 'sel_poivre',
        'Autres': 'divers',
        'Divers': 'divers',
      };
      if (epiceNameMap.containsKey(categoryName)) {
        return epiceNameMap[categoryName]!;
      }
      // Sinon, retourner tel quel (peut-être déjà un ID valide)
      return categoryName;
    }

    // Mapping des noms d'affichage vers les IDs de CategoryManager
    final categoryMap = {
      // Catégories Garde-Manger
      'Conserves & Cannages': 'conserves',
      'Féculents & Céréales': 'cereales_pates',
      'Pâtisserie & Ingrédients': 'produits_secs',
      'Noix & Graines':
          'produits_secs', // Note: Noix & Graines n'existe pas dans CategoryManager, utiliser produits_secs
      'Sauces & Condiments': 'condiments_epices',
      // Catégories Frigo
      'Fruits & Légumes': 'fruits_legumes',
      'Viandes & Poissons': 'viandes_poissons',
      'Produits Laitiers & Oeufs': 'produits_laitiers_oeufs',
      'Boulangerie': 'boulangerie',
      'Condiments & Épices': 'condiments_epices',
      // Divers
      'Autres': 'divers',
      'Divers': 'divers',
    };

    // Si trouvé dans le mapping, retourner l'ID
    if (categoryMap.containsKey(categoryName)) {
      return categoryMap[categoryName]!;
    }

    // Sinon, essayer de convertir automatiquement
    return categoryName
        .toLowerCase()
        .replaceAll(' ', '_')
        .replaceAll('&', '')
        .replaceAll('é', 'e')
        .replaceAll('è', 'e')
        .replaceAll('ê', 'e')
        .replaceAll('à', 'a')
        .replaceAll('ô', 'o')
        .replaceAll('ù', 'u')
        .replaceAll('ç', 'c');
  }

  /// Convertit un ID de catégorie vers le nom d'affichage
  String _getCategoryDisplayName(String categoryId) {
    // Utiliser CategoryManager pour obtenir le nom d'affichage
    final category =
        CategoryManager.findCategory(categoryId, widget.storageKey);
    if (category != null) {
      return category.name;
    }

    // Fallback pour les anciennes catégories
    final displayNameMap = {
      'conserves': 'Conserves',
      'cereales_pates': 'Céréales & Pâtes',
      'produits_secs': 'Produits secs',
      'condiments_epices': 'Condiments & Épices',
      'divers': 'Divers',
    };

    return displayNameMap[categoryId] ?? categoryId;
  }

  /// Normalise une unité pour qu'elle corresponde à une valeur de la liste _units
  /// Exemples: "boîtes" → "boîte(s)", "cannes" → "canne(s)", "paquets" → "paquet(s)"
  String _normalizeUnit(String unit) {
    if (unit.isEmpty) {
      return _units.first;
    }

    // Si l'unité est déjà dans la liste, la retourner telle quelle
    if (_units.contains(unit)) {
      return unit;
    }

    // Mapping des variantes vers les unités standardisées
    final unitMap = {
      // Variantes de "boîte"
      'boîtes': 'boîte(s)',
      'boites': 'boîte(s)',
      'boite': 'boîte(s)',
      'boîte': 'boîte(s)',
      // Variantes de "canne"
      'cannes': 'canne(s)',
      'canne': 'canne(s)',
      // Variantes de "paquet"
      'paquets': 'paquet(s)',
      'paquet': 'paquet(s)',
      // Variantes de "sachet"
      'sachets': 'sachet(s)',
      'sachet': 'sachet(s)',
      // Variantes de "bouteille"
      'bouteilles': 'bouteille(s)',
      'bouteille': 'bouteille(s)',
      // Variantes de "pièce"
      'pièces': 'pièce(s)',
      'pieces': 'pièce(s)',
      'pièce': 'pièce(s)',
      'piece': 'pièce(s)',
      // Variantes de "tasse"
      'tasses': 'tasse(s)',
      'tasse': 'tasse(s)',
    };

    // Normaliser la casse et les espaces
    final normalized = unit.trim().toLowerCase();

    // Chercher dans le mapping
    if (unitMap.containsKey(normalized)) {
      return unitMap[normalized]!;
    }

    // Si pas trouvé, chercher une correspondance partielle
    for (final standardUnit in _units) {
      final standardLower = standardUnit.toLowerCase();
      final unitLower = normalized.toLowerCase();

      // Si l'unité commence par les mêmes caractères (ex: "boîte" dans "boîte(s)")
      if (standardLower.startsWith(unitLower) ||
          unitLower.startsWith(standardLower.split('(')[0])) {
        return standardUnit;
      }
    }

    // Si aucune correspondance, retourner la première unité par défaut
    return _units.first;
  }

  /// Catégorisation spécifique pour le Garde-Manger (règles personnalisées)
  /// NOTE : Les épices sont exclues (elles vont dans ingredients_epices)
  /// RETOURNE L'ID DE CATÉGORIE (pas le nom d'affichage) pour compatibilité avec CategoryManager
  String _getGardeMangerCategory(String itemName) {
    final name = itemName.toLowerCase().trim();

    // EXCLUSION : Si c'est une épice, ne pas la catégoriser ici (elle va dans ingredients_epices)
    // Cette fonction ne sera appelée que si l'item est déjà dans le Garde-Manger,
    // mais on laisse cette vérification pour sécurité
    if (_isSpice(itemName)) {
      return 'divers'; // Par défaut, mais normalement ne devrait pas arriver ici
    }

    // 2. FÉCULENTS & CÉRÉALES (EXCEPTION PATATES : ici même si c'est un légume)
    // PRIORITÉ : Vérifier les patates EN PREMIER pour éviter qu'elles soient dans "Conserves"
    if (name.contains('patate') || name.contains('pomme de terre')) {
      return 'cereales_pates';
    }

    // 1. CONSERVES & CANNAGES
    if (name.contains('canne') ||
        name.contains('conserve') ||
        name.contains('pot') ||
        name.contains('boîte') ||
        name.contains('boite') ||
        name.contains('maïs') ||
        name.contains('mais') ||
        name.contains('pois') ||
        name.contains('soupe') ||
        name.contains('thon') ||
        name.contains('haricot') ||
        name.contains('tomate')) {
      return 'conserves';
    }

    // 2. FÉCULENTS & CÉRÉALES (suite - patates déjà gérées plus haut)
    if (name.contains('pâte') ||
        name.contains('pate') ||
        name.contains('riz') ||
        name.contains('céréale') ||
        name.contains('cereale') ||
        name.contains('avoine') ||
        name.contains('quinoa') ||
        name.contains('couscous') ||
        name.contains('macaroni') ||
        name.contains('spaghetti') ||
        name.contains('penne') ||
        name.contains('fusilli') ||
        name.contains('tagliatelle') ||
        name.contains('linguine') ||
        name.contains('lasagne') ||
        name.contains('ravioli') ||
        name.contains('gnocchi') ||
        name.contains('nouilles') ||
        name.contains('boulgour') ||
        name.contains('orge') ||
        name.contains('semoule') ||
        (name.contains('farine') && !name.contains('sucre'))) {
      // Farine mais pas "farine de sucre"
      return 'cereales_pates';
    }

    // 3. PÂTISSERIE & INGRÉDIENTS
    if (name.contains('farine') ||
        name.contains('sucre') ||
        name.contains('levure') ||
        name.contains('cacao') ||
        name.contains('pépite') ||
        name.contains('pepite') ||
        name.contains('vanille') ||
        name.contains('poudre') ||
        name.contains('gâteau') ||
        name.contains('gateau') ||
        name.contains('mélange') ||
        name.contains('melange') ||
        name.contains('bicarbonate') ||
        name.contains('poudre à lever') ||
        name.contains('chocolat') ||
        name.contains('cassonade')) {
      return 'produits_secs';
    }

    // 4. NOIX & GRAINES
    if (name.contains('noix') ||
        name.contains('amande') ||
        name.contains('cajou') ||
        name.contains('arachide') ||
        name.contains('chia') ||
        name.contains('graine') ||
        name.contains('pistache') ||
        name.contains('noisette') ||
        name.contains('pécan') ||
        name.contains('pecan') ||
        name.contains('tournesol') ||
        name.contains('sésame') ||
        name.contains('sesame') ||
        name.contains('lin') ||
        name.contains('pavot')) {
      return 'produits_secs'; // Note: Noix & Graines n'existe pas dans CategoryManager, utiliser produits_secs
    }

    // 5. SAUCES & CONDIMENTS
    if (name.contains('sauce') ||
        name.contains('ketchup') ||
        name.contains('mayo') ||
        name.contains('mayonnaise') ||
        name.contains('vinaigrette') ||
        name.contains('marinade') ||
        name.contains('moutarde') ||
        name.contains('relish') ||
        name.contains('pesto') ||
        name.contains('tapenade') ||
        name.contains('chutney') ||
        name.contains('sauce soja') ||
        name.contains('sauce tamari') ||
        name.contains('sauce worcestershire')) {
      return 'condiments_epices';
    }

    // 6. AUTRES (Tout ce qui ne rentre pas ailleurs)
    return 'divers';
  }

  /// Détermine le bon storageKey selon le NOM DIRECT de l'ingrédient
  /// RÈGLE ABSOLUE : Viandes, Produits Laitiers, Fruits & Légumes → FRIGO
  /// IGNORE la page actuelle - la nature de l'aliment gagne toujours
  /// EXCEPTION : Patates → Garde-Manger (Féculents)
  /// ÉPICES : Séparation stricte → ingredients_epices
  String _getCorrectStorageKey(String itemName) {
    final name = itemName.toLowerCase().trim();

    // PRIORITÉ 1 : GESTION DES ÉPICES (Séparation stricte) : Toujours vers ingredients_epices
    if (_isSpice(itemName)) {
      return 'ingredients_epices';
    }

    // PRIORITÉ 2 : EXCEPTION PATATES : Force dans Garde-Manger (Féculents), pas Frigo
    if (name.contains('patate') || name.contains('pomme de terre')) {
      return 'ingredients_gardemanger';
    }

    // PRIORITÉ 3 : RÈGLE ABSOLUE - VIANDES & POISSONS → FRIGO
    if (name.contains('poulet') ||
        name.contains('boeuf') ||
        name.contains('bœuf') ||
        name.contains('porc') ||
        name.contains('steak') ||
        name.contains('haché') ||
        name.contains('saumon') ||
        name.contains('thon') ||
        name.contains('crevette') ||
        name.contains('viande') ||
        name.contains('saucisse') ||
        name.contains('jambon') ||
        name.contains('poisson') ||
        name.contains('dinde') ||
        name.contains('agneau') ||
        name.contains('veau') ||
        name.contains('bacon') ||
        name.contains('lardons')) {
      return 'ingredients_frigo';
    }

    // PRIORITÉ 4 : RÈGLE ABSOLUE - PRODUITS LAITIERS & OEUFS → FRIGO
    if (name.contains('lait') ||
        name.contains('beurre') ||
        name.contains('crème') ||
        name.contains('creme') ||
        name.contains('fromage') ||
        name.contains('cheddar') ||
        name.contains('mozzarella') ||
        name.contains('yogourt') ||
        name.contains('yaourt') ||
        name.contains('oeuf') ||
        name.contains('œuf') ||
        name.contains('margarine') ||
        name.contains('feta') ||
        name.contains('gouda') ||
        name.contains('emmental') ||
        name.contains('ricotta') ||
        name.contains('cottage') ||
        name.contains('parmesan')) {
      return 'ingredients_frigo';
    }

    // PRIORITÉ 5 : RÈGLE ABSOLUE - FRUITS & LÉGUMES → FRIGO (SAUF patates déjà gérées)
    // Vérification directe par mots-clés pour éviter toute confusion
    if (name.contains('avocat') ||
        name.contains('pomme') ||
        name.contains('banane') ||
        name.contains('raisin') ||
        name.contains('orange') ||
        name.contains('citron') ||
        name.contains('carotte') ||
        name.contains('oignon') ||
        name.contains('salade') ||
        name.contains('épinard') ||
        name.contains('epinard') ||
        name.contains('brocoli') ||
        name.contains('chou') ||
        name.contains('courgette') ||
        name.contains('poivron') ||
        name.contains('tomate') ||
        name.contains('ail') ||
        name.contains('concombre') ||
        name.contains('légume') ||
        name.contains('legume') ||
        name.contains('fruit') ||
        name.contains('fraise') ||
        name.contains('mangue') ||
        name.contains('kiwi') ||
        name.contains('ananas') ||
        name.contains('melon') ||
        name.contains('lime') ||
        name.contains('pêche') ||
        name.contains('peche') ||
        name.contains('pêche') ||
        name.contains('framboise') ||
        name.contains('myrtille') ||
        name.contains('cerise') ||
        name.contains('prune') ||
        name.contains('abricot') ||
        name.contains('pêche') ||
        name.contains('pastèque') ||
        name.contains('pasteque') ||
        name.contains('mûre') ||
        name.contains('mure') ||
        name.contains('cassis') ||
        name.contains('groseille') ||
        name.contains('asperge') ||
        name.contains('aubergine') ||
        name.contains('haricot vert') ||
        name.contains('petit pois') ||
        name.contains('courge') ||
        name.contains('potiron') ||
        name.contains('butternut') ||
        name.contains('patate douce') ||
        name.contains('radis') ||
        name.contains('navet') ||
        name.contains('céleri') ||
        name.contains('celeri') ||
        name.contains('fenouil') ||
        name.contains('artichaut') ||
        name.contains('poireau') ||
        name.contains('chou kale') ||
        name.contains('chou frisé') ||
        name.contains('chou-fleur') ||
        name.contains('chou fleur') ||
        name.contains('chou de bruxelles') ||
        name.contains('roquette') ||
        name.contains('laitue') ||
        name.contains('épinard') ||
        name.contains('epinard')) {
      return 'ingredients_frigo';
    }

    // PRIORITÉ 6 : Condiments frais → Frigo
    if (name.contains('mayonnaise') ||
        name.contains('mayo') ||
        name.contains('ketchup') ||
        name.contains('moutarde') ||
        name.contains('relish') ||
        name.contains('pesto') ||
        name.contains('tapenade') ||
        name.contains('vinaigrette')) {
      return 'ingredients_frigo';
    }

    // PRIORITÉ 7 : Boulangerie → Garde-Manger par défaut (peut être frais, mais on met au garde-manger)
    if (name.contains('pain') ||
        name.contains('bagel') ||
        name.contains('croissant') ||
        name.contains('tortilla') ||
        name.contains('pita') ||
        name.contains('brioche')) {
      return 'ingredients_gardemanger';
    }

    // DIVERS → Garde-Manger par défaut
    return 'ingredients_gardemanger';
  }

  /// AUTO-CORRECTION : Migre les items mal placés vers le bon storageKey
  Future<void> _migrateMisplacedItems() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Vérifier tous les storageKeys
      final storageKeys = [
        'ingredients_frigo',
        'ingredients_gardemanger',
        'ingredients_epices',
        'ingredients_congelateur'
      ];

      for (final storageKey in storageKeys) {
        final itemsJson = prefs.getStringList(storageKey) ?? [];
        final itemsToMove = <String>[];
        final itemsToKeep = <String>[];

        for (final itemJson in itemsJson) {
          try {
            final ingredient = Ingredient.fromJson(json.decode(itemJson));
            final correctKey = _getCorrectStorageKey(ingredient.name);

            // VÉRIFIER SI L'UTILISATEUR A CHOISI MANUELLEMENT OÙ METTRE CET ITEM (via scanner)
            final itemData = json.decode(itemJson) as Map<String, dynamic>;
            final userSelectedStorage =
                itemData['userSelectedStorage'] as String?;

            // Si l'utilisateur a choisi manuellement où mettre cet item, RESPECTER son choix
            if (userSelectedStorage != null &&
                userSelectedStorage == storageKey) {
              // L'utilisateur a choisi manuellement de mettre cet item ici, NE PAS le déplacer
              itemsToKeep.add(itemJson);
              continue;
            }

            // PRIORITÉ 1 : Si c'est une épice, FORCER vers ingredients_epices
            // SAUF si l'utilisateur a choisi manuellement de la mettre ailleurs
            if (_isSpice(ingredient.name) &&
                storageKey != 'ingredients_epices' &&
                userSelectedStorage == null) {
              itemsToMove.add(itemJson);
              continue;
            }

            // Si l'item est au mauvais endroit, le marquer pour déplacement
            // SAUF si l'utilisateur a choisi manuellement de le mettre ici
            if (correctKey != storageKey && userSelectedStorage == null) {
              itemsToMove.add(itemJson);
            } else {
              itemsToKeep.add(itemJson);
            }
          } catch (e) {
            // Garder les items invalides pour ne pas les perdre
            itemsToKeep.add(itemJson);
          }
        }

        // Sauvegarder les items qui restent
        if (itemsToKeep.length != itemsJson.length) {
          await prefs.setStringList(storageKey, itemsToKeep);
        }

        // Déplacer les items vers le bon endroit
        for (final itemJson in itemsToMove) {
          try {
            final ingredient = Ingredient.fromJson(json.decode(itemJson));
            final correctKey = _getCorrectStorageKey(ingredient.name);
            final correctList = prefs.getStringList(correctKey) ?? [];

            // Vérifier les doublons avant d'ajouter
            final name = ingredient.name.toLowerCase();
            final exists = correctList.any((existing) {
              try {
                final existingIngredient =
                    Ingredient.fromJson(json.decode(existing));
                return existingIngredient.name.toLowerCase() == name;
              } catch (e) {
                return false;
              }
            });

            if (!exists) {
              correctList.add(itemJson);
              await prefs.setStringList(correctKey, correctList);
            }
          } catch (e) {
            debugPrint('Erreur migration item: $e');
          }
        }
      }

      // Recharger les items si des migrations ont eu lieu
      if (mounted) {
        await _loadItems();
      }
    } catch (e) {
      debugPrint('Erreur migration items: $e');
    }
  }

  Future<void> _loadItems() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> itemsJson = prefs.getStringList(widget.storageKey) ?? [];

    // FILTRAGE STRICT : Ne garder que les items qui appartiennent vraiment à ce storageKey
    final List<Ingredient> loadedItems = [];
    final List<String> itemsToRemove = [];

    for (final itemJson in itemsJson) {
      try {
        // Décoder le JSON une seule fois
        final itemData = json.decode(itemJson) as Map<String, dynamic>;
        final ingredient = Ingredient.fromJson(itemData);

        // VÉRIFIER SI L'UTILISATEUR A CHOISI MANUELLEMENT OÙ METTRE CET ITEM (via scanner)
        // Si l'item a été ajouté via le scanner avec un choix utilisateur, RESPECTER ce choix
        final userSelectedStorage = itemData['userSelectedStorage'] as String?;

        // Si l'utilisateur a choisi manuellement où mettre cet item ET que c'est le bon storageKey, ne PAS rediriger
        if (userSelectedStorage != null &&
            userSelectedStorage == widget.storageKey) {
          // L'utilisateur a choisi manuellement de mettre cet item ici, RESPECTER son choix
          // Ne pas rediriger automatiquement
          loadedItems.add(ingredient);
          continue;
        }

        // PRIORITÉ 1 : Si c'est une épice et qu'on n'est pas sur la page Épices, la déplacer
        // SAUF si l'utilisateur a choisi manuellement de la mettre ailleurs
        if (_isSpice(ingredient.name) &&
            widget.storageKey != 'ingredients_epices' &&
            userSelectedStorage == null) {
          itemsToRemove.add(itemJson);
          final correctList = prefs.getStringList('ingredients_epices') ?? [];
          final name = ingredient.name.toLowerCase();
          final exists = correctList.any((existing) {
            try {
              final existingIngredient =
                  Ingredient.fromJson(json.decode(existing));
              return existingIngredient.name.toLowerCase() == name;
            } catch (e) {
              return false;
            }
          });
          if (!exists) {
            correctList.add(itemJson);
            await prefs.setStringList('ingredients_epices', correctList);
          }
          continue;
        }

        final correctKey = _getCorrectStorageKey(ingredient.name);

        // FILTRAGE CRITIQUE : Si l'item n'appartient pas à ce storageKey, le retirer IMMÉDIATEMENT
        // SAUF si l'utilisateur a choisi manuellement de le mettre ici (userSelectedStorage != null)
        if (correctKey != widget.storageKey && userSelectedStorage == null) {
          itemsToRemove.add(itemJson);
          debugPrint(
              '🔄 AUTO-REDIRECT: "${ingredient.name}" de ${widget.storageKey} → $correctKey');

          // Déplacer l'item vers le bon endroit
          final correctList = prefs.getStringList(correctKey) ?? [];
          // Vérifier les doublons
          final name = ingredient.name.toLowerCase();
          final exists = correctList.any((existing) {
            try {
              final existingIngredient =
                  Ingredient.fromJson(json.decode(existing));
              return existingIngredient.name.toLowerCase() == name;
            } catch (e) {
              return false;
            }
          });
          if (!exists) {
            correctList.add(itemJson);
            await prefs.setStringList(correctKey, correctList);
            debugPrint('✅ Item "${ingredient.name}" déplacé vers $correctKey');
          } else {
            debugPrint(
                '⚠️ Item "${ingredient.name}" existe déjà dans $correctKey, doublon évité');
          }
          continue; // Ne pas ajouter cet item à la liste actuelle
        }

        // CORRECTION : Normaliser les anciennes catégories (ex: "Conserves & Cannages" → "conserves")
        // MAIS préserver la catégorie si elle est valide (pas 'divers'/'autres')
        String normalizedCategory =
            ingredient.category.isNotEmpty ? ingredient.category : 'divers';

        // Vérifier d'abord si la catégorie stockée est déjà un ID valide
        final categories = CategoryManager.getCategories(widget.storageKey);
        final isValidCategoryId = categories.any((cat) =>
            cat.id == normalizedCategory ||
            _normalizeCategoryId(cat.id) == normalizedCategory ||
            cat.name == normalizedCategory);

        // Normaliser seulement si la catégorie n'est pas valide
        if (!isValidCategoryId &&
            normalizedCategory != 'divers' &&
            normalizedCategory != 'autres') {
          normalizedCategory = _normalizeCategoryId(normalizedCategory);
          // Vérifier à nouveau après normalisation
          final isValidAfterNormalization = categories.any((cat) =>
              cat.id == normalizedCategory ||
              _normalizeCategoryId(cat.id) == normalizedCategory ||
              cat.name == normalizedCategory);
          if (!isValidAfterNormalization) {
            // Si après normalisation ce n'est toujours pas valide, re-détecter
            normalizedCategory = await CategoryManager.detectCategory(
              ingredient.name,
              widget.storageKey,
            );
          }
        } else if (normalizedCategory == 'autres' ||
            normalizedCategory == 'divers' ||
            normalizedCategory.isEmpty) {
          // Seulement re-détecter si la catégorie est vraiment 'divers'/'autres'/vide
          normalizedCategory = await CategoryManager.detectCategory(
            ingredient.name,
            widget.storageKey,
          );
        }

        // Mettre à jour la catégorie normalisée
        ingredient.category = normalizedCategory;
        loadedItems.add(ingredient);
      } catch (e) {
        debugPrint('Erreur chargement item: $e');
      }
    }

    // Retirer les items mal placés de ce storageKey
    if (itemsToRemove.isNotEmpty) {
      final remainingItems =
          itemsJson.where((item) => !itemsToRemove.contains(item)).toList();
      await prefs.setStringList(widget.storageKey, remainingItems);
      debugPrint(
          '🗑️ ${itemsToRemove.length} item(s) retiré(s) de ${widget.storageKey} (redirection automatique)');
    }

    // CORRECTION : TRIER PAR CATÉGORIE pour éviter les sections en double
    loadedItems.sort((a, b) {
      // Trier d'abord par catégorie
      final categoryCompare = a.category.compareTo(b.category);
      if (categoryCompare != 0) return categoryCompare;
      // Si même catégorie, trier par nom
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });

    // Charger l'état d'expansion des catégories sauvegardé
    final expandedCategoriesJson =
        prefs.getString('expanded_categories_${widget.storageKey}');
    if (expandedCategoriesJson != null) {
      try {
        final Map<String, dynamic> savedState =
            json.decode(expandedCategoriesJson);
        savedState.forEach((key, value) {
          _expandedCategories[key] = value as bool;
        });
      } catch (e) {
        debugPrint('Erreur chargement état expansion: $e');
      }
    }

    setState(() {
      _items = loadedItems;

      // Initialiser l'état d'expansion des catégories (toutes ouvertes par défaut si pas sauvegardé)
      final categories = CategoryManager.getCategories(widget.storageKey);
      for (final category in categories) {
        // Utiliser l'état sauvegardé s'il existe, sinon true par défaut
        _expandedCategories[category.id] =
            _expandedCategories[category.id] ?? true;
      }
    });
  }

  /// Reclasse automatiquement tous les ingrédients avec la détection améliorée
  Future<void> _reclassifyAllItems() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.auto_awesome, color: Colors.blue),
            SizedBox(width: 12),
            Text('Reclasser automatiquement'),
          ],
        ),
        content: Text(
          'Voulez-vous reclasser automatiquement tous les ${_items.length} ingrédient${_items.length > 1 ? 's' : ''} dans les bonnes catégories ?\n\n'
          'Les catégories seront détectées automatiquement selon les noms des ingrédients.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
            ),
            child: const Text('Reclasser'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    int reclassifiedCount = 0;

    // CORRECTION : Reclasser TOUS les items, surtout ceux dans 'divers' ou 'autres'
    for (final item in _items) {
      final detectedCategory = await CategoryManager.detectCategory(
        item.name,
        widget.storageKey,
      );
      // Reclasser si la catégorie détectée est différente OU si l'item est dans 'divers'/'autres'
      if (item.category != detectedCategory ||
          item.category == 'divers' ||
          item.category == 'autres' ||
          item.category.isEmpty) {
        setState(() {
          item.category = detectedCategory;
        });
        reclassifiedCount++;
      }
    }

    await _saveItems();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            reclassifiedCount > 0
                ? '$reclassifiedCount ingrédient${reclassifiedCount > 1 ? 's' : ''} reclassé${reclassifiedCount > 1 ? 's' : ''} automatiquement !'
                : 'Tous les ingrédients sont déjà bien classés.',
          ),
          backgroundColor: reclassifiedCount > 0 ? Colors.green : Colors.blue,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  Future<void> _saveItems() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> itemsJson =
        _items.map((item) => json.encode(item.toJson())).toList();
    await prefs.setStringList(widget.storageKey, itemsJson);
  }

  /// Sauvegarde l'état d'expansion des catégories
  Future<void> _saveExpandedCategories() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final expandedJson = json.encode(_expandedCategories);
      await prefs.setString(
          'expanded_categories_${widget.storageKey}', expandedJson);
    } catch (e) {
      debugPrint('Erreur sauvegarde état expansion: $e');
    }
  }

  Future<void> _deleteItem({int? index, Ingredient? item}) async {
    final resolvedIndex =
        item != null ? _findIndexForItem(item) : (index ?? -1);
    final targetItem = item ??
        (resolvedIndex >= 0 && resolvedIndex < _items.length
            ? _items[resolvedIndex]
            : null);
    if (targetItem == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Erreur suppression: item introuvable'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
      return;
    }
    final key = _buildItemKey(targetItem);
    final mappedDocId = _itemDocIdByKey[key];
    final indexedDocId = resolvedIndex >= 0 && resolvedIndex < _itemDocIds.length
        ? _itemDocIds[resolvedIndex]
        : null;
    final docId = mappedDocId ?? indexedDocId ?? _findDocIdForItem(targetItem);

    try {
      if (docId != null) {
        await _firestoreService.deleteIngredient('user_test_1', docId);
      } else if (resolvedIndex >= 0 && resolvedIndex < _items.length) {
        setState(() {
          _items.removeAt(resolvedIndex);
        });
        await _saveItems();
      } else {
        throw Exception('DocId introuvable pour suppression');
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.instance.itemDeleted
                .replaceAll('%s', widget.itemType)),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur suppression: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  String? _findDocIdForItem(Ingredient item) {
    for (var i = 0; i < _items.length; i++) {
      final current = _items[i];
      if (current.name.toLowerCase() == item.name.toLowerCase() &&
          (current.quantity - item.quantity).abs() < 0.001 &&
          current.purchaseDate.toIso8601String() ==
              item.purchaseDate.toIso8601String()) {
        if (i < _itemDocIds.length) {
          return _itemDocIds[i];
        }
      }
    }
    return null;
  }

  /// Déplace un item vers un autre emplacement de stockage
  Future<void> _moveItemToStorage(int index, String targetStorageKey) async {
    if (index < 0 || index >= _items.length) return;

    final prefs = await SharedPreferences.getInstance();
    final item = _items[index];
    final docId = index < _itemDocIds.length ? _itemDocIds[index] : null;

    try {
      // Créer un nouvel Ingredient avec le userSelectedStorage mis à jour
      final movedIngredient = Ingredient(
        name: item.name,
        quantity: item.quantity,
        unit: item.unit,
        formatDetail: item.formatDetail,
        purchaseDate: item.purchaseDate,
        category: item.category,
        expirationDate: item.expirationDate,
        shelfLifeDays: item.shelfLifeDays,
        userSelectedStorage:
            targetStorageKey, // Marquer que l'utilisateur a choisi cet emplacement
      );

      if (docId != null) {
        await _firestoreService.updateIngredient(
          'user_test_1',
          docId,
          {
            ...movedIngredient.toJson(),
            'storageKey': targetStorageKey,
          },
        );
        setState(() {
          if (index < _items.length) {
            _items.removeAt(index);
          }
          if (index < _itemDocIds.length) {
            _itemDocIds.removeAt(index);
          }
        });
        if (mounted) {
          final destinationName = targetStorageKey == 'ingredients_frigo'
              ? 'Frigo'
              : (targetStorageKey == 'ingredients_epices'
                  ? 'Épices'
                  : 'Garde-Manger');
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content:
                  Text('✅ "${item.name}" a été déplacé vers le $destinationName'),
              backgroundColor: Theme.of(context).colorScheme.primary,
              duration: const Duration(seconds: 3),
            ),
          );
        }
        return;
      }

      // Retirer de l'ancien storageKey - méthode robuste par nom, quantité et date d'achat
      final oldList = prefs.getStringList(widget.storageKey) ?? [];
      final nameLower = item.name.toLowerCase();
      final purchaseDateStr = item.purchaseDate.toIso8601String();

      oldList.removeWhere((itemJson) {
        try {
          final itemData = json.decode(itemJson) as Map<String, dynamic>;
          final existingName = itemData['name']?.toString().toLowerCase() ?? '';
          final existingQty = (itemData['quantity'] as num?)?.toDouble() ?? 0.0;
          final existingPurchaseDate =
              itemData['purchaseDate']?.toString() ?? '';
          // Correspondre par nom, quantité ET date d'achat pour une correspondance unique
          return existingName == nameLower &&
              existingQty == item.quantity &&
              existingPurchaseDate == purchaseDateStr;
        } catch (_) {
          return false;
        }
      });
      await prefs.setStringList(widget.storageKey, oldList);

      // Ajouter au nouveau storageKey
      final newList = prefs.getStringList(targetStorageKey) ?? [];
      newList.add(json.encode(movedIngredient.toJson()));
      await prefs.setStringList(targetStorageKey, newList);

      // Retirer de la liste locale
      setState(() {
        if (index < _items.length) {
          _items.removeAt(index);
        }
      });

      // Afficher un message de confirmation
      if (mounted) {
        final destinationName = targetStorageKey == 'ingredients_frigo'
            ? 'Frigo'
            : (targetStorageKey == 'ingredients_epices'
                ? 'Épices'
                : 'Garde-Manger');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text('✅ "${item.name}" a été déplacé vers le $destinationName'),
            backgroundColor: Theme.of(context).colorScheme.primary,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      debugPrint('❌ Erreur lors du déplacement de l\'item: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors du déplacement: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  /// Affiche un dialogue de confirmation avant de supprimer tout l'inventaire
  Future<void> _showDeleteAllDialog() async {
    final isFrench = AppLocalizations.instance.isFrench;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        final theme = Theme.of(context);
        final colorScheme = theme.colorScheme;
        return AlertDialog(
        backgroundColor: colorScheme.surface,
        title: Text(
          (isFrench ? 'SUPPRIMER TOUT L\'INVENTAIRE' : 'DELETE ALL INVENTORY')
              .toUpperCase(),
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            color: colorScheme.onSurface,
            letterSpacing: 1.0,
          ),
        ),
        content: Text(
          (isFrench
                  ? 'ATTENTION : CETTE ACTION SUPPRIMERA TOUS LES ${widget.itemType.toUpperCase()}S DE VOTRE ${widget.title.toUpperCase()}.\n\nCETTE ACTION EST IRRÉVERSIBLE. ÊTES-VOUS SÛR DE VOULOIR CONTINUER ?'
                  : 'WARNING: THIS ACTION WILL DELETE ALL ${widget.itemType.toUpperCase()}S FROM YOUR ${widget.title.toUpperCase()}.\n\nTHIS ACTION IS IRREVERSIBLE. ARE YOU SURE YOU WANT TO CONTINUE?')
              .toUpperCase(),
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
            letterSpacing: 0.8,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            style: TextButton.styleFrom(
              side: BorderSide(color: colorScheme.outline, width: 1),
            ),
            child: Text(
              (isFrench ? 'ANNULER' : 'CANCEL').toUpperCase(),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
                letterSpacing: 1.0,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(
              side: BorderSide(color: colorScheme.outline, width: 2),
            ),
            child: Text(
              (isFrench ? 'SUPPRIMER TOUT' : 'DELETE ALL').toUpperCase(),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
                letterSpacing: 1.0,
              ),
            ),
          ),
        ],
      );
      },
    );

    if (confirmed == true) {
      await _deleteAllItems();
    }
  }

  /// Supprime tous les items de l'inventaire
  Future<void> _deleteAllItems() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(widget.storageKey);

    setState(() {
      _items.clear();
    });

    try {
      await _firestoreService.deleteInventoryForStorage(
        'user_test_1',
        widget.storageKey,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur suppression Firebase: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }

    if (mounted) {
      final isFrench = AppLocalizations.instance.isFrench;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isFrench
                ? '✅ Tous les ${widget.itemType}s ont été supprimés'
                : '✅ All ${widget.itemType}s have been deleted',
          ),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  void _showItemDialog({int? index, String? initialName, String? initialUnit}) {
    try {
      // Vérifier que l'index est valide avant d'éditer
      int? validIndex = index;
      if (index != null) {
        // Vérifications de sécurité supplémentaires
        if (index < 0 || index >= _items.length || _items.isEmpty) {
          debugPrint(
              '⚠️ Index invalide: $index, taille de la liste: ${_items.length}');
          // Si l'index est invalide, passer en mode création
          validIndex = null;
        } else {
          // Vérifier que l'item existe vraiment
          try {
            final testItem = _items[index];
            if (testItem.name.isEmpty) {
              debugPrint('⚠️ Item invalide à l\'index $index');
              validIndex = null;
            }
          } catch (e) {
            debugPrint(
                '⚠️ Erreur lors de la vérification de l\'item à l\'index $index: $e');
            validIndex = null;
          }
        }
      }

      // Recalculer isEditing avec la valeur finale de validIndex
      final bool isEditing =
          validIndex != null && validIndex >= 0 && validIndex < _items.length;

      if (isEditing) {
        // validIndex est garanti non-null et valide
        try {
          final item = _items[validIndex];
          _nameController.text = item.name;
          _quantityController.text = item.quantity.toString();
          // Normaliser l'unité pour qu'elle corresponde à une valeur de la liste _units
          _selectedUnit = _normalizeUnit(item.unit);
          _formatController.text = item.formatDetail ?? '';
          _selectedPurchaseDate = item.purchaseDate;
          // S'assurer que la catégorie n'est jamais vide et normaliser les anciennes catégories
          String category = item.category.isNotEmpty ? item.category : 'divers';
          // Normaliser les anciennes catégories (ex: "Conserves & Cannages" → "conserves")
          category = _normalizeCategoryId(category);
          _selectedCategory = category;
          _selectedExpirationDate = item.expirationDate;
          _autoCalculateExpiration = item.expirationDate == null;
          // Initialiser la destination avec l'emplacement actuel (ou celui choisi par l'utilisateur)
          _selectedDestination = item.userSelectedStorage ?? widget.storageKey;
        } catch (e) {
          debugPrint(
              '❌ Erreur lors du chargement de l\'item à l\'index $validIndex: $e');
          // En cas d'erreur, passer en mode création
          _nameController.text = initialName ?? '';
          _quantityController.text = '1';
          _selectedUnit = initialUnit ?? _units.first;
          _formatController.clear();
          _selectedPurchaseDate = DateTime.now();
          _selectedExpirationDate = null;
          _autoCalculateExpiration = true;
          _selectedCategory = 'divers';
          _selectedDestination = widget.storageKey;
        }
      } else {
        _nameController.text = initialName ?? '';
        _quantityController.text = '1';
        _selectedUnit = initialUnit ?? _units.first;
        _formatController.clear();
        _selectedPurchaseDate = DateTime.now();
        _selectedExpirationDate = null;
        _autoCalculateExpiration = true;
        // Détecter automatiquement la catégorie si un nom est fourni (avec mémoire)
        _selectedCategory = 'divers';
        _selectedDestination = widget.storageKey;
      }

      // Charger la catégorie initiale de façon asynchrone si nécessaire
      if (!isEditing && initialName != null && initialName.isNotEmpty) {
        CategoryManager.detectCategory(initialName, widget.storageKey)
            .then((detected) {
          if (mounted &&
              (_selectedCategory == 'divers' ||
                  _selectedCategory == 'autres')) {
            setState(() {
              _selectedCategory = detected;
            });
          }
        });
      }

      // Capturer validIndex et l'item original pour l'utiliser dans le StatefulBuilder
      final finalIndex = validIndex;
      // Sauvegarder une copie de l'item original au moment de l'ouverture du dialogue (si en mode édition)
      final Ingredient? originalItemForDeletion =
          isEditing && validIndex < _items.length
              ? Ingredient(
                  name: _items[validIndex].name,
                  quantity: _items[validIndex].quantity,
                  unit: _items[validIndex].unit,
                  formatDetail: _items[validIndex].formatDetail,
                  purchaseDate: _items[validIndex].purchaseDate,
                  category: _items[validIndex].category,
                  expirationDate: _items[validIndex].expirationDate,
                  shelfLifeDays: _items[validIndex].shelfLifeDays,
                  userSelectedStorage: _items[validIndex].userSelectedStorage,
                )
              : null;

      showDialog(
        context: context,
        builder: (context) {
          return StatefulBuilder(
            builder: (context, setStateInDialog) {
              final theme = Theme.of(context);
              final colorScheme = theme.colorScheme;
              return AlertDialog(
                backgroundColor: colorScheme.surface,
                title: Text(
                  (isEditing
                          ? AppLocalizations.instance.editItem
                              .replaceAll('%s', widget.itemType)
                          : AppLocalizations.instance.addItem
                              .replaceAll('%s', widget.itemType))
                      .toUpperCase(),
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: colorScheme.onSurface,
                    letterSpacing: 1.0,
                  ),
                ),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: _nameController,
                        autofocus: initialName == null ? true : false,
                        decoration: InputDecoration(
                          labelText: AppLocalizations.instance.itemName
                              .replaceAll('%s', widget.itemType)
                              .toUpperCase(),
                          labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurfaceVariant,
                            letterSpacing: 0.8,
                          ),
                          border: OutlineInputBorder(
                            borderSide:
                                BorderSide(color: colorScheme.outline, width: 1),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderSide:
                                BorderSide(color: colorScheme.outline, width: 1),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderSide:
                                BorderSide(color: colorScheme.primary, width: 2),
                          ),
                        ),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                          letterSpacing: 0.5,
                        ),
                        textCapitalization: TextCapitalization.sentences,
                        onChanged: (value) async {
                          // Détecter automatiquement la catégorie quand le nom change (pour nouveaux ET existants)
                          if (value.trim().isNotEmpty) {
                            // Utiliser l'emplacement actuellement sélectionné pour la détection
                            final currentStorageKey =
                                _selectedDestination ?? widget.storageKey;
                            final detectedCategory =
                                await CategoryManager.detectCategory(
                              value.trim(),
                              currentStorageKey,
                            );
                            setStateInDialog(() {
                              // Mettre à jour la catégorie si elle est différente
                              if (_selectedCategory != detectedCategory) {
                                _selectedCategory = detectedCategory;
                              }
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 16),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 2,
                            child: TextField(
                              controller: _quantityController,
                              decoration: InputDecoration(
                                labelText: AppLocalizations
                                    .instance.quantityLabel
                                    .toUpperCase(),
                                labelStyle: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black54,
                                  letterSpacing: 0.8,
                                ),
                                border: const OutlineInputBorder(
                                  borderSide: BorderSide(
                                      color: Colors.black87, width: 1),
                                ),
                                enabledBorder: const OutlineInputBorder(
                                  borderSide: BorderSide(
                                      color: Colors.black87, width: 1),
                                ),
                                focusedBorder: const OutlineInputBorder(
                                  borderSide: BorderSide(
                                      color: Colors.black87, width: 2),
                                ),
                              ),
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                                letterSpacing: 0.5,
                              ),
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              inputFormatters: <TextInputFormatter>[
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'^\d*\.?\d*'),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            flex: 3,
                            child: DropdownButtonFormField<String>(
                              value: _selectedUnit,
                              items: _units.map((String unit) {
                                return DropdownMenuItem<String>(
                                  value: unit,
                                  child: Text(
                                    unit.toUpperCase(),
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black87,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                );
                              }).toList(),
                              onChanged: (newValue) {
                                setStateInDialog(() {
                                  _selectedUnit = newValue;
                                });
                              },
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                                letterSpacing: 0.5,
                              ),
                              decoration: const InputDecoration(
                                border: OutlineInputBorder(
                                  borderSide: BorderSide(
                                      color: Colors.black87, width: 1),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderSide: BorderSide(
                                      color: Colors.black87, width: 1),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderSide: BorderSide(
                                      color: Colors.black87, width: 2),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _formatController,
                        decoration: const InputDecoration(
                          labelText: 'FORMAT / DESCRIPTION (500 ML, BIO, ETC.)',
                          labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.black54,
                            letterSpacing: 0.8,
                          ),
                          border: OutlineInputBorder(
                            borderSide:
                                BorderSide(color: Colors.black87, width: 1),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderSide:
                                BorderSide(color: Colors.black87, width: 1),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderSide:
                                BorderSide(color: Colors.black87, width: 2),
                          ),
                        ),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Sélecteur de destination (uniquement en mode édition)
                      if (isEditing) ...[
                        Builder(
                          builder: (context) {
                            // Liste des destinations possibles
                            final destinations = [
                              {
                                'key': 'ingredients_frigo',
                                'name': 'Frigo',
                                'icon': Icons.kitchen
                              },
                              {
                                'key': 'ingredients_gardemanger',
                                'name': 'Garde-manger',
                                'icon': Icons.shelves
                              },
                              {
                                'key': 'ingredients_epices',
                                'name': 'Épices',
                                'icon': Icons.spa
                              },
                            ];
                            return DropdownButtonFormField<String>(
                              value: _selectedDestination,
                              decoration: const InputDecoration(
                                labelText: 'Emplacement',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.location_on),
                                helperText:
                                    'Changer l\'emplacement de stockage',
                              ),
                              items: destinations.map((dest) {
                                return DropdownMenuItem<String>(
                                  value: dest['key'] as String,
                                  child: Row(
                                    children: [
                                      Icon(dest['icon'] as IconData,
                                          size: 20,
                                          color: Colors.grey.shade700),
                                      const SizedBox(width: 8),
                                      Text(dest['name'] as String),
                                    ],
                                  ),
                                );
                              }).toList(),
                              onChanged: (newValue) async {
                                setStateInDialog(() {
                                  _selectedDestination = newValue;
                                });
                                // Recalculer la catégorie avec le nouveau storageKey
                                if (newValue != null &&
                                    _nameController.text.trim().isNotEmpty) {
                                  final detectedCategory =
                                      await CategoryManager.detectCategory(
                                    _nameController.text.trim(),
                                    newValue,
                                  );
                                  setStateInDialog(() {
                                    _selectedCategory = detectedCategory;
                                  });
                                }
                              },
                            );
                          },
                        ),
                        const SizedBox(height: 16),
                      ],
                      // Sélecteur de catégorie (dynamique selon l'emplacement sélectionné)
                      Builder(
                        builder: (context) {
                          // Calculer les catégories disponibles pour l'emplacement actuel
                          final currentStorageKey =
                              _selectedDestination ?? widget.storageKey;
                          final categories =
                              CategoryManager.getCategories(currentStorageKey);
                          return DropdownButtonFormField<String>(
                            value: _selectedCategory != null &&
                                    categories.any(
                                        (cat) => cat.id == _selectedCategory)
                                ? _selectedCategory
                                : (categories.isNotEmpty
                                    ? categories.first.id
                                    : null),
                            decoration: const InputDecoration(
                              labelText: 'Catégorie',
                              border: OutlineInputBorder(),
                              prefixIcon: Icon(Icons.category),
                            ),
                            items: categories.map((category) {
                              return DropdownMenuItem<String>(
                                value: category.id,
                                child: Row(
                                  children: [
                                    Icon(category.icon,
                                        size: 20, color: category.color),
                                    const SizedBox(width: 8),
                                    Text(category.name),
                                  ],
                                ),
                              );
                            }).toList(),
                            onChanged: (newValue) async {
                              setStateInDialog(() {
                                _selectedCategory = newValue;
                              });
                              // APPRENTISSAGE : Si l'utilisateur change manuellement la catégorie, l'apprendre
                              if (newValue != null &&
                                  _nameController.text.trim().isNotEmpty) {
                                final currentDetected =
                                    await CategoryManager.detectCategory(
                                  _nameController.text.trim(),
                                  currentStorageKey,
                                );
                                // Si la catégorie choisie manuellement est différente de la détectée, l'apprendre
                                if (newValue != currentDetected &&
                                    newValue != 'divers' &&
                                    newValue != 'autres') {
                                  await CategoryManager.learnAssociation(
                                    _nameController.text.trim(),
                                    newValue,
                                    currentStorageKey,
                                  );
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                            '✓ Apprentissage enregistré ! L\'application retiendra ce choix.'),
                                        backgroundColor: Colors.green,
                                        duration: Duration(seconds: 2),
                                      ),
                                    );
                                  }
                                }
                              }
                            },
                          );
                        },
                      ),
                      const SizedBox(height: 16),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.calendar_today_rounded),
                        title: const Text('Date d\'achat'),
                        subtitle: Text(
                          _formatPurchaseDate(
                              _selectedPurchaseDate ?? DateTime.now()),
                        ),
                        trailing: TextButton(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate:
                                  _selectedPurchaseDate ?? DateTime.now(),
                              firstDate: DateTime.now()
                                  .subtract(const Duration(days: 365)),
                              lastDate: DateTime.now(),
                            );
                            if (picked != null) {
                              setStateInDialog(() {
                                _selectedPurchaseDate = picked;
                                // Recalculer la date de péremption si auto-calcul activé
                                if (_autoCalculateExpiration &&
                                    _selectedCategory != null) {
                                  final shelfLife =
                                      ExpirationService.suggestShelfLife(
                                    _nameController.text.trim(),
                                    _selectedCategory!,
                                    widget.storageKey,
                                  );
                                  _selectedExpirationDate =
                                      ExpirationService.calculateExpirationDate(
                                    picked,
                                    shelfLife,
                                  );
                                }
                              });
                            }
                          },
                          child: const Text('Modifier'),
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Section Date de péremption
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: Colors.black87,
                            width: 1,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'DATE DE PÉREMPTION',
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
                              color: Colors.black87,
                              height: 1,
                            ),
                            const SizedBox(height: 12),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Calculer automatiquement'),
                              subtitle: const Text(
                                  'Basé sur la catégorie et le type d\'ingrédient'),
                              value: _autoCalculateExpiration,
                              onChanged: (value) {
                                setStateInDialog(() {
                                  _autoCalculateExpiration = value;
                                  if (value &&
                                      _selectedCategory != null &&
                                      _selectedPurchaseDate != null) {
                                    // Calculer automatiquement
                                    final shelfLife =
                                        ExpirationService.suggestShelfLife(
                                      _nameController.text.trim(),
                                      _selectedCategory!,
                                      widget.storageKey,
                                    );
                                    _selectedExpirationDate = ExpirationService
                                        .calculateExpirationDate(
                                      _selectedPurchaseDate!,
                                      shelfLife,
                                    );
                                  } else if (!value) {
                                    // Laisser l'utilisateur choisir manuellement
                                    // Garder la date actuelle si elle existe
                                  }
                                });
                              },
                            ),
                            if (!_autoCalculateExpiration ||
                                _selectedExpirationDate != null) ...[
                              const SizedBox(height: 8),
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: Icon(
                                  _selectedExpirationDate != null
                                      ? Icons.calendar_month_rounded
                                      : Icons.calendar_today_rounded,
                                  color: _selectedExpirationDate != null
                                      ? _getExpirationColor(
                                          _selectedExpirationDate!)
                                      : Colors.grey,
                                ),
                                title: Text(
                                  _selectedExpirationDate != null
                                      ? _formatExpirationDate(
                                          _selectedExpirationDate!)
                                      : (AppLocalizations.instance.isFrench
                                          ? 'Aucune date sélectionnée'
                                          : 'No date selected'),
                                  style: TextStyle(
                                    color: _selectedExpirationDate != null
                                        ? _getExpirationColor(
                                            _selectedExpirationDate!)
                                        : Colors.grey,
                                  ),
                                ),
                                subtitle: _selectedExpirationDate != null
                                    ? Text(_getExpirationStatusText(
                                        _selectedExpirationDate!))
                                    : null,
                                trailing: TextButton(
                                  onPressed: () async {
                                    final picked = await showDatePicker(
                                      context: context,
                                      initialDate: _selectedExpirationDate ??
                                          (_selectedPurchaseDate ??
                                                  DateTime.now())
                                              .add(const Duration(days: 7)),
                                      firstDate: DateTime.now()
                                          .subtract(const Duration(days: 30)),
                                      lastDate: DateTime.now().add(
                                          const Duration(days: 1095)), // 3 ans
                                    );
                                    if (picked != null) {
                                      setStateInDialog(() {
                                        _selectedExpirationDate = picked;
                                        _autoCalculateExpiration = false;
                                      });
                                    }
                                  },
                                  child: Text(_selectedExpirationDate != null
                                      ? AppLocalizations.instance.editButton
                                      : (AppLocalizations.instance.isFrench
                                          ? 'Choisir'
                                          : 'Choose')),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  if (isEditing && finalIndex != null)
                    TextButton(
                      onPressed: () async {
                        final confirmed = await showDialog<bool>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: Text(AppLocalizations.instance.delete),
                            content: Text(
                              AppLocalizations.instance.isFrench
                                  ? 'Supprimer cet ingrédient ? Cette action est irréversible.'
                                  : 'Delete this item? This action is irreversible.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () =>
                                    Navigator.of(context).pop(false),
                                child: const Text('Annuler'),
                              ),
                              TextButton(
                                onPressed: () =>
                                    Navigator.of(context).pop(true),
                                child: Text(AppLocalizations.instance.delete),
                              ),
                            ],
                          ),
                        );
                        if (confirmed == true) {
                          Navigator.of(context).pop();
                          _deleteItem(
                            index: finalIndex,
                            item: finalIndex < _items.length
                                ? _items[finalIndex]
                                : null,
                          );
                        }
                      },
                      style: TextButton.styleFrom(
                        side:
                            const BorderSide(color: Colors.redAccent, width: 1),
                      ),
                      child: Text(
                        AppLocalizations.instance.delete.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.redAccent,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: TextButton.styleFrom(
                      side: const BorderSide(color: Colors.black87, width: 1),
                    ),
                    child: Text(
                      AppLocalizations.instance.cancel.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      side: const BorderSide(color: Colors.black87, width: 2),
                    ),
                    onPressed: () async {
                      final String name = _nameController.text.trim();
                      final double quantity =
                          double.tryParse(_quantityController.text) ?? 1.0;

                      if (name.isNotEmpty &&
                          _selectedUnit != null &&
                          _selectedCategory != null &&
                          _selectedDestination != null) {
                        // ═══════════════════════════════════════════════════════════════
                        // GESTION DE LA DESTINATION
                        // ═══════════════════════════════════════════════════════════════
                        // Si l'utilisateur a choisi une destination manuellement, l'utiliser
                        // Sinon, utiliser la détection automatique
                        String targetStorageKey = _selectedDestination!;

                        // Si l'utilisateur n'a pas changé la destination, utiliser la détection automatique
                        // (pour les nouveaux items ou si la destination n'a pas été modifiée)
                        if (!isEditing ||
                            _selectedDestination == widget.storageKey) {
                          final autoDetectedKey = _getCorrectStorageKey(name);
                          // Si la détection automatique suggère un autre endroit, l'utiliser
                          // (sauf si l'utilisateur a explicitement choisi une destination différente)
                          if (autoDetectedKey != widget.storageKey) {
                            targetStorageKey = autoDetectedKey;
                          }
                        }

                        final prefs = await SharedPreferences.getInstance();

                        // DEBUG : Afficher la décision de redirection
                        if (targetStorageKey != widget.storageKey) {
                          final destinationName =
                              targetStorageKey == 'ingredients_frigo'
                                  ? 'Frigo'
                                  : (targetStorageKey == 'ingredients_epices'
                                      ? 'Épices'
                                      : 'Garde-Manger');
                          debugPrint(
                              '🔄 REDIRECT: "$name" sera sauvegardé dans $targetStorageKey ($destinationName)');
                        }

                        // APPRENTISSAGE : Toujours apprendre quand l'utilisateur sauvegarde
                        await CategoryManager.learnAssociation(
                            name, _selectedCategory!, targetStorageKey);

                        // Calculer la durée de conservation si auto-calcul activé
                        int? shelfLifeDays;
                        if (_autoCalculateExpiration &&
                            _selectedCategory != null) {
                          shelfLifeDays = ExpirationService.suggestShelfLife(
                            name,
                            _selectedCategory!,
                            targetStorageKey,
                          );
                        } else if (_selectedExpirationDate != null &&
                            _selectedPurchaseDate != null) {
                          // Calculer la durée à partir des dates
                          shelfLifeDays = _selectedExpirationDate!
                              .difference(_selectedPurchaseDate!)
                              .inDays;
                        }

                        // Déterminer userSelectedStorage : si l'utilisateur a choisi manuellement une destination différente, la marquer
                        String? userSelectedStorage;
                        if (isEditing) {
                          // Si on édite et que l'utilisateur a changé l'emplacement, marquer le choix utilisateur
                          if (targetStorageKey != widget.storageKey) {
                            userSelectedStorage = targetStorageKey;
                          } else if (finalIndex != null &&
                              finalIndex < _items.length &&
                              _items[finalIndex].userSelectedStorage != null) {
                            // Préserver le choix utilisateur existant si on ne change pas d'emplacement
                            userSelectedStorage =
                                _items[finalIndex].userSelectedStorage;
                          }
                        } else {
                          // Pour un nouvel item, si l'utilisateur choisit un emplacement différent de celui détecté automatiquement, le marquer
                          if (targetStorageKey != widget.storageKey) {
                            userSelectedStorage = targetStorageKey;
                          }
                        }

                        final newIngredient = Ingredient(
                          name: name,
                          quantity: quantity,
                          unit: _selectedUnit!,
                          formatDetail: _formatController.text.trim().isEmpty
                              ? null
                              : _formatController.text.trim(),
                          purchaseDate: _selectedPurchaseDate ?? DateTime.now(),
                          category: _selectedCategory!,
                          expirationDate: _selectedExpirationDate,
                          shelfLifeDays: shelfLifeDays,
                          userSelectedStorage:
                              userSelectedStorage, // Inclure le choix utilisateur
                        );

                        final docId = finalIndex != null &&
                                finalIndex < _itemDocIds.length
                            ? _itemDocIds[finalIndex]
                            : null;

                        // GESTION DE LA SAUVEGARDE : Utiliser la destination choisie
                        if (isEditing &&
                            finalIndex != null &&
                            finalIndex >= 0 &&
                            finalIndex < _items.length) {
                          if (docId != null) {
                            await _firestoreService.updateIngredient(
                              'user_test_1',
                              docId,
                              {
                                ...newIngredient.toJson(),
                                'storageKey': targetStorageKey,
                              },
                            );
                            if (mounted) {
                              Navigator.of(context).pop();
                              if (targetStorageKey != widget.storageKey) {
                                final destinationName = targetStorageKey ==
                                        'ingredients_frigo'
                                    ? 'Frigo'
                                    : (targetStorageKey == 'ingredients_epices'
                                        ? 'Épices'
                                        : 'Garde-Manger');
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                        '✅ "$name" a été déplacé vers le $destinationName'),
                                    backgroundColor: Colors.blue,
                                    duration: const Duration(seconds: 3),
                                  ),
                                );
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('✅ Modifications enregistrées'),
                                    backgroundColor: Colors.green,
                                    duration: Duration(seconds: 2),
                                  ),
                                );
                              }
                            }
                            return;
                          }
                          // Si on édite, vérifier si l'item doit être déplacé
                          if (targetStorageKey != widget.storageKey) {
                            // Retirer de l'ancien storageKey - utiliser l'item original sauvegardé au moment de l'ouverture du dialogue
                            final oldList =
                                prefs.getStringList(widget.storageKey) ?? [];

                            if (originalItemForDeletion != null) {
                              // Méthode robuste : essayer d'abord de supprimer en comparant tous les champs importants
                              final originalJson =
                                  json.encode(originalItemForDeletion.toJson());
                              bool removed = oldList.remove(originalJson);

                              // Si ça n'a pas marché, utiliser la méthode de recherche par nom, quantité et date
                              if (!removed) {
                                final originalNameLower =
                                    originalItemForDeletion.name.toLowerCase();
                                final originalPurchaseDateStr =
                                    originalItemForDeletion.purchaseDate
                                        .toIso8601String();

                                oldList.removeWhere((itemJson) {
                                  try {
                                    final itemData = json.decode(itemJson)
                                        as Map<String, dynamic>;
                                    final existingName = itemData['name']
                                            ?.toString()
                                            .toLowerCase() ??
                                        '';
                                    final existingQty =
                                        (itemData['quantity'] as num?)
                                                ?.toDouble() ??
                                            0.0;
                                    final existingPurchaseDate =
                                        itemData['purchaseDate']?.toString() ??
                                            '';
                                    // Correspondre par nom, quantité ET date d'achat pour une correspondance unique
                                    return existingName == originalNameLower &&
                                        (existingQty -
                                                    originalItemForDeletion
                                                        .quantity)
                                                .abs() <
                                            0.001 && // Tolérance pour les doubles
                                        existingPurchaseDate ==
                                            originalPurchaseDateStr;
                                  } catch (_) {
                                    return false;
                                  }
                                });
                              }
                            }

                            await prefs.setStringList(
                                widget.storageKey, oldList);

                            // Ajouter au nouveau storageKey
                            final newList =
                                prefs.getStringList(targetStorageKey) ?? [];
                            newList.add(json.encode(newIngredient.toJson()));
                            await prefs.setStringList(
                                targetStorageKey, newList);

                            // Retirer de la liste locale et recharger pour s'assurer que tout est à jour
                            setState(() {
                              if (finalIndex < _items.length) {
                                _items.removeAt(finalIndex);
                              }
                            });

                            // Recharger la liste pour s'assurer que tout est synchronisé
                            await _loadItems();

                            if (mounted) {
                              Navigator.of(context).pop();
                              final destinationName = targetStorageKey ==
                                      'ingredients_frigo'
                                  ? 'Frigo'
                                  : (targetStorageKey == 'ingredients_epices'
                                      ? 'Épices'
                                      : 'Garde-Manger');
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                      '✅ "$name" a été déplacé vers le $destinationName'),
                                  backgroundColor: Colors.blue,
                                  duration: const Duration(seconds: 3),
                                ),
                              );
                            }
                            return;
                          } else {
                            // Même storageKey, juste mettre à jour l'item dans la liste et sauvegarder
                            setState(() {
                              if (finalIndex < _items.length) {
                                _items[finalIndex] = newIngredient;
                              }
                            });
                            await _saveItems(); // Utiliser await pour s'assurer que la sauvegarde est terminée
                            if (mounted) {
                              Navigator.of(context).pop();
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('✅ Modifications enregistrées'),
                                  backgroundColor: Colors.green,
                                  duration: Duration(seconds: 2),
                                ),
                              );
                            }
                          }
                        } else {
                          // Nouvel item : sauvegarder dans Firestore
                          if (targetStorageKey != widget.storageKey) {
                            await _firestoreService.addIngredient(
                              'user_test_1',
                              {
                                ...newIngredient.toJson(),
                                'storageKey': targetStorageKey,
                              },
                            );

                            if (mounted) {
                              Navigator.of(context).pop();
                              final destinationName = targetStorageKey ==
                                      'ingredients_frigo'
                                  ? 'Frigo'
                                  : (targetStorageKey == 'ingredients_epices'
                                      ? 'Épices'
                                      : 'Garde-Manger');
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                      '✅ "$name" a été ajouté au $destinationName'),
                                  backgroundColor: Colors.green,
                                  duration: const Duration(seconds: 3),
                                ),
                              );
                            }
                            return;
                          } else {
                            await _firestoreService.addIngredient(
                              'user_test_1',
                              {
                                ...newIngredient.toJson(),
                                'storageKey': widget.storageKey,
                              },
                            );
                            if (mounted) {
                              Navigator.of(context).pop();
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('✅ Article ajouté'),
                                  backgroundColor: Colors.green,
                                  duration: Duration(seconds: 2),
                                ),
                              );
                            }
                          }
                        }
                      }
                    },
                    child: Text(
                      AppLocalizations.instance.saveButton.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      );
    } catch (e, stackTrace) {
      debugPrint('❌ Erreur dans _showItemDialog: $e');
      debugPrint('Stack trace: $stackTrace');
      debugPrint('Index fourni: $index');
      debugPrint('Taille de _items: ${_items.length}');

      // En cas d'erreur, essayer d'ouvrir le dialogue en mode création
      if (mounted) {
        try {
          // Réinitialiser les contrôleurs
          _nameController.clear();
          _quantityController.text = '1';
          _selectedUnit = _units.first;
          _formatController.clear();
          _selectedPurchaseDate = DateTime.now();
          _selectedExpirationDate = null;
          _autoCalculateExpiration = true;
          _selectedCategory = 'divers';
          _selectedDestination = widget.storageKey;

          // Ouvrir en mode création
          _showItemDialog(initialName: null, initialUnit: null);
        } catch (e2) {
          // Si même ça échoue, afficher un message d'erreur
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                  'Erreur: Impossible d\'ouvrir le dialogue. Veuillez réessayer.'),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 5),
              action: SnackBarAction(
                label: 'OK',
                textColor: Colors.white,
                onPressed: () {},
              ),
            ),
          );
        }
      }
    }
  }

  // FONCTION CORRIGÉE : Utilise le résultat direct de l'API et supprime la simulation.
  Future<void> _startBarcodeScan() async {
    // 1. Ouvre le scanner et attend le NOM DU PRODUIT (String) ou null.
    final String? productName = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) =>
            const BarcodeScannerPage(title: 'Scanner de Codes-Barres'),
      ),
    );

    // 2. Vérifie si le nom du produit est bien reçu (non null).
    if (productName != null && productName.isNotEmpty) {
      // La recherche API est terminée. Détermine l'unité initiale.
      String initialUnit = 'pièce(s)';
      final lowerName = productName.toLowerCase();

      // Logique pour deviner l'unité initiale
      if (lowerName.contains('g') ||
          lowerName.contains('kg') ||
          lowerName.contains('riz') ||
          lowerName.contains('pâtes') ||
          lowerName.contains('sucre')) {
        initialUnit = 'g';
      } else if (lowerName.contains('lait') ||
          lowerName.contains('jus') ||
          lowerName.contains('boisson')) {
        initialUnit = 'L';
      }

      if (mounted) {
        // 3. Ouvre la boîte de dialogue d'ajout avec le nom du produit prérempli
        _showItemDialog(
          initialName: productName,
          initialUnit: initialUnit,
        );
      }
    } else {
      // 4. Si null est renvoyé (produit non trouvé/scan annulé), affiche l'erreur.
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.instance.scanCancelled)),
        );
      }
    }
  }

  String _formatQuantity(double quantity) {
    if (quantity == quantity.truncateToDouble()) {
      return quantity.toInt().toString();
    }
    return quantity.toString();
  }

  /// Obtient la couleur selon le statut d'expiration
  Color _getExpirationColor(DateTime expirationDate) {
    final days = expirationDate.difference(DateTime.now()).inDays;
    if (days < 0) return Colors.red; // Expiré
    if (days == 0) return Colors.deepOrange; // Expire aujourd'hui
    if (days <= 3) return Colors.orange; // Expire bientôt
    return Colors.green; // OK
  }

  /// Obtient le texte du statut d'expiration
  String _getExpirationStatusText(DateTime expirationDate) {
    final days = expirationDate.difference(DateTime.now()).inDays;
    if (days < 0) {
      return 'Expiré il y a ${-days} jour${-days > 1 ? 's' : ''}';
    }
    if (days == 0) return 'Expire aujourd\'hui !';
    if (days == 1) return 'Expire demain';
    if (days <= 3) return 'Expire dans $days jours';
    return 'Expire dans $days jours';
  }

  /// Formate la date de péremption
  String _formatExpirationDate(DateTime date) {
    final now = DateTime.now();
    final difference = date.difference(now).inDays;

    if (difference < 0) {
      return 'Expiré le ${date.day}/${date.month}/${date.year}';
    }
    if (difference == 0) {
      return 'Aujourd\'hui';
    }
    if (difference == 1) {
      return 'Demain';
    }
    if (difference <= 7) {
      return 'Dans $difference jours';
    }
    return '${date.day}/${date.month}/${date.year}';
  }

  String _formatPurchaseDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  /// 1. LE CERVEAU : Cette fonction décide de la catégorie selon le NOM
  /// Elle ignore ce qui est écrit dans la base de données pour corriger les erreurs.
  /// Utilise des catégories différentes selon le storageKey (Frigo vs Garde-Manger)
  String _getSmartCategory(String itemName) {
    // Si on est dans le Garde-Manger, utiliser les catégories personnalisées
    if (widget.storageKey == 'ingredients_gardemanger') {
      return _getGardeMangerCategory(itemName);
    }

    // Pour le Frigo et autres, utiliser les catégories standard
    final name = itemName.toLowerCase().trim();

    // VIANDES & POISSONS
    if (name.contains('poulet') ||
        name.contains('boeuf') ||
        name.contains('bœuf') ||
        name.contains('porc') ||
        name.contains('steak') ||
        name.contains('haché') ||
        name.contains('saumon') ||
        name.contains('thon') ||
        name.contains('crevette') ||
        name.contains('viande') ||
        name.contains('saucisse') ||
        name.contains('jambon') ||
        name.contains('poisson') ||
        name.contains('dinde') ||
        name.contains('agneau') ||
        name.contains('veau') ||
        name.contains('bacon') ||
        name.contains('lardons')) {
      return 'Viandes & Poissons';
    }

    // FRUITS & LÉGUMES
    if (name.contains('avocat') ||
        name.contains('pomme') ||
        name.contains('banane') ||
        name.contains('raisin') ||
        name.contains('orange') ||
        name.contains('citron') ||
        name.contains('carotte') ||
        name.contains('oignon') ||
        name.contains('patate') ||
        name.contains('salade') ||
        name.contains('épinard') ||
        name.contains('epinard') ||
        name.contains('brocoli') ||
        name.contains('chou') ||
        name.contains('courgette') ||
        name.contains('poivron') ||
        name.contains('tomate') ||
        name.contains('ail') ||
        name.contains('concombre') ||
        name.contains('légume') ||
        name.contains('legume') ||
        name.contains('fruit') ||
        name.contains('fraise') ||
        name.contains('mangue') ||
        name.contains('kiwi') ||
        name.contains('ananas') ||
        name.contains('melon')) {
      return 'Fruits & Légumes';
    }

    // PRODUITS LAITIERS & OEUFS
    if (name.contains('lait') ||
        name.contains('beurre') ||
        name.contains('crème') ||
        name.contains('creme') ||
        name.contains('fromage') ||
        name.contains('cheddar') ||
        name.contains('mozzarella') ||
        name.contains('yogourt') ||
        name.contains('yaourt') ||
        name.contains('oeuf') ||
        name.contains('œuf') ||
        name.contains('margarine') ||
        name.contains('feta') ||
        name.contains('gouda') ||
        name.contains('emmental')) {
      return 'Produits Laitiers & Oeufs';
    }

    // BOULANGERIE
    if (name.contains('pain') ||
        name.contains('bagel') ||
        name.contains('croissant') ||
        name.contains('tortilla') ||
        name.contains('pita') ||
        name.contains('brioche')) {
      return 'Boulangerie';
    }

    // CONDIMENTS & ÉPICES (Logique mixte)
    if (name.contains('sel') ||
        name.contains('poivre') ||
        name.contains('épice') ||
        name.contains('epice') ||
        name.contains('huile') ||
        name.contains('vinaigre') ||
        name.contains('mayo') ||
        name.contains('mayonnaise') ||
        name.contains('ketchup') ||
        name.contains('moutarde') ||
        name.contains('sauce') ||
        name.contains('relish') ||
        name.contains('pesto') ||
        name.contains('tapenade') ||
        name.contains('vinaigrette')) {
      return 'Condiments & Épices';
    }

    // DIVERS (Si rien ne match)
    return 'Divers';
  }

  Widget _buildCategorizedList(ThemeData theme, List<Ingredient> items) {
    final isFrench = AppLocalizations.instance.isFrench;
    String localizeCategoryName(String name) {
      if (isFrench) return name;
      switch (name) {
        case 'Boulangerie':
          return 'Bakery';
        case 'Condiments & Épices':
          return 'Condiments & Spices';
        case 'Fruits & Légumes':
          return 'Fruits & Vegetables';
        case 'Viandes & Poissons':
          return 'Meat & Fish';
        case 'Produits Laitiers & Oeufs':
          return 'Dairy & Eggs';
        case 'Conserves':
          return 'Canned Goods';
        case 'Céréales & Pâtes':
          return 'Grains & Pasta';
        case 'Condiments':
          return 'Condiments';
        case 'Divers':
          return 'Misc';
        default:
          return name;
      }
    }
    // 1. Logique de tri (On ne touche pas à ta logique, on la copie juste)
    String getItemDisplayCategory(Ingredient item) {
      if (item.category.isNotEmpty &&
          item.category != 'divers' &&
          item.category != 'autres') {
        final categories = CategoryManager.getCategories(widget.storageKey);
        if (categories.any((cat) => cat.name == item.category))
          return item.category;
        return _getCategoryDisplayNameFromId(item.category);
      }
      return 'Divers'; // Fallback simple
    }

    final sortedItems = List<Ingredient>.from(items);
    sortedItems.sort((a, b) {
      final catA = getItemDisplayCategory(a);
      final catB = getItemDisplayCategory(b);
      int comp = catA.compareTo(catB);
      if (comp != 0) return comp;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });

    final Map<String, List<Ingredient>> grouped = {};
    for (final item in sortedItems) {
      final cat = getItemDisplayCategory(item);
      if (!grouped.containsKey(cat)) grouped[cat] = [];
      grouped[cat]!.add(item);
    }

    final sortedKeys = grouped.keys.toList()..sort();

    // 2. Le Visuel (C'est là que ça change !)
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 100),
      itemCount: sortedKeys.length,
      itemBuilder: (context, i) {
        final catName = sortedKeys[i];
        final displayCatName = localizeCategoryName(catName);
        final items = grouped[catName]!;
        final isExpanded = _expandedCategories[catName] ?? true;

        return Column(
          children: [
            // HEADER DE CATÉGORIE (Ligne noire)
            InkWell(
              onTap: () {
                setState(() => _expandedCategories[catName] = !isExpanded);
                _saveExpandedCategories();
              },
              child: Container(
                margin: const EdgeInsets.only(top: 24),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: const BoxDecoration(
                  border: Border(
                      bottom: BorderSide(
                          color: Colors.black87, width: 2.0)), // LIGNE ÉPAISSE
                ),
                child: Row(
                  children: [
                    Text(
                      displayCatName.toUpperCase(),
                      style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                          letterSpacing: 1.2),
                    ),
                    const Spacer(),
                    Text('${items.length}',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, color: Colors.grey)),
                    const SizedBox(width: 8),
                    Icon(isExpanded ? Icons.remove : Icons.add,
                        size: 18, color: Colors.black87),
                  ],
                ),
              ),
            ),

            // LISTE DES ITEMS
            if (isExpanded)
              ...items.map((item) {
                final globalIndex = _findIndexForItem(item);
                final expirationStatus = item.expirationStatus;
                final expirationColor = item.expirationDate != null
                    ? _getExpirationColor(item.expirationDate!)
                    : null;
                final expirationText = item.expirationDate != null
                    ? _getExpirationStatusText(item.expirationDate!)
                    : null;
                final baseColor = theme.colorScheme.primary;

                final row = InkWell(
                  onTap: () {
                    if (globalIndex >= 0 && globalIndex < _items.length) {
                      _showItemDialog(index: globalIndex);
                    }
                  },
                  child: _buildItemRow(
                    item,
                    globalIndex,
                    expirationColor,
                    expirationText,
                    expirationStatus,
                    baseColor,
                  ),
                );

                return LongPressDraggable<Ingredient>(
                  data: item,
                  feedback: Material(
                    color: Colors.transparent,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 320),
                      child: Opacity(opacity: 0.9, child: row),
                    ),
                  ),
                  childWhenDragging: Opacity(opacity: 0.4, child: row),
                  child: row,
                );
              }).toList(),
          ],
        );
      },
    );
  }

  /// Construit la ligne d'affichage d'un item (extrait pour réutilisation)
  Widget _buildItemRow(
      Ingredient item,
      int itemIndex,
      Color? expirationColor,
      String? expirationText,
      ExpirationStatus expirationStatus,
      Color baseColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          // Icône de drag (poignée)
          Icon(Icons.drag_handle, color: Colors.grey.shade300, size: 20),
          const SizedBox(width: 8),
          // Quantité et Unité (En gros à gauche)
          Container(
            width: 60,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(vertical: 4),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _formatQuantity(item.quantity),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: baseColor,
                  ),
                ),
                Text(
                  item.unit,
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.grey.shade600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),

          // Détails de l'item
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                    decoration: expirationStatus == ExpirationStatus.expired
                        ? TextDecoration.lineThrough
                        : null,
                    color: Colors.black87,
                  ),
                ),
                if (item.formatDetail != null && item.formatDetail!.isNotEmpty)
                  Text(
                    item.formatDetail!,
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                  ),
                Text(
                  'Ajouté le ${_formatPurchaseDate(item.purchaseDate)}',
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade400),
                ),
              ],
            ),
          ),

          // Indicateur de date de péremption (si pertinent)
          if (item.expirationDate != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: expirationColor!.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: expirationColor.withOpacity(0.3)),
              ),
              child: Column(
                children: [
                  Icon(Icons.calendar_today, size: 14, color: expirationColor),
                  if (expirationText != null &&
                      expirationStatus != ExpirationStatus.safe)
                    Text(
                      expirationText,
                      style: TextStyle(
                          fontSize: 10,
                          color: expirationColor,
                          fontWeight: FontWeight.bold),
                    ),
                ],
              ),
            ),

          // Menu contextuel
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert, color: Colors.grey.shade400),
            padding: EdgeInsets.zero,
            onSelected: (value) {
              if (value == 'edit') {
                if (itemIndex >= 0 && itemIndex < _items.length) {
                  _showItemDialog(index: itemIndex);
                } else {
                  _showItemDialog(
                      initialName: item.name, initialUnit: item.unit);
                }
              }
              if (value == 'delete') {
                _deleteItem(item: item);
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                  value: 'edit',
                  child: Row(children: [
                    Icon(Icons.edit, size: 18),
                    SizedBox(width: 8),
                    Text(AppLocalizations.instance.edit)
                  ])),
              PopupMenuItem(
                  value: 'delete',
                  child: Row(children: [
                    Icon(Icons.delete, color: Colors.red, size: 18),
                    SizedBox(width: 8),
                    Text(AppLocalizations.instance.delete,
                        style: TextStyle(color: Colors.red))
                  ])),
            ],
          ),
        ],
      ),
    );
  }

  /// Convertit un nom d'affichage de catégorie en ID de catégorie
  String _getCategoryIdFromDisplayName(String displayName) {
    final categories = CategoryManager.getCategories(widget.storageKey);
    final category = categories.firstWhere(
      (cat) => cat.name == displayName,
      orElse: () => categories.firstWhere(
        (cat) => cat.id == 'divers',
        orElse: () => categories.first,
      ),
    );
    return category.id;
  }

  /// Convertit un ID de catégorie en nom d'affichage
  /// Gère aussi les cas où categoryId est déjà un nom d'affichage
  String _getCategoryDisplayNameFromId(String categoryId) {
    if (categoryId.isEmpty || categoryId == 'divers' || categoryId == 'autres')
      return 'Divers';

    final categories = CategoryManager.getCategories(widget.storageKey);
    final normalizedCategoryId = _normalizeCategoryId(categoryId);

    // Vérifier d'abord si c'est déjà un nom d'affichage (ex: "Fruits & Légumes")
    for (final cat in categories) {
      if (cat.name == categoryId ||
          cat.name.toLowerCase() == categoryId.toLowerCase()) {
        return cat.name;
      }
    }

    // Sinon, chercher par ID
    for (final cat in categories) {
      if (cat.id == categoryId ||
          cat.id == normalizedCategoryId ||
          _normalizeCategoryId(cat.id) == normalizedCategoryId) {
        return cat.name;
      }
    }

    // Si aucune correspondance, retourner 'Divers'
    debugPrint('⚠️ Catégorie "$categoryId" non trouvée, retour à "Divers"');
    return 'Divers';
  }

  /// Construit les zones de dépôt pour le drag and drop
  Widget _buildDragTargets(ThemeData theme) {
    final isFrench = AppLocalizations.instance.isFrench;
    final destinations = [
      if (widget.storageKey != 'ingredients_frigo')
        {
          'key': 'ingredients_frigo',
          'name': isFrench ? 'Frigo' : 'Fridge',
          'icon': Icons.kitchen,
          'color': Colors.lightBlue
        },
      if (widget.storageKey != 'ingredients_gardemanger')
        {
          'key': 'ingredients_gardemanger',
          'name': isFrench ? 'Garde-Manger' : 'Pantry',
          'icon': Icons.shelves,
          'color': Colors.amber
        },
      if (widget.storageKey != 'ingredients_epices')
        {
          'key': 'ingredients_epices',
          'name': isFrench ? 'Épices' : 'Spices',
          'icon': Icons.spa,
          'color': Colors.deepOrange
        },
    ];

    if (destinations.isEmpty) {
      return const SizedBox.shrink();
    }

    final colorScheme = theme.colorScheme;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: colorScheme.outline,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppLocalizations.instance.isFrench
                ? 'Glisser ici pour déplacer :'
                : 'Drag here to move:',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: destinations.map((dest) {
              return Expanded(
                child: DragTarget<Ingredient>(
                  onWillAccept: (data) => true,
                  onAccept: (draggedItem) async {
                    // Trouver l'index de l'item dans la liste - méthode robuste
                    final itemIndex = _items.indexWhere((i) =>
                        i.name.toLowerCase() ==
                            draggedItem.name.toLowerCase() &&
                        i.quantity == draggedItem.quantity &&
                        i.purchaseDate.toIso8601String() ==
                            draggedItem.purchaseDate.toIso8601String());

                    if (itemIndex >= 0 && itemIndex < _items.length) {
                      await _moveItemToStorage(
                          itemIndex, dest['key'] as String);
                    } else {
                      // Si l'index n'est pas trouvé, essayer de recharger la liste et réessayer
                      debugPrint(
                          '⚠️ Item non trouvé dans la liste, rechargement...');
                      await _loadItems();
                      final retryIndex = _items.indexWhere((i) =>
                          i.name.toLowerCase() ==
                              draggedItem.name.toLowerCase() &&
                          i.quantity == draggedItem.quantity &&
                          i.purchaseDate.toIso8601String() ==
                              draggedItem.purchaseDate.toIso8601String());
                      if (retryIndex >= 0 && retryIndex < _items.length) {
                        await _moveItemToStorage(
                            retryIndex, dest['key'] as String);
                      }
                    }
                  },
                  builder: (context, candidateData, rejectedData) {
                    final isHovered = candidateData.isNotEmpty;
                    final targetKey = dest['key'] as String;
                    final targetName = dest['name'] as String;
                    return InkWell(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => BaseStoragePage(
                              title: targetName,
                              storageKey: targetKey,
                              itemType: targetKey == 'ingredients_epices'
                                  ? (isFrench ? 'épice' : 'spice')
                                  : (isFrench ? 'ingrédient' : 'ingredient'),
                              emptyMessage: isFrench
                                  ? 'Votre $targetName est vide.'
                                  : 'Your $targetName is empty.',
                              icon: dest['icon'] as IconData,
                            ),
                          ),
                        );
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        padding: const EdgeInsets.symmetric(
                            vertical: 12, horizontal: 8),
                        decoration: BoxDecoration(
                          color: isHovered
                              ? colorScheme.primaryContainer
                              : colorScheme.surface,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isHovered
                                ? colorScheme.primary
                                : colorScheme.outline,
                            width: isHovered ? 2 : 1,
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              dest['icon'] as IconData,
                              color: isHovered
                                  ? colorScheme.primary
                                  : colorScheme.onSurfaceVariant,
                              size: isHovered ? 32 : 24,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              targetName,
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: isHovered
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                color: isHovered
                                    ? colorScheme.primary
                                    : colorScheme.onSurfaceVariant,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  /// Obtient le type de guide selon le storageKey
  PageGuideType? _getPageGuideType() {
    return PageGuideData.getPageGuideTypeFromStorageKey(widget.storageKey);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pageGuideType = _getPageGuideType();

    final scaffold = Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        elevation: 0,
        centerTitle: false,
        // Utiliser la couleur de l'AppBar du thème sombre
        backgroundColor: theme.appBarTheme.backgroundColor,
        foregroundColor: theme.appBarTheme.foregroundColor,
        title: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(widget.title.toUpperCase()),
        ),
        actions: [
          if (_items.isNotEmpty) ...[
            IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: _showDeleteAllDialog),
            IconButton(
                icon: const Icon(Icons.auto_awesome),
                onPressed: _reclassifyAllItems),
          ]
        ],
      ),

      body: Column(
        children: [
          // On garde tes zones de drag & drop, on change juste l'espacement
          Padding(
              padding: const EdgeInsets.all(16),
              child: _buildDragTargets(theme)),

          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _firestoreService.getInventoryStream('user_test_1'),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      AppLocalizations.instance.isFrench
                          ? 'Erreur de chargement de l\'inventaire'
                          : 'Failed to load inventory',
                    ),
                  );
                }

                final docs = snapshot.data?.docs ?? [];
                final filteredDocs = docs.where((doc) {
                  final data = doc.data();
                  final storageKey = data['storageKey'] as String?;
                  return storageKey == null || storageKey == widget.storageKey;
                }).toList();

                final items = filteredDocs
                    .map((doc) =>
                        Ingredient.fromJson(_normalizeFirestoreData(doc.data())))
                    .toList();
                final docIds = filteredDocs.map((doc) => doc.id).toList();

                _syncFirestoreItems(items, docIds);

                if (items.isEmpty) {
                  return Center(
                    child: Text(
                      widget.emptyMessage.toUpperCase(),
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.0,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  );
                }

                return _buildCategorizedList(theme, items);
              },
            ),
          ),
        ],
      ),

      // BARRE DU BAS - Style minimaliste
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: theme.colorScheme.outline,
              width: 1,
            ),
          ),
          color: theme.colorScheme.surface,
        ),
        padding: const EdgeInsets.all(16),
        child: SafeArea(
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: Icon(Icons.add, color: theme.colorScheme.primary),
                  label:
                      Text(AppLocalizations.instance.addManually.toUpperCase()),
                  onPressed: () => _showItemDialog(),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: theme.colorScheme.primary,
                    side: BorderSide(
                      color: theme.colorScheme.primary,
                      width: 1.5,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    textStyle: const TextStyle(
                        fontWeight: FontWeight.bold, letterSpacing: 1.0),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ElevatedButton.icon(
                  icon: Icon(
                    Icons.qr_code_scanner,
                    color: theme.colorScheme.onPrimary,
                  ),
                  label:
                      Text(AppLocalizations.instance.scanButton.toUpperCase()),
                  onPressed: _startBarcodeScan,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.colorScheme.primary,
                    foregroundColor: theme.colorScheme.onPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    textStyle: const TextStyle(
                        fontWeight: FontWeight.bold, letterSpacing: 1.0),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (pageGuideType != null) {
      return PageGuideWidget(pageType: pageGuideType, child: scaffold);
    }
    return scaffold;
  }
}
