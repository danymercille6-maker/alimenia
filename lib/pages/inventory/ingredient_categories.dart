// ingredient_categories.dart - Système de catégorisation ULTIME avec logique Condiments & Épices

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

/// Catégorie d'ingrédient
class IngredientCategory {
  final String id;
  final String name;
  final IconData icon;
  final Color color;
  final List<String> keywords; // Mots pour détecter automatiquement cette catégorie

  const IngredientCategory({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    required this.keywords,
  });
}

/// Gestionnaire de catégories
class CategoryManager {
  // ========== CATÉGORIES COMMUNES (utilisées par FRIGO et GARDE-MANGER) ==========
  
  /// Catégorie : Fruits & Légumes
  static const IngredientCategory fruitsLegumes = IngredientCategory(
    id: 'fruits_legumes',
    name: 'Fruits & Légumes',
    icon: Icons.eco,
    color: Colors.green,
    keywords: [
      // Fruits
      'pomme', 'pommes', 'banane', 'bananes', 'orange', 'oranges', 'citron', 'citrons', 'lime', 'fraise', 'fraises',
      'raisin', 'raisins', 'avocat', 'avocats', 'mangue', 'mangues', 'ananas', 'kiwi', 'kiwis', 'pêche', 'pêches',
      'abricot', 'abricots', 'cerise', 'cerises', 'prune', 'prunes', 'melon', 'pastèque', 'framboise', 'framboises',
      'myrtille', 'myrtilles', 'mûre', 'mûres', 'cassis', 'groseille', 'groseilles',
      // Légumes
      'tomate', 'tomates', 'carotte', 'carottes', 'salade', 'concombre', 'concombres', 'courgette', 'courgettes',
      'poivron', 'poivrons', 'brocoli', 'chou-fleur', 'chou', 'choux', 'champignon', 'champignons',
      'oignon', 'oignons', 'ail', 'échalote', 'échalotes', 'épinard', 'épinards', 'laitue', 'roquette',
      'aubergine', 'aubergines', 'asperge', 'asperges', 'haricot vert', 'haricots verts', 'petit pois', 'petits pois',
      'courge', 'courges', 'potiron', 'butternut', 'patate douce', 'patates douces', 'pomme de terre', 'pommes de terre',
      'radis', 'navet', 'navets', 'céleri', 'fenouil', 'artichaut', 'artichauts',
      'poireau', 'poireaux', 'chou de bruxelles', 'choux de bruxelles', 'chou kale', 'chou frisé',
      // Herbes fraîches
      'basilic', 'persil', 'coriandre', 'ciboulette', 'menthe', 'thym frais', 'romarin frais', 'origan frais',
    ],
  );

  /// Catégorie : Viandes & Poissons
  static const IngredientCategory viandesPoissons = IngredientCategory(
    id: 'viandes_poissons',
    name: 'Viandes & Poissons',
    icon: Icons.set_meal,
    color: Colors.red,
    keywords: [
      // Viandes
      'poulet', 'poulets', 'blanc de poulet', 'cuisse de poulet', 'cuisses de poulet', 'escalope de poulet',
      'dinde', 'dindes', 'filet de dinde', 'dinde rôtie',
      'bœuf', 'boeuf', 'steak', 'steaks', 'entrecôte', 'rumsteak', 'bavette', 'bifteck', 'haché de bœuf', 'haché de boeuf',
      'porc', 'côte de porc', 'côtes de porc', 'filet de porc', 'échine de porc', 'jambon', 'bacon', 'lardons',
      'agneau', 'gigot', 'côte d\'agneau', 'côtes d\'agneau', 'épaule d\'agneau',
      'veau', 'escalope de veau', 'osso buco',
      'viande', 'viandes', 'viande hachée',
      // Poissons et fruits de mer
      'poisson', 'poissons', 'saumon', 'truite', 'cabillaud', 'morue', 'bar', 'dorade', 'maquereau',
      'filet de saumon', 'filet de truite', 'filet de cabillaud',
      'crevette', 'crevettes', 'gambas', 'langoustine', 'langoustines',
      'coquille', 'coquilles', 'moule', 'moules', 'huître', 'huîtres', 'palourde', 'palourdes',
      'calamar', 'calamars', 'poulpe', 'seiche', 'seiches',
      'fruits de mer',
    ],
  );

