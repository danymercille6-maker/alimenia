// expiration_service.dart - Service pour gérer les durées de conservation des ingrédients

/// Service pour gérer les durées de conservation par défaut des ingrédients
class ExpirationService {
  /// Durées de conservation par défaut (en jours) par catégorie
  /// Ces durées sont des estimations moyennes et peuvent être personnalisées
  static final Map<String, Map<String, int>> _defaultShelfLife = {
    // Frigo
    'ingredients_frigo': {
      'viande': 3, // Viande fraîche
      'poisson': 2, // Poisson frais
      'volaille': 3, // Volaille fraîche
      'charcuterie': 5, // Charcuterie
      'produits_laitiers': 7, // Lait, yaourt, fromage
      'fromage': 14, // Fromage affiné
      'oeufs': 21, // Œufs
      'legumes': 7, // Légumes frais
      'fruits': 5, // Fruits frais
      'herbes': 7, // Herbes fraîches
      'condiments': 90, // Condiments (ketchup, moutarde, etc.)
      'boissons': 7, // Jus, lait, etc.
      'autres': 7, // Par défaut pour frigo
    },
    // Garde-manger
    'ingredients_gardemanger': {
      'cereales': 365, // Céréales sèches
      'legumineuses': 365, // Lentilles, haricots secs
      'pates': 365, // Pâtes
      'riz': 365, // Riz
      'farine': 180, // Farine
      'sucre': 730, // Sucre
      'huiles': 365, // Huiles
      'conserves': 1095, // Conserves (3 ans)
      'epices_sechees': 730, // Épices séchées
      'noix': 180, // Noix, amandes
      'autres': 180, // Par défaut pour garde-manger
    },
    // Épices
    'epices': {
      'epices': 730, // Épices en général (2 ans)
      'herbes_sechees': 365, // Herbes séchées (1 an)
      'autres': 365, // Par défaut pour épices
    },
  };

  /// Durées de conservation spécifiques par nom d'ingrédient (prioritaire sur les catégories)
  static final Map<String, int> _specificShelfLife = {
    // Produits laitiers
    'lait': 7,
    'yaourt': 14,
    'fromage': 14,
    'beurre': 30,
    'crème': 7,
    'fromage blanc': 7,
    
    // Viandes
    'boeuf': 3,
    'porc': 3,
    'agneau': 3,
    'veau': 3,
    'poulet': 3,
    'dinde': 3,
    'saumon': 2,
    'thon': 2,
    'crevette': 2,
    
    // Fruits et légumes
    'banane': 5,
    'pomme': 14,
    'orange': 14,
    'tomate': 7,
    'salade': 5,
    'carotte': 14,
    'brocoli': 5,
    'champignon': 5,
    
    // Autres
    'pain': 5,
    'oeuf': 21,
    'jambon': 5,
    'bacon': 7,
  };

  /// Obtient la durée de conservation par défaut pour un ingrédient
  /// 
  /// [ingredientName] : Nom de l'ingrédient
  /// [categoryId] : ID de la catégorie
  /// [storageKey] : Clé de stockage ('ingredients_frigo', 'ingredients_gardemanger', 'epices')
  /// 
  /// Retourne la durée en jours, ou null si non trouvée
  static int? getDefaultShelfLife(
    String ingredientName,
    String categoryId,
    String storageKey,
  ) {
    // 1. Vérifier d'abord les durées spécifiques par nom
    final normalizedName = _normalizeName(ingredientName);
    if (_specificShelfLife.containsKey(normalizedName)) {
      return _specificShelfLife[normalizedName];
    }

    // 2. Vérifier les durées par catégorie et type de stockage
    final shelfLifeByStorage = _defaultShelfLife[storageKey];
    if (shelfLifeByStorage != null) {
      // Chercher par catégorie
      if (shelfLifeByStorage.containsKey(categoryId)) {
        return shelfLifeByStorage[categoryId];
      }
      
      // Si pas trouvé, retourner la valeur par défaut pour ce type de stockage
      return shelfLifeByStorage['autres'];
    }

    // 3. Si rien trouvé, retourner null
    return null;
  }

  /// Normalise le nom d'un ingrédient pour la recherche
  static String _normalizeName(String name) {
    return name.toLowerCase().trim();
  }

  /// Calcule la date de péremption à partir de la date d'achat et de la durée de conservation
  /// 
  /// [purchaseDate] : Date d'achat
  /// [shelfLifeDays] : Durée de conservation en jours
  /// 
  /// Retourne la date de péremption
  static DateTime calculateExpirationDate(
    DateTime purchaseDate,
    int shelfLifeDays,
  ) {
    return purchaseDate.add(Duration(days: shelfLifeDays));
  }

  /// Suggère une durée de conservation pour un ingrédient
  /// 
  /// Retourne la durée suggérée en jours, ou 7 par défaut
  static int suggestShelfLife(
    String ingredientName,
    String categoryId,
    String storageKey,
  ) {
    return getDefaultShelfLife(ingredientName, categoryId, storageKey) ?? 7;
  }
}