  /// Catégorie : Produits Laitiers & Oeufs
  static const IngredientCategory produitsLaitiersOeufs = IngredientCategory(
    id: 'produits_laitiers_oeufs',
    name: 'Produits Laitiers & Oeufs',
    icon: Icons.local_dining,
    color: Colors.lightBlue,
    keywords: [
      'lait', 'lait entier', 'lait demi-écrémé', 'lait écrémé', 'lait de vache', 'lait de chèvre',
      'fromage', 'fromages', 'mozzarella', 'feta', 'cheddar', 'gouda', 'emmental', 'comté', 'gruyère',
      'ricotta', 'cottage', 'fromage blanc', 'fromage frais', 'fromage de chèvre', 'chèvre',
      'yaourt', 'yogourt', 'yaourt grec', 'yaourt nature', 'yaourt aux fruits', 'yaourt à la grecque',
      'crème', 'crème fraîche', 'crème liquide', 'crème épaisse', 'crème fleurette',
      'beurre', 'beurre doux', 'beurre salé', 'beurre demi-sel',
      'margarine', 'fromage râpé', 'parmesan', 'pecorino',
      'œuf', 'oeuf', 'oeufs', 'œufs', 'egg', 'eggs', 'blanc d\'œuf', 'jaune d\'œuf',
    ],
  );

  /// Catégorie : Boulangerie
  static const IngredientCategory boulangerie = IngredientCategory(
    id: 'boulangerie',
    name: 'Boulangerie',
    icon: Icons.breakfast_dining,
    color: Colors.amber,
    keywords: [
      'pain', 'bagel', 'croissant', 'brioche', 'pain de mie', 'pain complet', 'pain aux céréales',
      'baguette', 'pain blanc', 'pain noir', 'pain de seigle', 'pain de campagne',
    ],
  );

  /// Catégorie : Divers (seulement si rien ne matche)
  static const IngredientCategory divers = IngredientCategory(
    id: 'divers',
    name: 'Divers',
    icon: Icons.category,
    color: Colors.grey,
    keywords: [],
  );

  // ========== FRIGO ==========
  /// Catégorie : Condiments & Épices (FRIGO - seulement condiments frais)
  static const IngredientCategory condimentsEpicesFrigo = IngredientCategory(
    id: 'condiments_epices',
    name: 'Condiments & Épices',
    icon: Icons.restaurant_menu,
    color: Colors.deepOrange,
    keywords: [
      // Condiments frais (Frigo uniquement)
      'mayonnaise', 'ketchup', 'moutarde', 'moutarde de dijon', 'moutarde à l\'ancienne',
      'relish', 'sauce tartare', 'sauce cocktail', 'sauce aïoli',
      'pesto', 'tapenade', 'chutney',
      'cornichon', 'cornichons', 'câpre', 'câpres', 'olive', 'olives', 'olives noires', 'olives vertes',
      'pickles', 'pickle', 'oignons au vinaigre', 'oignons confits',
      'vinaigrette', 'vinaigrette balsamique', 'vinaigrette italienne', 'vinaigrette césar',
      'sauce salade', 'sauce pour salade', 'dressing', 'dressings',
      'sauce barbecue', 'sauce bbq', 'sauce chili', 'sauce sriracha', 'sauce piquante',
      'sauce harissa', 'sauce tabasco', 'sauce piri-piri', 'sauce buffalo',
      'sauce teriyaki', 'sauce hoisin', 'sauce nuoc mam', 'sauce fish',
      'sauce oyster', 'sauce aux huîtres', 'sauce satay', 'sauce peanut',
      'sauce aigre-douce', 'sauce sweet and sour',
      'confiture', 'confitures', 'gelée', 'gelées', 'marmelade', 'marmelades',
      'miel', 'sirop d\'érable', 'sirop d\'agave',
    ],
  );

  static const List<IngredientCategory> frigo = [
    fruitsLegumes,
    viandesPoissons,
    produitsLaitiersOeufs,
    boulangerie,
    condimentsEpicesFrigo,
    divers,
  ];

  // ========== GARDE-MANGER ==========
  /// Catégorie : Condiments & Épices (GARDE-MANGER - épices sèches + liquides stables)
  static const IngredientCategory condimentsEpicesGardeManger = IngredientCategory(
    id: 'condiments_epices',
    name: 'Condiments & Épices',
    icon: Icons.restaurant_menu,
    color: Colors.deepOrange,
    keywords: [
      // Épices sèches
      'sel', 'sel fin', 'sel de mer', 'sel de table', 'gros sel',
      'poivre', 'poivre noir', 'poivre blanc', 'poivre vert', 'poivre rose', 'poivre en grains',
      'cannelle', 'cannelle en poudre', 'bâton de cannelle', 'bâtons de cannelle',
      'vanille', 'gousse de vanille', 'gousses de vanille', 'extrait de vanille', 'vanille en poudre',
      'cardamome', 'cardamome en poudre', 'gousses de cardamome',
      'anis', 'anis étoilé', 'badiane', 'graine d\'anis',
      'fenouil', 'graine de fenouil', 'graines de fenouil',
      'curcuma', 'curcuma en poudre', 'safran', 'safran en poudre',
      'gingembre', 'gingembre en poudre', 'gingembre moulu',
      'muscade', 'noix de muscade', 'muscade râpée',
      'girofle', 'clou de girofle', 'clous de girofle',
      'cumin', 'cumin en poudre', 'graine de cumin', 'graines de cumin',
      'coriandre en poudre', 'graine de coriandre', 'graines de coriandre',
      'fenugrec', 'graine de fenugrec', 'graines de fenugrec',
      'piment', 'piments', 'piment rouge', 'piment vert', 'piment fort', 'piment doux',
      'piment de cayenne', 'cayenne', 'piment d\'esplette',
      'paprika', 'paprika doux', 'paprika fort', 'paprika fumé',
      'harissa', 'pâte de piment', 'pâte de harissa',
      'wasabi', 'wasabi en poudre', 'wasabi en pâte',
      'piment chipotle', 'piment jalapeño', 'piment habanero',
      'thym', 'thym séché', 'thym en poudre',
      'romarin', 'romarin séché',
      'origan', 'origan séché',
      'basilic', 'basilic séché',
      'persil', 'persil séché', 'persil en flocons',
      'coriandre', 'coriandre séchée',
      'laurier', 'feuille de laurier', 'feuilles de laurier',
      'sauge', 'sauge séchée',
      'menthe', 'menthe séchée',
      'estragon', 'estragon séché',
      'cerfeuil', 'cerfeuil séché',
      'aneth', 'aneth séché',
      'ciboulette', 'ciboulette séchée',
      'herbes', 'herbes séchées',
      'curry', 'curry en poudre', 'curry rouge', 'curry vert', 'curry jaune',
      'ras el hanout', 'ras-el-hanout',
      'garam masala', 'garam-masala',
      'quatre épices', 'quatre-épices',
      'herbes de provence',
      'mélange', 'mélanges', 'assaisonnement', 'assaisonnements',
      'épices à couscous', 'épices à tajine',
      'cajun', 'épices cajun',
      'tandoori', 'épices tandoori',
      'baharat', 'za\'atar', 'dukkah',
      'cinq épices', 'cinq-épices',
      'épices pour pain d\'épices',
      // Liquides stables (Garde-Manger)
      'huile', 'huile d\'olive', 'huile de tournesol', 'huile de colza', 'huile de coco', 'huile de sésame',
      'huile de noix', 'huile de pépin de raisin', 'huile d\'arachide', 'huile végétale',
      'vinaigre', 'vinaigre balsamique', 'vinaigre de cidre', 'vinaigre de vin', 'vinaigre blanc', 'vinaigre de riz',
      'sauce soja', 'sauce tamari', 'sauce worcestershire',
    ],
  );

  /// Catégorie : Céréales & Pâtes (Garde-Manger uniquement)
  static const IngredientCategory cerealesPates = IngredientCategory(
    id: 'cereales_pates',
    name: 'Céréales & Pâtes',
    icon: Icons.grain,
    color: Colors.amber,
    keywords: [
      // Céréales
      'riz', 'quinoa', 'couscous', 'boulgour', 'orge', 'avoine', 'semoule', 'farine', 'blé', 'millet', 'sarrasin', 'épeautre',
      'riz basmati', 'riz complet', 'riz blanc', 'riz sauvage', 'riz thaï', 'riz arborio',
      // Pâtes
      'pâtes', 'pate', 'spaghetti', 'penne', 'fusilli', 'tagliatelle', 'linguine', 'macaroni', 'lasagne', 'ravioli', 'gnocchi',
      'nouilles', 'vermicelle', 'soba', 'udon', 'ramen',
      // Autres féculents
      'polenta', 'tapioca', 'manioc',
    ],
  );

  /// Catégorie : Conserves (Garde-Manger uniquement)
  static const IngredientCategory conserves = IngredientCategory(
    id: 'conserves',
    name: 'Conserves',
    icon: Icons.inventory_2,
    color: Colors.orange,
    keywords: [
      // Légumineuses en conserve
      'haricot', 'haricots', 'pois chiche', 'pois-chiche', 'lentille', 'lentilles', 'fève', 'fèves', 'flageolet',
      'haricot rouge', 'haricot blanc', 'haricot vert', 'haricot noir', 'haricot mungo',
      'lentille verte', 'lentille corail', 'lentille brune', 'lentille noire',
      // Légumes en conserve
      'tomate', 'tomates', 'maïs', 'mais', 'petit pois', 'asperge', 'asperges', 'champignon', 'champignons',
      'tomate pelée', 'tomate concassée', 'coulis de tomate', 'purée de tomate',
      // Poissons en conserve
      'thon', 'sardine', 'sardines', 'maquereau', 'anchois', 'saumon',
      // Autres conserves
      'conserve', 'boîte', 'boite', 'appertisé', 'en boîte', 'en boite',
    ],
  );

  /// Catégorie : Produits secs (Garde-Manger uniquement)
  static const IngredientCategory produitsSecs = IngredientCategory(
    id: 'produits_secs',
    name: 'Produits secs',
    icon: Icons.cookie,
    color: Colors.brown,
    keywords: [
      // Sucres et édulcorants
      'sucre', 'cassonade', 'sucre roux', 'sucre blanc', 'sucre de canne',
      // Farines et poudres
      'levure', 'levure chimique', 'bicarbonate', 'bicarbonate de soude', 'poudre à lever',
      'farine de blé', 'farine complète', 'farine de riz', 'farine de maïs', 'farine de sarrasin',
      // Chocolat et cacao
      'chocolat', 'cacao', 'cacao en poudre', 'chocolat noir', 'chocolat au lait', 'chocolat blanc',
      // Fruits secs et noix
      'noix', 'amande', 'amandes', 'noisette', 'noisettes', 'pistache', 'pistaches', 'noix de cajou', 'noix de pécan',
      'raisin sec', 'raisins secs', 'abricot sec', 'abricots secs', 'datte', 'dattes', 'figue sèche', 'figues sèches',
      // Biscuits et snacks
      'biscuit', 'biscuits', 'crackers', 'cracker', 'gâteau sec', 'gâteaux secs', 'biscotte', 'biscottes',
      // Légumineuses sèches
      'lentille sèche', 'lentilles sèches', 'haricot sec', 'haricots secs', 'pois chiche sec', 'pois chiches secs',
    ],
  );

  /// Catégorie : Boissons (Garde-Manger uniquement)
  static const IngredientCategory boissons = IngredientCategory(
    id: 'boissons',
    name: 'Boissons',
    icon: Icons.local_drink,
    color: Colors.blue,
    keywords: [
      'eau', 'eau minérale', 'eau gazeuse', 'eau plate',
      'jus', 'jus de fruit', 'jus d\'orange', 'jus de pomme', 'jus de raisin', 'jus de citron',
      'soda', 'coca', 'coca-cola', 'limonade', 'sprite', 'fanta',
      'café', 'cafe', 'café en grain', 'café moulu', 'café instantané',
      'thé', 'the', 'thé vert', 'thé noir', 'thé blanc', 'thé rouge', 'rooibos',
      'infusion', 'tisane', 'camomille', 'menthe', 'verveine',
      'boisson', 'boisson gazeuse', 'boisson énergisante',
    ],
  );

  static const List<IngredientCategory> gardeManger = [
    boulangerie,
    cerealesPates,
    conserves,
    produitsSecs,
    condimentsEpicesGardeManger,
    boissons,
    divers,
  ];

  // ========== ÉPICES (page séparée) ==========
  static const List<IngredientCategory> epices = [
    IngredientCategory(
      id: 'epices_douces',
      name: 'Épices douces',
      icon: Icons.spa,
      color: Colors.orange,
      keywords: [
        'cannelle', 'cannelle en poudre', 'bâton de cannelle', 'bâtons de cannelle',
        'vanille', 'gousse de vanille', 'gousses de vanille', 'extrait de vanille', 'vanille en poudre',
        'cardamome', 'cardamome en poudre', 'gousses de cardamome',
        'anis', 'anis étoilé', 'badiane', 'graine d\'anis',
        'fenouil', 'graine de fenouil', 'graines de fenouil',
        'curcuma', 'curcuma en poudre', 'safran', 'safran en poudre',
        'gingembre', 'gingembre en poudre', 'gingembre moulu',
        'muscade', 'noix de muscade', 'muscade râpée',
        'girofle', 'clou de girofle', 'clous de girofle',
        'cumin', 'cumin en poudre', 'graine de cumin', 'graines de cumin',
        'coriandre en poudre', 'graine de coriandre', 'graines de coriandre',
        'fenugrec', 'graine de fenugrec', 'graines de fenugrec',
      ],
    ),
    IngredientCategory(
      id: 'epices_fortes',
      name: 'Épices fortes',
      icon: Icons.whatshot,
      color: Colors.red,
      keywords: [
        'piment', 'piments', 'piment rouge', 'piment vert', 'piment fort', 'piment doux',
        'piment de cayenne', 'cayenne', 'piment d\'esplette',
        'poivre', 'poivre noir', 'poivre blanc', 'poivre vert', 'poivre rose', 'poivre en grains',
        'paprika', 'paprika doux', 'paprika fort', 'paprika fumé',
        'harissa', 'pâte de piment', 'pâte de harissa',
        'wasabi', 'wasabi en poudre', 'wasabi en pâte',
        'piment chipotle', 'piment jalapeño', 'piment habanero',
      ],
    ),
    IngredientCategory(
      id: 'herbes',
      name: 'Herbes séchées',
      icon: Icons.eco,
      color: Colors.green,
      keywords: [
        'thym', 'thym séché', 'thym en poudre',
        'romarin', 'romarin séché',
        'origan', 'origan séché',
        'basilic', 'basilic séché',
        'persil', 'persil séché', 'persil en flocons',
        'coriandre', 'coriandre séchée',
        'laurier', 'feuille de laurier', 'feuilles de laurier',
        'sauge', 'sauge séchée',
        'menthe', 'menthe séchée',
        'estragon', 'estragon séché',
        'cerfeuil', 'cerfeuil séché',
        'aneth', 'aneth séché',
        'ciboulette', 'ciboulette séchée',
        'herbes', 'herbes séchées',
      ],
    ),
    IngredientCategory(
      id: 'melanges',
      name: 'Mélanges',
      icon: Icons.blender,
      color: Colors.purple,
      keywords: [
        'curry', 'curry en poudre', 'curry rouge', 'curry vert', 'curry jaune',
        'ras el hanout', 'ras-el-hanout',
        'garam masala', 'garam-masala',
        'quatre épices', 'quatre-épices',
        'herbes de provence',
        'mélange', 'mélanges', 'assaisonnement', 'assaisonnements',
        'épices à couscous', 'épices à tajine',
        'cajun', 'épices cajun',
        'tandoori', 'épices tandoori',
        'baharat', 'za\'atar', 'dukkah',
        'cinq épices', 'cinq-épices',
        'épices pour pain d\'épices',
      ],
    ),
    divers,
  ];

  /// Retourne les catégories selon le type d'inventaire
  static List<IngredientCategory> getCategories(String storageKey) {
    if (storageKey == 'ingredients_gardemanger') {
      return gardeManger;
    } else if (storageKey == 'ingredients_frigo') {
      return frigo;
    } else if (storageKey == 'epices' || storageKey == 'ingredients_epices') {
      return epices;
    }
    return [];
  }

  // ========== SYSTÈME D'APPRENTISSAGE ==========
  
  /// Clé pour stocker la mémoire des catégories dans SharedPreferences
  static String _getMemoryKey(String storageKey) {
    return 'category_memory_$storageKey';
  }

  /// Charge la mémoire des catégories pour un type d'inventaire
  static Future<Map<String, String>> _loadMemory(String storageKey) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final memoryJson = prefs.getString(_getMemoryKey(storageKey));
      if (memoryJson != null) {
        final decoded = json.decode(memoryJson) as Map<String, dynamic>;
        return decoded.map((key, value) => MapEntry(key.toLowerCase().trim(), value as String));
      }
    } catch (e) {
      debugPrint('Erreur chargement mémoire catégories: $e');
    }
    return {};
  }

  /// Sauvegarde la mémoire des catégories pour un type d'inventaire
  static Future<void> _saveMemory(String storageKey, Map<String, String> memory) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_getMemoryKey(storageKey), json.encode(memory));
    } catch (e) {
      debugPrint('Erreur sauvegarde mémoire catégories: $e');
    }
  }

  /// Apprend une association nom → catégorie (pour toutes les listes)
  static Future<void> learnAssociation(String ingredientName, String category, String storageKey) async {
    final normalizedName = _normalizeText(ingredientName);
    final memory = await _loadMemory(storageKey);
    memory[normalizedName] = category;
    await _saveMemory(storageKey, memory);
    debugPrint('📚 Apprentissage: "$ingredientName" → "$category" (${storageKey})');
    
    // Apprendre aussi les mots-clés principaux pour les variantes
    final nameWords = normalizedName.split(' ');
    for (final word in nameWords) {
      final cleanWord = word.trim();
      if (cleanWord.length >= 4 && !['de', 'du', 'des', 'la', 'le', 'les', 'à', 'au', 'aux'].contains(cleanWord)) {
        if (!memory.containsKey(cleanWord) || memory[cleanWord] == 'divers') {
          memory[cleanWord] = category;
        }
      }
    }
    await _saveMemory(storageKey, memory);
  }

  /// Vérifie si un ingrédient a été appris (mémoire utilisateur)
  static Future<String?> _checkMemory(String ingredientName, String storageKey) async {
    final normalizedName = _normalizeText(ingredientName);
    final memory = await _loadMemory(storageKey);
    
    // Recherche exacte d'abord (priorité maximale)
    if (memory.containsKey(normalizedName)) {
      return memory[normalizedName];
    }
    
    // Recherche partielle : si un mot-clé du nom a été appris
    final nameWords = normalizedName.split(' ');
    for (final word in nameWords) {
      final cleanWord = word.trim();
      if (memory.containsKey(cleanWord) && cleanWord.length >= 4) {
        return memory[cleanWord];
      }
    }
    
    // Recherche inverse : si un mot appris est contenu dans le nom
    for (final entry in memory.entries) {
      final learnedWord = entry.key;
      if (learnedWord.length >= 4 && normalizedName.contains(learnedWord)) {
        return entry.value;
      }
    }
    
    return null;
  }

  /// Normalise un texte pour la comparaison (enlève accents, pluriels, etc.)
  static String _normalizeText(String text) {
    return text
        .toLowerCase()
        .trim()
        // Enlever les accents
        .replaceAll(RegExp(r'[àâä]'), 'a')
        .replaceAll(RegExp(r'[éèêë]'), 'e')
        .replaceAll(RegExp(r'[îï]'), 'i')
        .replaceAll(RegExp(r'[ôö]'), 'o')
        .replaceAll(RegExp(r'[ùûü]'), 'u')
        .replaceAll(RegExp(r'[ç]'), 'c')
        .replaceAll(RegExp(r'[œ]'), 'oe')
        // Enlever les caractères spéciaux
        .replaceAll(RegExp(r'[^\w\s]'), ' ')
        // Normaliser les espaces multiples
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// Vérifie si un ingrédient doit être filtré selon le storageKey
  /// Retourne true si l'ingrédient doit être AFFICHÉ dans ce storageKey
  static bool _shouldDisplayInStorage(String ingredientName, String category, String storageKey) {
    final nameNormalized = _normalizeText(ingredientName);
    final catNormalized = _normalizeText(category);
    
    // Si on est dans le Frigo, on ne doit PAS afficher les épices du Garde-Manger
    if (storageKey == 'ingredients_frigo') {
      // Épices sèches (sel, poivre, épices) ne doivent PAS apparaître dans le Frigo
      if (nameNormalized.contains('sel') && !nameNormalized.contains('salade')) return false;
      if (nameNormalized.contains('poivre') && !nameNormalized.contains('sauce')) return false;
      if (catNormalized.contains('épice') && !nameNormalized.contains('sauce')) {
        // Vérifier si c'est une épice sèche (pas un condiment frais)
        final condimentsFrais = ['mayonnaise', 'ketchup', 'moutarde', 'relish'];
        final isCondimentFrais = condimentsFrais.any((c) => nameNormalized.contains(c));
        if (!isCondimentFrais) return false;
      }
      // Huiles et vinaigres ne doivent PAS apparaître dans le Frigo
      if (nameNormalized.contains('huile') || nameNormalized.contains('vinaigre')) {
        // Sauf si c'est une vinaigrette (condiment frais)
        if (!nameNormalized.contains('vinaigrette')) return false;
      }
    }
    
    // Si on est dans le Garde-Manger, on ne doit PAS afficher les condiments frais du Frigo
    if (storageKey == 'ingredients_gardemanger') {
      final condimentsFrais = ['mayonnaise', 'ketchup', 'moutarde', 'relish', 'pesto', 'tapenade'];
      final isCondimentFrais = condimentsFrais.any((c) => nameNormalized.contains(c));
      if (isCondimentFrais && catNormalized.contains('condiment')) {
        // Vérifier si c'est vraiment un condiment frais (pas une épice)
        if (!nameNormalized.contains('épice') && !nameNormalized.contains('sel') && !nameNormalized.contains('poivre')) {
          return false;
        }
      }
    }
    
    return true;
  }

  /// Trouve automatiquement la catégorie d'un ingrédient avec détection améliorée et mémoire
  static Future<String> detectCategory(String ingredientName, String storageKey) async {
    // PRIORITÉ 1 : Vérifier la mémoire utilisateur (apprentissage)
    final memoryCategory = await _checkMemory(ingredientName, storageKey);
    if (memoryCategory != null) {
      return memoryCategory;
    }

    // PRIORITÉ 2 : Détection automatique par mots-clés
    final categories = getCategories(storageKey);
    final nameNormalized = _normalizeText(ingredientName);
    final nameWords = nameNormalized.split(' ');

    // Score pour chaque catégorie (plus le score est élevé, plus c'est probable)
    final Map<String, int> categoryScores = {};

    // Chercher dans toutes les catégories (sauf "Divers")
    for (final category in categories) {
      if (category.id == 'divers') continue;
      
      int score = 0;
      
      // Vérifier chaque mot-clé de la catégorie
      for (final keyword in category.keywords) {
        final keywordNormalized = _normalizeText(keyword);
        final keywordWords = keywordNormalized.split(' ');
        
        // Correspondance exacte = score élevé
        if (nameNormalized == keywordNormalized) {
          score += 100;
        }
        // Correspondance de phrase complète (plusieurs mots) = score élevé
        else if (keywordWords.length > 1 && nameNormalized.contains(keywordNormalized)) {
          score += 50;
        }
        // Correspondance de mot simple = score moyen
        else if (keywordWords.length == 1) {
          // CORRECTION : Utiliser contains() pour attraper les pluriels et variantes
          // Exemple : 'avocats' contient 'avocat', 'Avocats' (après normalisation) contient 'avocat'
          if (nameNormalized.contains(keywordNormalized)) {
            // Score plus élevé si le mot est long (plus précis)
            score += keywordNormalized.length > 4 ? 20 : 10;
          }
          // Vérifier aussi chaque mot individuellement pour plus de précision
          for (final word in nameWords) {
            if (word == keywordNormalized || word.contains(keywordNormalized) || keywordNormalized.contains(word)) {
              score += keywordNormalized.length > 4 ? 15 : 8;
            }
          }
        }
      }
      
      if (score > 0) {
        categoryScores[category.id] = score;
      }
    }

    // Retourner la catégorie avec le score le plus élevé
    if (categoryScores.isNotEmpty) {
      final sortedCategories = categoryScores.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      return sortedCategories.first.key;
    }

    // PRIORITÉ 3 : Si rien trouvé, retourner "Divers"
    return 'divers';
  }

  /// Version synchrone pour compatibilité (utilise "divers" par défaut si mémoire non disponible)
  static String detectCategorySync(String ingredientName, String storageKey) {
    final categories = getCategories(storageKey);
    final nameNormalized = _normalizeText(ingredientName);
    final nameWords = nameNormalized.split(' ');

    final Map<String, int> categoryScores = {};

    for (final category in categories) {
      if (category.id == 'divers') continue;
      
      int score = 0;
      
      for (final keyword in category.keywords) {
        final keywordNormalized = _normalizeText(keyword);
        final keywordWords = keywordNormalized.split(' ');
        
        if (nameNormalized == keywordNormalized) {
          score += 100;
        } else if (keywordWords.length > 1 && nameNormalized.contains(keywordNormalized)) {
          score += 50;
        } else if (keywordWords.length == 1) {
          // CORRECTION : Utiliser contains() pour attraper les pluriels et variantes
          if (nameNormalized.contains(keywordNormalized)) {
            score += keywordNormalized.length > 4 ? 20 : 10;
          }
          // Vérifier aussi chaque mot individuellement
          for (final word in nameWords) {
            if (word == keywordNormalized || word.contains(keywordNormalized) || keywordNormalized.contains(word)) {
              score += keywordNormalized.length > 4 ? 15 : 8;
            }
          }
        }
      }
      
      if (score > 0) {
        categoryScores[category.id] = score;
      }
    }

    if (categoryScores.isNotEmpty) {
      final sortedCategories = categoryScores.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      return sortedCategories.first.key;
    }

    return 'divers';
  }

  /// Trouve une catégorie par son ID
  static IngredientCategory? findCategory(String categoryId, String storageKey) {
    final categories = getCategories(storageKey);
    try {
      return categories.firstWhere((cat) => cat.id == categoryId);
    } catch (e) {
      // Si pas trouvé, retourner "Divers"
      return categories.firstWhere((cat) => cat.id == 'divers');
    }
  }

  /// Détermine le meilleur storage (Frigo, Garde-Manger, ou Épices) pour un ingrédient
  /// Utilise la détection intelligente basée sur les catégories
  static String detectStorageKeyForIngredient(String ingredientName) {
    final nameNormalized = _normalizeText(ingredientName);
    
    // RÈGLE SPÉCIALE 1 : Condiments frais → Frigo (priorité absolue)
    final condimentsFrais = ['mayonnaise', 'ketchup', 'moutarde', 'relish', 'sauce tartare', 
                             'sauce cocktail', 'sauce aïoli', 'pesto', 'tapenade',
                             'sauce salade', 'dressing', 'vinaigrette', 'sauce barbecue', 'sauce bbq'];
    if (condimentsFrais.any((c) => nameNormalized.contains(c))) {
      // Mais vérifier si c'est vraiment frais (pas une épice)
      if (!nameNormalized.contains('épice') && !nameNormalized.contains('poivre') && !nameNormalized.contains('sel')) {
        return 'ingredients_frigo';
      }
    }
    
    // RÈGLE SPÉCIALE 2 : Épices sèches → Épices (priorité élevée)
    final epicesSecherKeywords = ['sel', 'poivre', 'cannelle', 'curcuma', 'cumin', 'paprika', 'piment',
                                   'thym séché', 'romarin séché', 'origan séché', 'basilic séché', 
                                   'persil séché', 'herbes séchées', 'curry', 'garam masala', 'ras el hanout'];
    if (epicesSecherKeywords.any((e) => nameNormalized.contains(e))) {
      // Exclure les sauces qui contiennent ces mots
      if (!nameNormalized.contains('sauce') && !nameNormalized.contains('ketchup') && 
          !nameNormalized.contains('mayonnaise') && !nameNormalized.contains('moutarde')) {
        return 'ingredients_epices';
      }
    }
    
    // RÈGLE SPÉCIALE 3 : Ail haché → Frigo si frais, Garde-Manger si en conserve
    if (nameNormalized.contains('ail') && (nameNormalized.contains('haché') || nameNormalized.contains('hache'))) {
      if (nameNormalized.contains('conserve') || nameNormalized.contains('en boîte') || 
          nameNormalized.contains('en boite') || nameNormalized.contains('à l\'huile')) {
        return 'ingredients_gardemanger';
      } else {
        return 'ingredients_frigo';
      }
    }
    
    // RÈGLE SPÉCIALE 4 : Conserves → Garde-Manger (priorité élevée)
    if (nameNormalized.contains('conserve') || nameNormalized.contains('en boîte') || 
        nameNormalized.contains('en boite') || nameNormalized.contains('canne') || 
        nameNormalized.contains('thon en') || nameNormalized.contains('sardine en')) {
      return 'ingredients_gardemanger';
    }
    
    // RÈGLE SPÉCIALE 5 : Huiles et vinaigres → Garde-Manger (sauf vinaigrette)
    if ((nameNormalized.contains('huile') || nameNormalized.contains('vinaigre')) && 
        !nameNormalized.contains('vinaigrette')) {
      return 'ingredients_gardemanger';
    }
    
    // MÉTHODE INTELLIGENTE : Tester chaque storage avec CategoryManager
    final storagesToTest = ['ingredients_frigo', 'ingredients_gardemanger', 'ingredients_epices'];
    
    for (final storage in storagesToTest) {
      final category = detectCategorySync(ingredientName, storage);
      
      // Si une catégorie valide (non "divers") est trouvée, vérifier qu'elle existe vraiment dans ce storage
      if (category != 'divers') {
        final foundCategory = findCategory(category, storage);
        if (foundCategory != null && foundCategory.id == category) {
          // Vérification supplémentaire : certains ingrédients peuvent matcher plusieurs storages
          // Utiliser une logique de priorité
          
          // Priorité 1 : Si c'est une épice (catégorie épices) → Épices
          if (storage == 'ingredients_epices' && 
              (category.contains('epice') || category.contains('herbe') || category.contains('melange'))) {
            return storage;
          }
          
          // Priorité 2 : Si c'est un condiment frais dans Frigo → Frigo
          if (storage == 'ingredients_frigo' && category == 'condiments_epices') {
            final condimentsFraisCheck = ['mayonnaise', 'ketchup', 'moutarde', 'relish', 'pesto'];
            if (condimentsFraisCheck.any((c) => nameNormalized.contains(c))) {
              return storage;
            }
          }
          
          // Priorité 3 : Si c'est une conserve → Garde-Manger
          if (storage == 'ingredients_gardemanger' && 
              (category == 'conserves' || category == 'produits_secs')) {
            return storage;
          }
          
          // Pour les autres cas, accepter le premier match valide
          // Mais préférer Frigo pour les fruits/légumes/viandes, Garde-Manger pour le reste
          if (storage == 'ingredients_frigo' && 
              (category == 'fruits_legumes' || category == 'viandes_poissons' || 
               category == 'produits_laitiers_oeufs' || category == 'boulangerie')) {
            return storage;
          }
          
          if (storage == 'ingredients_gardemanger' && 
              (category == 'cereales_pates' || category == 'boissons')) {
            return storage;
          }
        }
      }
    }
    
    // Si aucune correspondance claire, tester dans l'ordre de priorité
    for (final storage in storagesToTest) {
      final category = detectCategorySync(ingredientName, storage);
      if (category != 'divers') {
        return storage;
      }
    }
    
    // DÉFAUT : Frigo (le plus commun)
    return 'ingredients_frigo';
  }

  /// Groupe les ingrédients par catégorie et FILTRE selon le storageKey
  static Map<String, List<int>> groupItems(List<dynamic> items, String storageKey) {
    final Map<String, List<int>> grouped = {};
    
    for (int i = 0; i < items.length; i++) {
      final item = items[i];
      String category = '';
      String name = '';
      
      try {
        category = (item as dynamic).category ?? '';
        name = (item as dynamic).name ?? '';
      } catch (e) {
        continue;
      }
      
      // CORRECTION : Toujours re-détecter si la catégorie est 'divers' ou 'autres' ou vide
      // Cela permet de corriger les items mal classés même dans groupItems
      if (category.isEmpty || category == 'divers' || category == 'autres') {
        category = detectCategorySync(name, storageKey);
        try {
          (item as dynamic).category = category;
        } catch (e) {
          // Ignorer si on ne peut pas modifier
        }
      }
      
      // FILTRAGE CRITIQUE : Ne pas afficher les items qui ne doivent pas être dans ce storageKey
      if (!_shouldDisplayInStorage(name, category, storageKey)) {
        continue; // Skip cet item
      }
      
      if (!grouped.containsKey(category)) {
        grouped[category] = [];
      }
      grouped[category]!.add(i);
    }

    // CORRECTION : Trier les clés pour éviter les sections en double
    // "Divers" toujours à la fin, puis tri alphabétique
    final sortedKeys = grouped.keys.toList();
    sortedKeys.sort((a, b) {
      if (a == 'divers') return 1;
      if (b == 'divers') return -1;
      if (a == 'autres') return 1; // Compatibilité avec anciennes catégories
      if (b == 'autres') return -1;
      // Tri alphabétique pour garantir l'ordre
      return a.compareTo(b);
    });
    
    // CORRECTION : Supprimer les doublons de catégories (au cas où)
    final uniqueKeys = <String>{};
    final finalKeys = <String>[];
    for (final key in sortedKeys) {
      if (!uniqueKeys.contains(key)) {
        uniqueKeys.add(key);
        finalKeys.add(key);
      }
    }

    final sortedMap = <String, List<int>>{};
    for (final key in finalKeys) {
      if (grouped.containsKey(key) && grouped[key]!.isNotEmpty) {
        sortedMap[key] = grouped[key]!;
      }
    }

    return sortedMap;
  }
}
