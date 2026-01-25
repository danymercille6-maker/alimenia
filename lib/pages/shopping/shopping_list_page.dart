// shopping_list_page.dart - Version Corrigée (Accents & Parsing)

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';

import '../../app_localizations.dart';
import '../../theme/app_theme.dart'; // Pour AppTheme
import '../../services/firestore_service.dart';
import '../inventory/ingredient_categories.dart';
import '../nutrition/meal_selection_page.dart';
import '../recipes/generateur_ia.dart' show AIService;
import '../guides/page_guide_widget.dart';

// ═══════════════════════════════════════════════════════════════
// MODÈLES DE DONNÉES
// ═══════════════════════════════════════════════════════════════

class GroceryItem {
  final String name;
  final String category;
  final String quantity; // Quantité de l'ingrédient
  bool isChecked;
  
  GroceryItem({
    required this.name,
    required this.category,
    this.quantity = '',
    this.isChecked = false,
  });
  
  Map<String, dynamic> toJson() => {
    'name': name,
    'category': category,
    'quantity': quantity,
    'isChecked': isChecked,
  };
  
  factory GroceryItem.fromJson(Map<String, dynamic> json) => GroceryItem(
    name: json['name'] as String? ?? 'Inconnu',
    category: json['category'] as String? ?? 'Autres',
    quantity: json['quantity'] as String? ?? '',
    isChecked: json['isChecked'] as bool? ?? false,
  );
}

class GroceryListData {
  final String id;
  final String title;
  final String timestamp;
  final List<GroceryItem> items;
  final String? tips;
  final String? dietLabel;
  
  GroceryListData({
    required this.id,
    required this.title,
    required this.timestamp,
    required this.items,
    this.tips,
    this.dietLabel,
  });
  
  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'timestamp': timestamp,
    'items': items.map((item) => item.toJson()).toList(),
    'tips': tips,
    'dietLabel': dietLabel,
  };
  
  factory GroceryListData.fromJson(Map<String, dynamic> json) => GroceryListData(
    id: json['id'] as String? ?? DateTime.now().toIso8601String(),
    title: json['title'] as String? ?? 'Liste d\'épicerie',
    timestamp: json['timestamp'] as String? ?? DateTime.now().toIso8601String(),
    items: (json['items'] as List<dynamic>?)
        ?.map((item) => GroceryItem.fromJson(item as Map<String, dynamic>))
        .toList() ?? [],
    tips: json['tips'] as String?,
    dietLabel: json['dietLabel'] as String?,
  );
}

// ═══════════════════════════════════════════════════════════════
// PAGE PRINCIPALE
// ═══════════════════════════════════════════════════════════════

class ShoppingListPage extends StatefulWidget {
  const ShoppingListPage({super.key});

  @override
  State<ShoppingListPage> createState() => _ShoppingListPageState();
}

class _ShoppingListPageState extends State<ShoppingListPage> {
  List<String> _savedLists = [];
  final Map<String, GroceryListData> _parsedLists = {};
  final FirestoreService _firestoreService = FirestoreService();
  bool _isGenerating = false;
  // État d'expansion des catégories par liste (clé = listId, valeur = Map<categoryName, isExpanded>)
  final Map<String, Map<String, bool>> _expandedCategoriesByList = {};

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    await _loadSavedLists();
    await _importPendingRecipeList();
  }

  Future<void> _loadSavedLists() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _savedLists = prefs.getStringList('grocery_lists') ?? [];
    });
  }

  String _sanitizeGroceryListJson(
    String jsonContent, {
    required bool isRouteMode,
    required List<String> dietIds,
  }) {
    if (!isRouteMode && dietIds.isEmpty) {
      return jsonContent;
    }

    bool _containsAny(String haystack, List<String> needles) {
      return needles.any(haystack.contains);
    }

    bool _isVegetarian(List<String> diets) {
      return diets.any((d) => d.toLowerCase().contains('vegetar'));
    }

    bool _isVegan(List<String> diets) {
      return diets.any((d) => d.toLowerCase().contains('vegan'));
    }

    bool _isAyurvedic(List<String> diets) {
      return diets.any((d) =>
          d.toLowerCase().contains('ayur') || d.toLowerCase().contains('kapha'));
    }

    String _formatDietLabels(List<String> diets) {
      if (diets.isEmpty) {
        return '';
      }
      String mapLabel(String diet) {
        final normalized = diet.toLowerCase();
        if (normalized == 'none' || normalized.contains('standard')) {
          return 'Standard';
        }
        if (normalized.contains('vegan') || normalized.contains('végétalien')) {
          return 'Végétalien';
        }
        if (normalized.contains('vegetar') || normalized.contains('végétarien')) {
          return 'Végétarien';
        }
        if (normalized.contains('keto') || normalized.contains('ceto') || normalized.contains('cétog')) {
          return 'Cétogène';
        }
        if (normalized.contains('gluten')) {
          return 'Sans gluten';
        }
        if (normalized.contains('mediterranean') || normalized.contains('méditerran')) {
          return 'Méditerranéen';
        }
        if (normalized.contains('flexi')) {
          return 'Flexitarien';
        }
        if (normalized.contains('ayur') || normalized.contains('kapha')) {
          return 'Ayurvédique';
        }
        return diet;
      }

      final labels = diets.map(mapLabel).toSet().toList();
      return labels.join(', ');
    }

    bool _isGlutenFree(List<String> diets) {
      return diets.any((d) =>
          d.toLowerCase().contains('gluten') ||
          d.toLowerCase().contains('sans_gluten'));
    }

    bool _isKeto(List<String> diets) {
      return diets.any((d) =>
          d.toLowerCase().contains('keto') ||
          d.toLowerCase().contains('ceto') ||
          d.toLowerCase().contains('cétog'));
    }

    bool _isMediterranean(List<String> diets) {
      return diets.any((d) =>
          d.toLowerCase().contains('mediterranean') ||
          d.toLowerCase().contains('méditerran'));
    }

    bool _isFlexitarian(List<String> diets) {
      return diets.any((d) => d.toLowerCase().contains('flexi'));
    }

    String _normalizeRouteQuantity(
      String quantity,
      String nameLower,
      String categoryLower,
    ) {
      if (!isRouteMode) {
        return quantity;
      }

      if (quantity.isEmpty) {
        return '1 unité';
      }

      final quantityLower = quantity.toLowerCase();
      if (_containsAny(quantityLower, [
        'boîte',
        'boites',
        'paquet',
        'sac',
        'bouteille',
        'pot',
        'unité',
        'unités',
        'tranches',
      ])) {
        return quantity;
      }

      final hasKg = quantityLower.contains('kg');
      final hasG = quantityLower.contains('g');
      if (!hasKg && !hasG) {
        return quantity;
      }

      double? value = double.tryParse(
        RegExp(r'([\d\.,]+)').firstMatch(quantityLower)?.group(1)?.replaceAll(',', '.') ?? '',
      );
      if (value == null) {
        return '1 unité';
      }
      final grams = hasKg ? value * 1000 : value;

      final isProduce = categoryLower.contains('fruit') ||
          categoryLower.contains('légume') ||
          categoryLower.contains('legume');

      final isPackaged = _containsAny(nameLower, [
        'pain',
        'wrap',
        'tortilla',
        'craquelin',
        'fromage',
        'jambon',
        'dinde',
        'poulet cuit',
        'salami',
        'noix',
        'amande',
        'yogourt',
        'yaourt',
        'thon en conserve',
        'conserve',
      ]);

      if (isProduce) {
        final units = grams >= 1200
            ? 3
            : grams >= 700
                ? 2
                : 1;
        return '$units unité${units > 1 ? 's' : ''}';
      }

      if (isPackaged) {
        return '1 paquet';
      }

      return '1 unité';
    }

    try {
      final decoded = jsonDecode(jsonContent);
      final data = decoded['liste'] ?? decoded;
      if (data is! Map<String, dynamic>) {
        return jsonContent;
      }
      final rawItems = data['items'];
      if (rawItems is! List) {
        return jsonContent;
      }

      final isVegetarian = _isVegetarian(dietIds);
      final isVegan = _isVegan(dietIds);
      final isAyurvedic = _isAyurvedic(dietIds);
      final isGlutenFree = _isGlutenFree(dietIds);
      final isKeto = _isKeto(dietIds);
      final isMediterranean = _isMediterranean(dietIds);
      final isFlexitarian = _isFlexitarian(dietIds);

      final routeBlockedKeywords = [
        'à cuire',
        'a cuire',
        'à réchauffer',
        'a rechauffer',
        'cru',
        'haché',
        'hache',
        'riz',
        'quinoa',
        'pâtes',
        'pates',
        'couscous',
        'semoule',
        'patate',
        'pomme de terre',
        'huile',
        'ghee',
        'vinaigre',
      ];
      final routeMeatKeywords = [
        'poulet',
        'boeuf',
        'bœuf',
        'porc',
        'saumon',
        'poisson',
        'viande',
      ];
      final routeMeatExceptions = [
        'cuit',
        'froid',
        'fumé',
        'conserve',
        'thon',
        'jambon',
        'dinde',
      ];

      final veganBlocked = [
        'viande',
        'poulet',
        'boeuf',
        'bœuf',
        'porc',
        'poisson',
        'saumon',
        'thon',
        'jambon',
        'dinde',
        'fromage',
        'lait',
        'yaourt',
        'yogourt',
        'oeuf',
        'œuf',
        'miel',
      ];
      final vegetarianBlocked = [
        'viande',
        'poulet',
        'boeuf',
        'bœuf',
        'porc',
        'poisson',
        'saumon',
        'thon',
        'jambon',
        'dinde',
      ];
      final glutenBlocked = [
        'blé',
        'ble',
        'orge',
        'seigle',
        'avoine',
        'pain',
        'pâtes',
        'pates',
        'couscous',
        'semoule',
        'biscotte',
        'craquelin',
        'crackers',
      ];
      final ketoBlocked = [
        'sucre',
        'pain',
        'riz',
        'pâtes',
        'pates',
        'quinoa',
        'couscous',
        'semoule',
        'patate',
        'pomme de terre',
        'banane',
      ];
      final mediterraneanLimit = [
        'viande rouge',
        'boeuf',
        'bœuf',
        'porc',
      ];

      final filteredItems = <Map<String, dynamic>>[];
      for (final item in rawItems) {
        if (item is! Map<String, dynamic>) {
          continue;
        }
        final name = (item['nom'] ?? item['name'] ?? '').toString();
        if (name.trim().isEmpty) {
          continue;
        }
        final nameLower = name.toLowerCase();
        final category =
            (item['categorie'] ?? item['category'] ?? '').toString();
        final categoryLower = category.toLowerCase();
        final quantity =
            (item['quantite'] ?? item['quantity'] ?? '').toString();

        if (isRouteMode) {
          if (_containsAny(nameLower, routeBlockedKeywords)) {
            continue;
          }
          if (_containsAny(nameLower, routeMeatKeywords) &&
              !_containsAny(nameLower, routeMeatExceptions)) {
            continue;
          }
        }

        if (isVegan && _containsAny(nameLower, veganBlocked)) {
          continue;
        }
        if (isVegetarian && _containsAny(nameLower, vegetarianBlocked)) {
          continue;
        }
        if (isGlutenFree && _containsAny(nameLower, glutenBlocked)) {
          continue;
        }
        if (isKeto && _containsAny(nameLower, ketoBlocked)) {
          continue;
        }
        if (isAyurvedic && _containsAny(nameLower, ['ghee', 'huile', 'fromage', 'lait'])) {
          continue;
        }
        if (isMediterranean && _containsAny(nameLower, mediterraneanLimit)) {
          continue;
        }
        if (isFlexitarian && _containsAny(nameLower, ['viande rouge'])) {
          continue;
        }

        final normalizedQuantity =
            _normalizeRouteQuantity(quantity, nameLower, categoryLower);

        filteredItems.add({
          'nom': name,
          'categorie': category.isEmpty ? 'Autres' : category,
          'quantite': normalizedQuantity,
        });
      }

      data['items'] = filteredItems;
      final formattedDiets = _formatDietLabels(dietIds);
      if (formattedDiets.isNotEmpty) {
        data['regimes'] = formattedDiets;
      }
      return jsonEncode(decoded);
    } catch (e) {
      debugPrint('Erreur sanitation liste épicerie: $e');
      return jsonContent;
    }
  }

  Future<void> _importPendingRecipeList() async {
    final prefs = await SharedPreferences.getInstance();
    final fromRecipe = prefs.getBool('shopping_list_from_recipe') ?? false;
    final pending = prefs.getStringList('pending_shopping_list_ingredients') ?? [];

    if (!fromRecipe || pending.isEmpty) {
      return;
    }

    String _formatQuantity(dynamic quantity, String unit) {
      if (quantity == null) {
        return unit.isNotEmpty ? unit : '';
      }
      if (quantity is num) {
        final value = quantity % 1 == 0 ? quantity.toInt().toString() : quantity.toString();
        return unit.isNotEmpty ? '$value $unit' : value;
      }
      final value = quantity.toString();
      return unit.isNotEmpty ? '$value $unit' : value;
    }

    final items = <Map<String, dynamic>>[];
    for (final raw in pending) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        final name = decoded['name']?.toString().trim();
        if (name == null || name.isEmpty) {
          continue;
        }
        final quantity = decoded['quantity'];
        final unit = decoded['unit']?.toString().trim() ?? '';
        items.add({
          'nom': name,
          'categorie': 'Autres',
          'quantite': _formatQuantity(quantity, unit),
        });
      } catch (e) {
        debugPrint('Erreur parsing ingrédient en attente: $e');
      }
    }

    if (items.isEmpty) {
      return;
    }

    final listJson = jsonEncode({
      'liste': {
        'titre': 'Liste d\'épicerie - Recette',
        'items': items,
        'conseils': ['Liste générée depuis une recette'],
      },
    });

    _savedLists.add(listJson);
    await prefs.setStringList('grocery_lists', _savedLists);

    await prefs.remove('pending_shopping_list_ingredients');
    await prefs.setBool('shopping_list_from_recipe', false);

    if (mounted) {
      setState(() {});
    }
  }

  // --- LOGIQUE IA ---

  Future<Map<String, dynamic>> _loadPreferencesFromMealSelection() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'dietIds': prefs.getStringList('selected_diet') ?? [],
      'dietId': prefs.getString('selected_diet_id') ?? '',
      'proteins': prefs.getStringList('selected_proteins') ?? [],
      'excludedIngredients': prefs.getStringList('excluded_ingredients') ?? [],
      'complexity': prefs.getString('recipe_complexity') ?? '',
    };
  }

  Future<void> _generateGroceryList({
    required int numberOfPeople,
    required int numberOfDays,
    required List<String> selectedMeals,
    required bool adultPortions,
    required bool simpleMode,
  }) async {
    if (_isGenerating) return;

    setState(() {
      _isGenerating = true;
    });

    try {
      if (!mounted) return;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      final preferences = await _loadPreferencesFromMealSelection();
      final prefs = await SharedPreferences.getInstance();

      // Construire le texte des préférences de régime
      List<String> preferenceParts = [];
      final complexity = preferences['complexity'] as String? ?? '';
      final isRouteMode = complexity.toLowerCase().contains('route');
      final languageCode = AppLocalizations.instance.currentLanguage;
      
      // Régimes alimentaires
      final dietIds = (preferences['dietIds'] as List<dynamic>? ?? [])
          .map((d) => d.toString())
          .toList();
      final dietId = preferences['dietId']?.toString().trim() ?? '';
      if (dietIds.isEmpty && dietId.isNotEmpty) {
        dietIds.add(dietId);
      }
      if (dietIds.isNotEmpty) {
        preferenceParts.add('Régimes: ${dietIds.join(', ')}');
      }
      
      // Protéines sélectionnées
      final proteins = preferences['proteins'] as List<dynamic>? ?? [];
      if (proteins.isNotEmpty) {
        preferenceParts.add('Protéines: ${proteins.join(', ')}');
      }
      
      // Ingrédients exclus
      final excluded = preferences['excludedIngredients'] as List<dynamic>? ?? [];
      if (excluded.isNotEmpty) {
        preferenceParts.add('Sans: ${excluded.join(', ')}');
      }

      // Construire le texte des repas
      final mealsText = selectedMeals.map((meal) {
        switch (meal) {
          case 'dejeuner': return 'Déjeuner';
          case 'diner': return 'Dîner';
          case 'souper': return 'Souper';
          case 'collation': return 'Collation';
          default: return meal;
        }
      }).join(', ');

      // Calculer le nombre total de repas
      final totalMeals = selectedMeals.length * numberOfDays;

      // Règles de diètes pour la liste d'épicerie (respect strict)
      String dietRulesText = '';
      if (dietIds.isNotEmpty) {
        final normalizedDiets =
            dietIds.map((d) => d.toString().toLowerCase()).toList();
        final rules = <String>[
          'Respecter TOUTES les diètes sélectionnées simultanément (intersection stricte).',
        ];

        if (normalizedDiets.any((d) => d.contains('vegan') || d.contains('végétalien'))) {
          rules.add(
              'VÉGAN : Interdit viande, poisson, produits laitiers, œufs, miel.');
        }
        if (normalizedDiets.any((d) => d.contains('vegetarian') || d.contains('végétarien'))) {
          rules.add('VÉGÉTARIEN : Interdit viande, volaille, poisson, fruits de mer.');
        }
        if (normalizedDiets.any((d) => d.contains('gluten'))) {
          rules.add(
              'SANS GLUTEN : Interdit blé, orge, seigle, avoine non certifiée.');
        }
        if (normalizedDiets.any((d) => d.contains('keto') || d.contains('cétogène'))) {
          rules.add(
              'KETO : Éviter sucre, pain, riz, pâtes, patates. Favoriser lipides et légumes verts.');
        }
        if (normalizedDiets.any((d) => d.contains('mediterranean') || d.contains('méditerranéen'))) {
          rules.add(
              'MÉDITERRANÉEN : Prioriser huile d’olive, légumes, poisson. Limiter viande rouge et sucre.');
        }
        if (normalizedDiets.any((d) => d.contains('flexitarian') || d.contains('flexitarien'))) {
          rules.add(
              'FLEXITARIEN : Base végétale, viande/poisson seulement en petite quantité.');
        }
        if (normalizedDiets.any((d) => d.contains('kapha') || d.contains('ayurvédique'))) {
          rules.add(
              'KAPHA/AYURVÉDIQUE : Éviter produits laitiers, gras lourd, sucre; privilégier chaud et épicé.');
        }

        dietRulesText = '''
RÈGLES DIÉTÉTIQUES (OBLIGATOIRES) :
${rules.map((rule) => '- $rule').join('\n')}

''';
      }

      final complexityText = isRouteMode
          ? '''
MODE "SUR LA ROUTE" (CONTRAINTES ABSOLUES -  SANS CUISINE) :

Ceci est pour un travailleur qui n'a AUCUN accès à une cuisine, un micro-ondes ou de l'eau bouillante.

1. RÈGLE DU "PRÊT-À-MANGER" (READY-TO-EAT) :

   - L'aliment doit être comestible IMMÉDIATEMENT à l'ouverture de l'emballage.

   - OUI : Viandes froides, thon en conserve (ouvrable), fromage, pain, noix, fruits, légumes crus, craquelins, yogourt à boire.

   - NON : Tout ce qui est "cru" animal (poulet cru, bœuf haché), pâtes sèches, riz sec, conserves à réchauffer (soupes condensées).

2. RÈGLE DES QUANTITÉS (UNITÉS VS POIDS) :

   - INTERDICTION d'utiliser des grammes pour les items unitaires.

   - ÉCRIRE : "2 pommes", "1 paquet de dinde", "1 sac de pain", "2 conserves de thon".

   - NE PAS ÉCRIRE : "300g de pommes", "150g de pain".

3. INTERDICTIONS SPÉCIFIQUES :

   - Pas de "à cuire".

   - Pas de "à réchauffer".

   - Pas de "à couper" compliqué (ex: pas de courge entière, mais "carottes bébé" ok).

Si l'utilisateur est en mode "Sur la route", cette logique ÉCRASE toutes les autres suggestions de cuisson.

'''
          : '';

      final sizeRulesText = numberOfDays == 1
          ? '''
TAILLE DE LA LISTE (IMPORTANT) :
- C'est pour 1 jour SEULEMENT.
- Limite stricte : 6 à 8 ingrédients MAXIMUM (hors sel/poivre).
- Pas de duplication inutile, garder une liste courte et pratique.
- Une seule source de protéines MAX (ex: soit tofu, soit œufs cuits, soit légumineuses en conserve).
- Une seule base féculent MAX (ex: pain OU wraps OU riz prêt à manger).

'''
          : '';

      final languageInstruction = languageCode == 'en'
          ? 'LANGUE DE RÉPONSE : ANGLAIS. Toutes les valeurs texte (titre, items, conseils) doivent être en anglais. Les clés JSON restent en français.'
          : 'LANGUE DE RÉPONSE : FRANÇAIS.';
      
      final varietyConstraintText = simpleMode
          ? (languageCode == 'en'
              ? '''
VARIETY CONSTRAINT (SIMPLE MODE):

1. ITEM CAP: The list MUST NOT exceed 8 to 10 different items total.

2. REPETITION: Suggest eating the same meal multiple times to save money.

3. MINIMALISM: Focus only on essentials.

'''
              : '''
CONTRAINTE DE VARIÉTÉ (MODE SIMPLIFIÉ) :

1. PLAFOND D'ARTICLES : La liste NE DOIT PAS dépasser 8 à 10 articles différents au total.

2. RÉPÉTITION : Propose de manger plusieurs fois le même repas pour économiser.

3. MINIMALISME : Focus sur l'essentiel seulement.

''')
          : '';

      // Instructions pour le calcul des quantités selon le type d'ingrédient
      final quantityInstructions = '''
CALCUL DES QUANTITÉS (IMPORTANT - ARRONDIR AUX VALEURS PRATIQUES) :

Pour chaque ingrédient, calcule la quantité en fonction de :
- Nombre de personnes : $numberOfPeople
- Nombre de jours : $numberOfDays
- Nombre de repas par jour : ${selectedMeals.length}
- Total de repas : $totalMeals
- Portions : ${adultPortions ? 'Adultes (quantités plus importantes)' : 'Standard'}

RÈGLES DE CALCUL PAR CATÉGORIE :

1. VIANDES & POISSONS :
   - Base : 150-200g par personne par repas (portions adultes) ou 100-150g (standard)
   - Calcul : (base × personnes × nombre de repas avec protéines) ÷ 1000 pour obtenir les kg
   - Exemple pour $numberOfPeople personnes, $totalMeals repas : ${((adultPortions ? 175 : 125) * numberOfPeople * totalMeals / 1000).toStringAsFixed(1)} kg environ
   - ARRONDIR à des valeurs pratiques : 1 kg, 1.5 kg, 2 kg, 2.5 kg, etc.

2. FRUITS & LÉGUMES :
   - Variété importante : inclure 8-12 types différents
   - Quantité par type : 500g à 2 kg selon la durée et le nombre de personnes
   - Calcul : (500g à 1.5 kg) × facteur personnes × facteur jours
   - Pour $numberOfDays jours et $numberOfPeople personnes : varier entre 500g et ${(1.5 * numberOfPeople).toStringAsFixed(0)} kg par type
   - ARRONDIR : 500g, 750g, 1 kg, 1.5 kg, 2 kg
   - SUR LA ROUTE : utiliser des UNITÉS (ex: 1 pomme, 2 tomates, 1 concombre)
   - INTERDIT : quantités en grammes pour fruits/légumes en mode "Sur la route"

3. FÉCULENTS & CÉRÉALES (Riz, Pâtes, Quinoa, etc.) :
   - Base : 80-100g par personne par repas (portions adultes) ou 60-80g (standard)
   - Calcul : (base × personnes × nombre de repas avec féculents) ÷ 1000
   - Exemple : ${((adultPortions ? 90 : 70) * numberOfPeople * totalMeals / 1000).toStringAsFixed(1)} kg environ
   - ARRONDIR : 500g, 1 kg, 1.5 kg, 2 kg

4. PRODUITS LAITIERS :
   - Lait : 1-2 litres selon durée et personnes
   - Fromage : 200-500g selon durée
   - Yaourt : 4-8 unités selon durée
   - Beurre : 250-500g selon durée
   - ARRONDIR aux formats commerciaux standards

5. ÉPICES & CONDIMENTS :
   - QUANTITÉS FIXES (ne pas multiplier) : petits formats suffisent
   - Sel : 1 paquet (500g-1kg)
   - Poivre : 1 pot (50-100g)
   - Épices diverses : 1 pot de 50-100g chacune
   - Huile : 1 bouteille (750ml-1L)
   - Vinaigre : 1 bouteille (500ml-750ml)
   - Ne pas multiplier ces quantités par le nombre de personnes/jours

6. CONSERVES & BOÎTES :
   - 2-4 boîtes par type selon durée
   - ARRONDIR : 2, 3, 4 unités

7. PAIN & BOULANGERIE :
   - Base : 1-2 tranches par personne par repas
   - Calcul : (nombre de tranches × personnes × jours) ÷ tranches par pain
   - ARRONDIR : 1, 2, 3 pains

IMPORTANT : 
- TOUTES les quantités doivent être ARRONDIES à des valeurs pratiques et commerciales
- Utiliser des unités standards : kg, g, L, ml, unités
- Éviter les décimales complexes (ex: 1.73 kg → arrondir à 1.5 ou 2 kg)
- Sur la route : préférer unités simples (1 paquet, 1 boîte, 1 conserve, 1 sac) plutôt que des grammes.
- INTERDIT : demi‑portions (pas de 1/2 pomme, 1/2 tomate, etc.). Toujours unités entières.
- FRUITS/LÉGUMES sur la route : écrire en unités entières (1 pomme, 2 tomates, 1 concombre).
- ÉPICES : Limite stricte à SEL et POIVRE uniquement (pas d'autres épices)
''';

      final prompt = '''

Tu es un expert en planification alimentaire et nutrition.

$languageInstruction

$dietRulesText
$complexityText
$sizeRulesText
$varietyConstraintText

Génère une LISTE GÉNÉRALE D'INGRÉDIENTS VARIÉS au format JSON STRICT pour une épicerie complète.

IMPORTANT : Ne génère PAS de recettes spécifiques. Génère uniquement une liste d'ingrédients de base variés et équilibrés qui permettront de créer plusieurs recettes différentes.

PARAMÈTRES :
- Nombre de personnes : $numberOfPeople
- Durée : $numberOfDays jour(s)
- Repas à inclure : $mealsText
- Nombre total de repas : $totalMeals
- Portions : ${adultPortions ? 'Adultes (quantités plus importantes)' : 'Standard'}
${preferenceParts.isNotEmpty ? '- Préférences : ${preferenceParts.join(' | ')}' : ''}

$quantityInstructions

OBJECTIF : Créer une liste d'ingrédients polyvalents qui couvrent :
- Protéines (viandes, poissons, légumineuses, etc.) - VARIÉES
- Fruits et légumes variés (8-12 types différents)
- Féculents et céréales
- Produits laitiers
- Épices et condiments de base (SEL + POIVRE uniquement)
- Autres ingrédients essentiels

La liste doit être VARIÉE et permettre de créer plusieurs types de repas différents.

RÈGLE ANTI-CUISSON (POUR "SUR LA ROUTE") :
- Ne propose PAS d'ingrédients crus qui nécessitent une cuisson (poulet cru, poisson cru, viande crue).
- Préfère les aliments prêts à consommer et portions simples.
- Les légumes crus sont autorisés (carottes, concombres, champignons, etc.).

🛑 FORMAT DE SORTIE OBLIGATOIRE : JSON UNIQUEMENT (Pas de texte avant/après) 🛑

Structure attendue :

{
  "liste": {
    "titre": "Liste d'épicerie - ${numberOfDays} jour(s) - $numberOfPeople personne(s)",
    "items": [
      { "nom": "Poulet", "categorie": "Viandes", "quantite": "2 kg" },
      { "nom": "Riz", "categorie": "Féculents", "quantite": "1.5 kg" },
      { "nom": "Tomates", "categorie": "Fruits & Légumes", "quantite": "1.5 kg" },
      { "nom": "Sel", "categorie": "Épices", "quantite": "1 paquet (500g)" }
    ],
    "conseils": ["Vérifier les dates", "Acheter des produits frais", "Adapter les quantités selon vos besoins"]
  }
}

CATÉGORIES POSSIBLES : Viandes, Fruits & Légumes, Produits Laitiers, Féculents, Épices, Conserves, Surgelés, Autres.

IMPORTANT : Toutes les quantités doivent être CALCULÉES selon les règles ci-dessus et ARRONDIES à des valeurs pratiques.

''';

      var jsonResponse = await AIService.generateRecipe(prompt: prompt);

      // Nettoyage JSON
      try {
        final startIndex = jsonResponse.indexOf('{');
        final endIndex = jsonResponse.lastIndexOf('}');
        if (startIndex != -1 && endIndex != -1) {
          jsonResponse = jsonResponse.substring(startIndex, endIndex + 1);
        }
      } catch (e) {
        debugPrint("Erreur nettoyage: $e");
      }

      if (!mounted) return;
      Navigator.of(context).pop();

      if (jsonResponse.isEmpty) return;

      jsonResponse = _sanitizeGroceryListJson(
        jsonResponse,
        isRouteMode: isRouteMode,
        dietIds: dietIds.map((d) => d.toString()).toList(),
      );

      _savedLists.add(jsonResponse);
      await prefs.setStringList('grocery_lists', _savedLists);

      setState(() {
        _isGenerating = false;
      });

      _showListDialog(jsonResponse);

    } catch (e) {
      if (mounted) Navigator.of(context).pop();
      setState(() => _isGenerating = false);
      debugPrint("Erreur génération: $e");
    }
  }

  // --- PARSING AMÉLIORÉ ---

  GroceryListData _parseGroceryList(String jsonContent, String listId) {
    if (_parsedLists.containsKey(listId)) {
      return _parsedLists[listId]!;
    }
    
    try {
      final decoded = jsonDecode(jsonContent);
      
      // On cherche la clé "liste" ou on prend la racine
      final data = decoded['liste'] ?? decoded;

      // Récupération sécurisée du titre
      final title = data['titre'] ?? data['title'] ?? 'Liste d\'épicerie';
      
      final tips = data['conseils'] is List 
          ? (data['conseils'] as List).join('\n') 
          : data['conseils']?.toString();
      final dietLabel = data['regimes'] ??
          data['diete'] ??
          data['diet'] ??
          data['dietLabel'];
      
      final items = (data['items'] as List<dynamic>?)?.map((item) {
        return GroceryItem(
          name: item['nom'] ?? item['name'] ?? 'Article inconnu',
          category: item['categorie'] ?? item['category'] ?? 'Autres',
          quantity: item['quantite'] ?? item['quantity'] ?? '',
          isChecked: false,
        );
      }).toList() ?? [];

      final groceryList = GroceryListData(
        id: listId,
        title: title,
        timestamp: DateTime.now().toIso8601String(),
        items: items,
        tips: tips,
        dietLabel: dietLabel?.toString(),
      );

      _parsedLists[listId] = groceryList;
      return groceryList;

    } catch (e) {
      debugPrint("Erreur parsing: $e");
      // Retourne une liste d'erreur propre au lieu de planter
      return GroceryListData(
        id: listId, 
        title: "Erreur de lecture de la liste", 
        timestamp: DateTime.now().toIso8601String(), 
        items: []
      );
    }
  }

  Future<GroceryListData?> _loadSavedListState(String listId) async {
    final prefs = await SharedPreferences.getInstance();
    final savedJson = prefs.getString('grocery_list_state_$listId');
    if (savedJson != null) {
      return GroceryListData.fromJson(jsonDecode(savedJson));
    }
    return null;
  }

  Future<void> _saveListState(GroceryListData groceryData) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('grocery_list_state_${groceryData.id}', jsonEncode(groceryData.toJson()));
    _parsedLists[groceryData.id] = groceryData;
  }

  /// Charge l'état d'expansion des catégories pour une liste
  Future<void> _loadExpandedCategories(String listId) async {
    if (_expandedCategoriesByList.containsKey(listId)) {
      return; // Déjà chargé
    }
    
    final prefs = await SharedPreferences.getInstance();
    final expandedJson = prefs.getString('grocery_expanded_categories_$listId');
    
    if (expandedJson != null) {
      try {
        final Map<String, dynamic> savedState = json.decode(expandedJson);
        _expandedCategoriesByList[listId] = {};
        savedState.forEach((key, value) {
          _expandedCategoriesByList[listId]![key] = value as bool;
        });
      } catch (e) {
        debugPrint('Erreur chargement état expansion liste: $e');
      }
    } else {
      // Initialiser toutes les catégories comme ouvertes par défaut
      _expandedCategoriesByList[listId] = {};
    }
  }

  /// Sauvegarde l'état d'expansion des catégories pour une liste
  Future<void> _saveExpandedCategories(String listId) async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final expandedState = _expandedCategoriesByList[listId] ?? {};
      final expandedJson = json.encode(expandedState);
      await prefs.setString('grocery_expanded_categories_$listId', expandedJson);
    } catch (e) {
      debugPrint('Erreur sauvegarde état expansion liste: $e');
    }
  }

  void _showListDialog(String listContent) {
    final listId = listContent.hashCode.toString();
    
    _loadSavedListState(listId).then((savedState) {
      GroceryListData groceryData;
      if (savedState != null) {
        groceryData = savedState;
      } else {
        groceryData = _parseGroceryList(listContent, listId);
      }
      
      if (!mounted) return;
      _showInteractiveListDialog(groceryData);
    });
  }

  // ═══════════════════════════════════════════════════════════════
  // DIALOGUE INTERACTIF (VERSION PIMPÉE & COLORÉE)
  // ═══════════════════════════════════════════════════════════════

  void _showInteractiveListDialog(GroceryListData groceryData) {
    final isFrench = AppLocalizations.instance.isFrench;
    final isMobile = MediaQuery.of(context).size.width < 600;

    // Charger l'état d'expansion des catégories pour cette liste
    _loadExpandedCategories(groceryData.id);

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          
          // 1. ON GROUPE AVEC TES NOMS DE CATÉGORIES "PROPRES"
          // On utilise la fonction _normaliserCategorie qu'on a faite tantôt
    final itemsByCategory = <String, List<GroceryItem>>{};
          
    for (var item in groceryData.items) {
            // On nettoie le nom de la catégorie pour l'affichage
            String categoryName = _normaliserCategorie(item.category); 
            
            if (!itemsByCategory.containsKey(categoryName)) {
              itemsByCategory[categoryName] = [];
            }
            itemsByCategory[categoryName]!.add(item);
          }

          final checkedCount = groceryData.items.where((item) => item.isChecked).length;
          final totalCount = groceryData.items.length;
          final progress = totalCount > 0 ? checkedCount / totalCount : 0.0;

          final colorScheme = Theme.of(context).colorScheme;
          Widget content = Column(
            children: [
              // --- EN-TÊTE DU HAUT (Le titre général) ---
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: colorScheme.outline,
                      width: 2,
                    ),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            groceryData.title.toUpperCase(),
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                              color: colorScheme.onSurface,
                              letterSpacing: 1.5,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: Text(
                            'FERMER',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onSurface,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (groceryData.dietLabel != null &&
                        groceryData.dietLabel!.trim().isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        'DIÈTE : ${groceryData.dietLabel}'.toUpperCase(),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurfaceVariant,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    // Barre de progression
                    Container(
                      height: 4,
                      decoration: BoxDecoration(
                        color: colorScheme.outline.withOpacity(0.6),
                      ),
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: progress,
                        child: Container(
                          color: colorScheme.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "$checkedCount / $totalCount ARTICLES".toUpperCase(),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurfaceVariant,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),

              // --- LISTE DES ARTICLES PAR CATÉGORIE ---
              Expanded(
                child: Container(
                  color: colorScheme.surface,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      ...itemsByCategory.entries.map((entry) {
                        final category = entry.key;
                        final items = entry.value;

                        return Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: colorScheme.outline,
                              width: 1,
                            ),
                          ),
                          child: Column(
                            children: [
                              // EN-TÊTE DE CATÉGORIE (CLIQUABLE POUR EXPANSION)
                              InkWell(
                                onTap: () {
                                  setDialogState(() {
                                    final currentState = _expandedCategoriesByList[groceryData.id] ?? {};
                                    currentState[category] = !(currentState[category] ?? true);
                                    _expandedCategoriesByList[groceryData.id] = currentState;
                                    _saveExpandedCategories(groceryData.id);
                                  });
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                  decoration: BoxDecoration(
                                    border: Border(
                                      bottom: BorderSide(
                                        color: colorScheme.outline,
                                        width: 1,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          category.toUpperCase(),
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: colorScheme.onSurface,
                                            letterSpacing: 1.2,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        "${items.length}",
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: colorScheme.onSurfaceVariant,
                                          letterSpacing: 0.8,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Icon(
                                        (_expandedCategoriesByList[groceryData.id]?[category] ?? true)
                                            ? Icons.keyboard_arrow_up
                                            : Icons.keyboard_arrow_down,
                                        color: colorScheme.onSurface,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              
                              // LISTE DES ITEMS (AFFICHÉE SEULEMENT SI EXPANDÉE)
                              if (_expandedCategoriesByList[groceryData.id]?[category] ?? true)
                                Column(
                                  children: items.map((item) {
                              return Column(
                                children: [
                                      CheckboxListTile(
                                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                                        value: item.isChecked,
                                        activeColor: colorScheme.primary,
                                        checkColor: colorScheme.onPrimary,
                                      title: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.name,
                                            style: TextStyle(
                                              fontSize: 16,
                                              decoration: item.isChecked ? TextDecoration.lineThrough : null,
                                              color: item.isChecked
                                                  ? colorScheme.onSurfaceVariant
                                                  : colorScheme.onSurface,
                                              fontWeight: item.isChecked ? FontWeight.normal : FontWeight.w500,
                                            ),
                                          ),
                                          if (item.quantity.isNotEmpty)
                                            Padding(
                                              padding: const EdgeInsets.only(top: 4),
                                              child: Text(
                                                item.quantity,
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  color: item.isChecked
                                                      ? colorScheme.onSurfaceVariant
                                                      : colorScheme.primary,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                        controlAffinity: ListTileControlAffinity.leading,
                                        onChanged: (bool? val) {
                                        setDialogState(() {
                                            item.isChecked = val ?? false;
                                          _saveListState(groceryData);
                                        });
                                      },
                                      ),
                                      // Petit séparateur subtil entre les items (sauf le dernier)
                                      if (item != items.last)
                                        Divider(
                                          height: 1,
                                          indent: 50,
                                          endIndent: 20,
                                          color: colorScheme.outline,
                                        ),
                                ],
                              );
                            }).toList(),
                              ),
                              const SizedBox(height: 6), // Petit espace en bas de la carte
                            ],
                          ),
                        );
                      }),
                      const SizedBox(height: 80), // Espace pour pas que le bouton cache la fin
                                  ],
                                ),
                              ),
                        ),
              
              // --- BARRE D'ACTION DU BAS ---
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colorScheme.surface,
                  border: Border(
                    top: BorderSide(
                      color: colorScheme.outline,
                      width: 2,
                    ),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Ligne avec boutons Sélectionner tout et Partager
                    Row(
                      children: [
                        Expanded(
                          child: TextButton(
                            onPressed: () {
                              setDialogState(() {
                                final allChecked = checkedCount == totalCount;
                                for (var item in groceryData.items) {
                                  item.isChecked = !allChecked;
                                }
                                _saveListState(groceryData);
                              });
                            },
                            style: TextButton.styleFrom(
                              side: BorderSide(color: colorScheme.outline, width: 1),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: const RoundedRectangleBorder(),
                            ),
                            child: Text(
                              (isFrench 
                                ? (checkedCount == totalCount ? "TOUT DÉSÉLECTIONNER" : "SÉLECTIONNER TOUT")
                                : (checkedCount == totalCount ? "DESELECT ALL" : "SELECT ALL")).toUpperCase(),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: colorScheme.onSurface,
                                letterSpacing: 1.0,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        TextButton(
                          onPressed: () => _shareShoppingList(groceryData),
                          style: TextButton.styleFrom(
                            side: BorderSide(color: colorScheme.outline, width: 1),
                            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                            shape: const RoundedRectangleBorder(),
                          ),
                          child: Text(
                            'PARTAGER',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onSurface,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // Bouton principal Ajouter à l'inventaire
                    SizedBox(
                      width: double.infinity,
                      child: TextButton(
                        onPressed: () {
                          _addCheckedItemsToInventory(groceryData);
                        },
                        style: TextButton.styleFrom(
                          side: BorderSide(
                            color: colorScheme.onSurface,
                            width: 2,
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: const RoundedRectangleBorder(),
                        ),
                        child: Text(
                          (isFrench 
                            ? (groceryData.items.any((i) => i.isChecked)
                                ? "AJOUTER (${groceryData.items.where((i) => i.isChecked).length}) À L'INVENTAIRE"
                                : "AJOUTER TOUT À L'INVENTAIRE")
                            : (groceryData.items.any((i) => i.isChecked)
                                ? "ADD TO INVENTORY"
                                : "ADD ALL TO INVENTORY")).toUpperCase(),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );

          if (isMobile) {
            return Dialog.fullscreen(child: content);
          } else {
            return Dialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              clipBehavior: Clip.hardEdge,
              child: SizedBox(width: 500, height: 800, child: content),
            );
          }
        },
              ),
            );
          }
          
  Future<void> _shareShoppingList(GroceryListData groceryData) async {
    final itemsText = groceryData.items
        .map((item) =>
            "• ${item.name}${item.quantity.isNotEmpty ? ' — ${item.quantity}' : ''}${item.category.isNotEmpty ? ' — ${item.category}' : ''}")
        .join('\n');
    final dietLine = (groceryData.dietLabel != null &&
            groceryData.dietLabel!.trim().isNotEmpty)
        ? "DIÈTE : ${groceryData.dietLabel!.toUpperCase()}"
        : '';
    final header = groceryData.title.toUpperCase();
    final text = [
      header,
      if (dietLine.isNotEmpty) dietLine,
      '----------------------------------------',
      itemsText.isNotEmpty ? itemsText : 'AUCUN ARTICLE.',
    ].join('\n\n');
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Liste copiée dans le presse-papiers.'),
          duration: Duration(seconds: 2),
        ),
      );
    }
    await Share.share(text, subject: groceryData.title);
  }

  // ═══════════════════════════════════════════════════════════════
  // LOGIQUE DE DISPATCH & NETTOYAGE (VERSION 2.0)
  // ═══════════════════════════════════════════════════════════════

  // 1. Cette fonction normalise les noms de catégories selon le nouveau système
  String _normaliserCategorie(String rawCategory) {
    String cat = rawCategory.toLowerCase();

    // Viandes & Poissons
    if (cat.contains('viande') || cat.contains('poulet') || cat.contains('bœuf') || 
        cat.contains('boeuf') || cat.contains('porc') || cat.contains('charcuterie') || 
        cat.contains('poisson') || cat.contains('saumon') || cat.contains('truite') ||
        cat.contains('crevette') || cat.contains('fruits de mer')) {
      return 'Viandes & Poissons';
    }
    // Produits Laitiers & Oeufs
    else if (cat.contains('lait') || cat.contains('fromage') || cat.contains('beurre') || 
             cat.contains('yogourt') || cat.contains('yaourt') || cat.contains('crème') ||
             cat.contains('œuf') || cat.contains('oeuf')) {
      return 'Produits Laitiers & Oeufs';
    }
    // Fruits & Légumes
    else if (cat.contains('fruit') || cat.contains('pomme') || cat.contains('banane') || 
             cat.contains('agrume') || cat.contains('baie') || cat.contains('légume') ||
             cat.contains('legume') || cat.contains('salade') || cat.contains('oignon') || 
             cat.contains('patate') || cat.contains('carotte') || cat.contains('tomate')) {
      return 'Fruits & Légumes';
    }
    // Boulangerie
    else if (cat.contains('pain') || cat.contains('bagel') || cat.contains('croissant') ||
             cat.contains('brioche')) {
      return 'Boulangerie';
    }
    // Condiments & Épices (le nom reste le même, mais le lieu de stockage change)
    else if (cat.contains('sauce') || cat.contains('condiment') || cat.contains('ketchup') || 
             cat.contains('mayo') || cat.contains('mayonnaise') || cat.contains('moutarde') || 
             cat.contains('vinaigrette') || cat.contains('relish') || cat.contains('pesto') ||
             cat.contains('épice') || cat.contains('epice') || cat.contains('sel') || 
             cat.contains('poivre') || cat.contains('huile') || cat.contains('vinaigre')) {
      return 'Condiments & Épices';
    }
    
    // Si ça ne rentre pas dans les catégories précises, retourner "Divers"
    return 'Divers';
  }

  /// Vérifie si un item est une épice (pour séparation stricte)
  /// Utilise la même logique que base_storage_page.dart
  bool _isSpice(String itemName) {
    final name = itemName.toLowerCase();
    final spiceKeywords = [
      'sel', 'poivre', 'cannelle', 'paprika', 'curcuma', 'cumin', 'gingembre',
      'muscade', 'girofle', 'cardamome', 'anis', 'fenouil', 'safran',
      'vanille', 'thym', 'romarin', 'origan', 'basilic', 'persil', 'laurier',
      'sauge', 'menthe', 'estragon', 'cerfeuil', 'aneth', 'ciboulette',
      'herbe', 'épice', 'epice', 'piment', 'harissa', 'curry', 'garam masala',
      'ras el hanout', 'quatre épices', 'cinq épices', 'herbes de provence',
      'piment de cayenne', 'pimenton', 'sumac', 'zaatar', 'baharat'
    ];
    return spiceKeywords.any((keyword) => name.contains(keyword));
  }

  // Parse la quantité de la liste d'épicerie pour extraire le nombre et l'unité
  // Exemples: "2 kg" -> {quantity: 2.0, unit: "kg"}, "1.5 L" -> {quantity: 1.5, unit: "L"}
  Map<String, dynamic> _parseQuantity(String quantityString) {
    if (quantityString.isEmpty) {
      return {'quantity': 1.0, 'unit': 'pièce(s)'};
    }

    // Nettoyer la chaîne
    String cleaned = quantityString.trim();
    
    // Patterns pour extraire le nombre et l'unité
    // Exemples: "2 kg", "1.5 kg", "500g", "2 L", "1 paquet (500g)"
    final numberPattern = RegExp(r'(\d+\.?\d*)');
    final unitPattern = RegExp(r'(kg|g|L|ml|cl|dl|oz|lb|paquet|pièce|unité|tasse|cuillère|cuillères)', caseSensitive: false);
    
    // Extraire le nombre
    final numberMatch = numberPattern.firstMatch(cleaned);
    double quantity = 1.0;
    if (numberMatch != null) {
      quantity = double.tryParse(numberMatch.group(1) ?? '1') ?? 1.0;
    }
    
    // Extraire l'unité
    String unit = 'pièce(s)';
    final unitMatch = unitPattern.firstMatch(cleaned);
    if (unitMatch != null) {
      unit = unitMatch.group(1)?.toLowerCase() ?? 'pièce(s)';
      
      // Normaliser certaines unités
      if (unit == 'paquet' || unit == 'pièce' || unit == 'unité') {
        unit = 'pièce(s)';
      } else if (unit == 'cuillère' || unit == 'cuillères') {
        unit = 'cuillère(s)';
      } else if (unit == 'tasse') {
        unit = 'tasse(s)';
      }
    } else {
      // Si pas d'unité trouvée mais un nombre, vérifier s'il y a du texte après
      // qui pourrait être une unité non reconnue
      if (numberMatch != null) {
        final afterNumber = cleaned.substring(numberMatch.end).trim();
        if (afterNumber.isNotEmpty && afterNumber.length < 20) {
          // Prendre le premier mot comme unité
          final words = afterNumber.split(RegExp(r'[\s\(\)]+'));
          if (words.isNotEmpty && words[0].isNotEmpty) {
            unit = words[0].toLowerCase();
          }
        }
      }
    }
    
    return {'quantity': quantity, 'unit': unit};
  }

  // 2. Détermine le lieu de stockage selon la catégorie et le nom de l'ingrédient
  // LOGIQUE SPÉCIALE : Condiments & Épices séparés selon le type
  // PRIORITÉ ABSOLUE : Les épices vont TOUJOURS à ingredients_epices
  List<String> _getStorageInfo(String category, String ingredientName) {
    final cat = category.toLowerCase();
    final name = ingredientName.toLowerCase();
    
    // ═══════════════════════════════════════════════════════════════
    // PRIORITÉ 1 : GESTION DES ÉPICES (Séparation stricte)
    // ═══════════════════════════════════════════════════════════════
    // Si c'est une épice, FORCER vers ingredients_epices (page séparée)
    if (_isSpice(ingredientName)) {
      return ['ingredients_epices', 'Épices'];
    }
    
    // Fruits & Légumes → Frigo
    if (cat.contains('fruits') && cat.contains('légumes')) {
      return ['ingredients_frigo', 'Frigo'];
    }
    
    // Viandes & Poissons → Frigo
    if (cat.contains('viandes') && cat.contains('poissons')) {
      return ['ingredients_frigo', 'Frigo'];
    }
    
    // Produits Laitiers & Oeufs → Frigo
    if (cat.contains('laitiers') || cat.contains('oeuf')) {
      return ['ingredients_frigo', 'Frigo'];
    }
    
    // Boulangerie → Garde-Manger (ou Frigo si frais, mais par défaut Garde-Manger)
    if (cat.contains('boulangerie')) {
      return ['ingredients_gardemanger', 'Garde-manger'];
    }
    
    // LOGIQUE SPÉCIALE : Condiments (NON-ÉPICES)
    if (cat.contains('condiments') && cat.contains('épices')) {
      // Condiments frais (Frigo) : mayonnaise, ketchup, moutarde, relish
      if (name.contains('mayonnaise') || name.contains('mayo') || 
          name.contains('ketchup') || name.contains('moutarde') || 
          name.contains('relish') || name.contains('pesto') || 
          name.contains('tapenade') || name.contains('vinaigrette')) {
        return ['ingredients_frigo', 'Frigo'];
      }
      // Liquides stables (Garde-Manger) : huile, vinaigre (mais PAS les épices)
      if (name.contains('huile') || name.contains('vinaigre')) {
        return ['ingredients_gardemanger', 'Garde-manger'];
      }
      // Par défaut, si c'est un condiment non identifié, aller au Garde-Manger
      return ['ingredients_gardemanger', 'Garde-manger'];
    }
    
    // Congélo
    if (cat.contains('surgelé') || cat.contains('glace') || cat.contains('congelé')) {
      return ['ingredients_congelateur', 'Congélateur'];
    }
    
    // Tout le reste dans le garde-manger
    return ['ingredients_gardemanger', 'Garde-manger'];
  }

  Future<void> _addCheckedItemsToInventory(GroceryListData groceryData) async {
    final isFrench = AppLocalizations.instance.isFrench;
    final checkedItems = groceryData.items.where((item) => item.isChecked).toList();
    final itemsToAdd = checkedItems.isEmpty ? groceryData.items : checkedItems;

    if (itemsToAdd.isEmpty) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Map < Clé_SharedPreferences, Liste_items_à_ajouter >
      Map<String, List<GroceryItem>> dispatchMap = {};

      for (var item in itemsToAdd) {
        final storageKey =
            CategoryManager.detectStorageKeyForIngredient(item.name);

        if (!dispatchMap.containsKey(storageKey)) {
          dispatchMap[storageKey] = [];
        }
        dispatchMap[storageKey]!.add(item);
      }

      // Traitement par destination (Frigo, Garde-manger...)
      for (var entry in dispatchMap.entries) {
        final key = entry.key; 
        final itemsToAdd = entry.value; 

        final currentInventoryList = prefs.getStringList(key) ?? [];
        
        for (var item in itemsToAdd) {
          final storageInfo = _getStorageInfo(item.category, item.name);
          final locationName = storageInfo[1];

          // Détecter la catégorie technique réelle pour ce storageKey
          final categoryPropre =
              await CategoryManager.detectCategory(item.name, key);

          // Parser la quantité de la liste d'épicerie pour extraire le nombre et l'unité
          final parsedQuantity = _parseQuantity(item.quantity);
          final quantity = parsedQuantity['quantity'] as double;
          final unit = parsedQuantity['unit'] as String;

          final ingredientData = {
            'name': item.name,
            'quantity': quantity, 
            'unit': unit,
            'purchaseDate': DateTime.now().toIso8601String(),
            'category': categoryPropre, // <--- On utilise le nom standardisé
            'location': locationName,  
          };
          final ingredientJson = jsonEncode(ingredientData);

          // Vérif doublon (pour pas avoir 2 fois le même lait)
          bool exists = false;
          for (var existing in currentInventoryList) {
            try {
              final existingJson = jsonDecode(existing) as Map<String, dynamic>;
              if (existingJson['name']?.toString().toLowerCase() == item.name.toLowerCase()) {
                exists = true;
                break;
              }
            } catch (e) { /* on s'en fouterait presque */ }
          }

          if (!exists) {
            currentInventoryList.add(ingredientJson);
            await _firestoreService.addIngredient('user_test_1', {
              ...ingredientData,
              'storageKey': key,
            });
          }
        }

        await prefs.setStringList(key, currentInventoryList);
      }

      if (mounted) {
        Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(isFrench 
                ? '${itemsToAdd.length} items classés et rangés!'
                : 'Items sorted and saved!'),
                      backgroundColor: AppTheme.chicAccent, // Brun (remplace vert)
          ),
        );
      }
    } catch (e) {
      debugPrint("Erreur ajout inventaire: $e");
    }
  }

  // --- UI PRINCIPAL ---

  @override
  Widget build(BuildContext context) {
    final isFrench = AppLocalizations.instance.isFrench;
    final colorScheme = Theme.of(context).colorScheme;

    return PageGuideWidget(
      pageType: PageGuideType.shoppingList,
      child: Scaffold(
      backgroundColor: colorScheme.background,
      appBar: AppBar(
        title: const Text('LISTE ÉPICERIES'),
        elevation: 0,
        automaticallyImplyLeading: false,
      ),
      body: Column(
        children: [
            // Bloc Préférences
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border.all(
                color: colorScheme.outline,
                width: 1,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (isFrench ? 'PRÉFÉRENCES ALIMENTAIRES' : 'DIETARY PREFERENCES').toUpperCase(),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        (isFrench ? 'LES LISTES RESPECTENT VOS RÉGIMES.' : 'LISTS RESPECT YOUR DIETS.').toUpperCase(),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurfaceVariant,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const FoodPreferencesPage(initialTabIndex: 3)),
                    );
                  },
                  child: Text(
                    (isFrench ? 'MODIFIER' : 'EDIT').toUpperCase(),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: _isGenerating ? null : () async {
                  // 1. On ouvre le dialogue de configuration pour la liste d'épicerie
                  final result = await showDialog<Map<String, dynamic>>(
                    context: context,
                    builder: (context) => GroceryListConfigDialog(),
                  );

                  if (result == null || !context.mounted) return; // Si on annule

                  // 2. On génère la liste d'épicerie avec les paramètres
                  await _generateGroceryList(
                    numberOfPeople: result['numberOfPeople'] as int,
                    numberOfDays: result['numberOfDays'] as int,
                    selectedMeals: result['selectedMeals'] as List<String>,
                    adultPortions: result['adultPortions'] as bool,
                    simpleMode: result['simpleMode'] as bool? ?? false,
                  );
                },
                style: TextButton.styleFrom(
                  side: BorderSide(
                    color: _isGenerating
                        ? colorScheme.outline.withOpacity(0.6)
                        : colorScheme.outline,
                    width: 2,
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: const RoundedRectangleBorder(),
                ),
                child: _isGenerating
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: colorScheme.onSurface,
                        ),
                      )
                    : Text(
                        (isFrench ? 'GÉNÉRER UNE NOUVELLE LISTE' : 'GENERATE NEW LIST').toUpperCase(),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: _isGenerating
                              ? colorScheme.onSurfaceVariant
                              : colorScheme.onSurface,
                          letterSpacing: 1.0,
                        ),
                      ),
              ),
            ),
          ),
            
            const SizedBox(height: 16),

            // Liste des items sauvegardés
          Expanded(
            child: _savedLists.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          (isFrench ? 'AUCUNE LISTE SAUVEGARDÉE' : 'NO SAVED LISTS').toUpperCase(),
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _savedLists.length,
                    itemBuilder: (context, index) {
                      final listContent = _savedLists[index];
                      final listId = listContent.hashCode.toString();
                      
                      // ON PARSE IMMÉDIATEMENT POUR AVOIR LE TITRE
                      final previewData = _parseGroceryList(listContent, listId);
                      
                      return FutureBuilder<GroceryListData?>(
                        future: _loadSavedListState(listId),
                        builder: (context, snapshot) {
                          final data = snapshot.data ?? previewData;
                          final checkedCount = data.items.where((i) => i.isChecked).length;
                          final totalCount = data.items.length;

                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: colorScheme.outline,
                                width: 1,
                              ),
                            ),
                            child: InkWell(
                              onTap: () => _showListDialog(listContent),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            data.title.toUpperCase(),
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w900,
                                              color: colorScheme.onSurface,
                                              letterSpacing: 0.8,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        TextButton(
                                          onPressed: () async {
                                            final prefs = await SharedPreferences.getInstance();
                                            await prefs.remove('grocery_list_state_$listId');
                                            setState(() {
                                              _savedLists.removeAt(index);
                                            });
                                            await prefs.setStringList('grocery_lists', _savedLists);
                                          },
                                          child: Text(
                                            'SUPPRIMER',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                              color: colorScheme.onSurface,
                                              letterSpacing: 1.0,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Container(
                                      height: 4,
                                      decoration: BoxDecoration(
                                        color: colorScheme.outline.withOpacity(0.6),
                                      ),
                                      child: FractionallySizedBox(
                                        alignment: Alignment.centerLeft,
                                        widthFactor: totalCount > 0 ? checkedCount / totalCount : 0,
                                        child: Container(
                                          color: colorScheme.primary,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      "$checkedCount / $totalCount ARTICLES".toUpperCase(),
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: colorScheme.onSurfaceVariant,
                                        letterSpacing: 0.8,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// DIALOGUE DE CONFIGURATION POUR LA LISTE D'ÉPICERIE
// -----------------------------------------------------------------------------

class GroceryListConfigDialog extends StatefulWidget {
  @override
  State<GroceryListConfigDialog> createState() => _GroceryListConfigDialogState();
}

class _GroceryListConfigDialogState extends State<GroceryListConfigDialog> {
  int _numberOfPeople = 2;
  int _numberOfDays = 7;
  bool _adultPortions = true;
  bool _useSimpleList = false;
  Map<String, bool> _selectedMeals = {
    'dejeuner': true,
    'diner': true,
    'souper': true,
    'collation': false,
  };

  @override
  void initState() {
    super.initState();
    _loadSavedSettings();
  }

  Future<void> _loadSavedSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _numberOfPeople = prefs.getInt('grocery_persons_count') ?? 2;
      _numberOfDays = prefs.getInt('grocery_days_count') ?? 7;
      _adultPortions = prefs.getBool('grocery_adult_portions') ?? true;
      _useSimpleList = prefs.getBool('grocery_simple_mode') ?? false;
      
      final savedMeals = prefs.getStringList('grocery_selected_meals') ?? [];
      if (savedMeals.isNotEmpty) {
        _selectedMeals = {
          'dejeuner': savedMeals.contains('dejeuner'),
          'diner': savedMeals.contains('diner'),
          'souper': savedMeals.contains('souper'),
          'collation': savedMeals.contains('collation'),
        };
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isFrench = AppLocalizations.instance.isFrench;
    
    final colorScheme = Theme.of(context).colorScheme;
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        padding: const EdgeInsets.all(20),
        color: colorScheme.surface,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.shopping_cart, color: AppTheme.primary, size: 28),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    isFrench ? "Configuration de la liste" : "List Configuration",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    )
                  )
                ),
                IconButton(
                  icon: Icon(Icons.close, color: AppTheme.textPrimary),
                  onPressed: () => Navigator.pop(context),
                )
              ],
            ),
            const Divider(),
            
            // 1. Personnes
            const SizedBox(height: 10),
            Text(isFrench ? "Nombre de personnes" : "Number of people",
                style: TextStyle(fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  icon: Icon(Icons.remove_circle_outline, color: AppTheme.primary),
                  onPressed: _numberOfPeople > 1 ? () => setState(() => _numberOfPeople--) : null,
                ),
                Text("$_numberOfPeople", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.primary)),
                IconButton(
                  icon: Icon(Icons.add_circle_outline, color: AppTheme.primary),
                  onPressed: _numberOfPeople < 12 ? () => setState(() => _numberOfPeople++) : null,
                ),
              ],
            ),

            // 2. Jours
            const SizedBox(height: 10),
            Text(
              isFrench
                  ? "Durée: $_numberOfDays jour(s)"
                  : "Duration: $_numberOfDays day(s)",
              style: TextStyle(fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
            ),
            Slider(
              value: _numberOfDays.toDouble(),
              min: 1,
              max: 14,
              divisions: 13,
              activeColor: AppTheme.primary,
              label: isFrench ? "$_numberOfDays jours" : "$_numberOfDays days",
              onChanged: (val) => setState(() => _numberOfDays = val.round()),
            ),

            // 3. Repas
            Text(isFrench ? "Repas à inclure" : "Meals to include",
                style: TextStyle(fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
            CheckboxListTile(
              title: Text(isFrench ? "Déjeuner" : "Breakfast", style: TextStyle(color: AppTheme.textPrimary)),
              value: _selectedMeals['dejeuner'],
              activeColor: AppTheme.primary,
              onChanged: (v) => setState(() => _selectedMeals['dejeuner'] = v!),
            ),
            CheckboxListTile(
              title: Text(isFrench ? "Dîner (Lunch)" : "Lunch", style: TextStyle(color: AppTheme.textPrimary)),
              value: _selectedMeals['diner'],
              activeColor: AppTheme.primary,
              onChanged: (v) => setState(() => _selectedMeals['diner'] = v!),
            ),
            CheckboxListTile(
              title: Text(isFrench ? "Souper" : "Dinner", style: TextStyle(color: AppTheme.textPrimary)),
              value: _selectedMeals['souper'],
              activeColor: AppTheme.primary,
              onChanged: (v) => setState(() => _selectedMeals['souper'] = v!),
            ),
            CheckboxListTile(
              title: Text(isFrench ? "Collation" : "Snack", style: TextStyle(color: AppTheme.textPrimary)),
              value: _selectedMeals['collation'],
              activeColor: AppTheme.primary,
              onChanged: (v) => setState(() => _selectedMeals['collation'] = v!),
            ),

            // 4. Portions adultes
            const SizedBox(height: 10),
            CheckboxListTile(
              title: Text(isFrench ? "Portions pour adultes" : "Adult portions", style: TextStyle(color: AppTheme.textPrimary)),
              subtitle: Text(
                isFrench ? "Quantités adaptées aux portions adultes" : "Quantities adjusted for adult portions",
                style: TextStyle(color: AppTheme.textSecondary),
              ),
              value: _adultPortions,
              activeColor: AppTheme.primary,
              onChanged: (v) => setState(() => _adultPortions = v!),
            ),

            CheckboxListTile(
              title: Text(
                isFrench
                    ? "Liste simplifiée (Budget/Espace)"
                    : "Simple list (Budget/Space)",
                style: TextStyle(color: AppTheme.textPrimary),
              ),
              subtitle: Text(
                isFrench
                    ? "Limite la liste à ~8-10 articles essentiels"
                    : "Limits the list to ~8-10 essential items",
                style: TextStyle(color: AppTheme.textSecondary),
              ),
              value: _useSimpleList,
              activeColor: AppTheme.primary,
              onChanged: (v) => setState(() => _useSimpleList = v!),
            ),

            const SizedBox(height: 15),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Theme.of(context).colorScheme.onPrimary,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onPressed: () {
                  // Validation simple
                  if (!_selectedMeals.values.contains(true)) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(isFrench ? "Sélectionnez au moins un repas!" : "Select at least one meal!"))
                    );
                    return;
                  }
                  
                  final selectedList = _selectedMeals.entries
                      .where((e) => e.value)
                      .map((e) => e.key)
                      .toList();

                  // Sauvegarder les paramètres
                  _saveSettings(selectedList);

                  Navigator.pop(context, {
                    'numberOfPeople': _numberOfPeople,
                    'numberOfDays': _numberOfDays,
                    'selectedMeals': selectedList,
                    'adultPortions': _adultPortions,
                    'simpleMode': _useSimpleList,
                  });
                },
                child: Text(isFrench ? "GÉNÉRER LA LISTE" : "GENERATE LIST"),
              ),
            )
          ],
        ),
      ),
    );
  }

  Future<void> _saveSettings(List<String> selectedMeals) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('grocery_persons_count', _numberOfPeople);
    await prefs.setInt('grocery_days_count', _numberOfDays);
    await prefs.setBool('grocery_adult_portions', _adultPortions);
    await prefs.setBool('grocery_simple_mode', _useSimpleList);
    await prefs.setStringList('grocery_selected_meals', selectedMeals);
  }
}

// -----------------------------------------------------------------------------
// DIALOGUE DE CONFIGURATION POUR LA GÉNÉRATION DE RECETTES
// -----------------------------------------------------------------------------

class RecipeGenerationConfigDialog extends StatefulWidget {
  @override
  State<RecipeGenerationConfigDialog> createState() => _RecipeGenerationConfigDialogState();
}

class _RecipeGenerationConfigDialogState extends State<RecipeGenerationConfigDialog> {
  int _numberOfPeople = 2;
  int _numberOfDays = 1;
  Map<String, bool> _selectedMeals = {
    'dejeuner': false,
    'diner': false,
    'souper': true, // Souper coché par défaut, souvent pratique
  };

  @override
  void initState() {
    super.initState();
    _loadSavedSettings();
  }

  Future<void> _loadSavedSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _numberOfPeople = prefs.getInt('recipe_persons_count') ?? 2;
      _numberOfDays = prefs.getInt('recipe_days_count') ?? 1;
      
      final savedMeals = prefs.getStringList('selected_meals') ?? [];
      if (savedMeals.isNotEmpty) {
        _selectedMeals = {
          'dejeuner': savedMeals.contains('dejeuner'),
          'diner': savedMeals.contains('diner'),
          'souper': savedMeals.contains('souper'),
        };
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // Note: Assure-toi d'avoir importé 'package:flutter/material.dart'
    // et tes fichiers de thème si tu utilises AppTheme
    final colorScheme = Theme.of(context).colorScheme;
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.settings_suggest, color: colorScheme.primary, size: 28),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    "Configuration du menu",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                )
              ],
            ),
            Divider(color: colorScheme.outline),
            
            // 1. Personnes
            const SizedBox(height: 10),
            Text(
              "Nombre de personnes",
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurface,
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: _numberOfPeople > 1 ? () => setState(() => _numberOfPeople--) : null,
                ),
                Text(
                  "$_numberOfPeople",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.primary,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: _numberOfPeople < 12 ? () => setState(() => _numberOfPeople++) : null,
                ),
              ],
            ),

            // 2. Jours
            const SizedBox(height: 10),
            Text(
              "Durée: $_numberOfDays jour(s)",
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurface,
              ),
            ),
            Slider(
              value: _numberOfDays.toDouble(),
              min: 1,
              max: 7,
              divisions: 6,
              activeColor: colorScheme.primary,
              inactiveColor: colorScheme.outline,
              label: "$_numberOfDays jours",
              onChanged: (val) => setState(() => _numberOfDays = val.round()),
            ),

            // 3. Repas
            Text(
              "Repas à inclure",
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            CheckboxListTile(
              title: Text(
                "Déjeuner",
                style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
              ),
              value: _selectedMeals['dejeuner'],
              activeColor: Theme.of(context).colorScheme.primary,
              onChanged: (v) => setState(() => _selectedMeals['dejeuner'] = v!),
            ),
            CheckboxListTile(
              title: Text(
                "Dîner (Lunch)",
                style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
              ),
              value: _selectedMeals['diner'],
              activeColor: Theme.of(context).colorScheme.primary,
              onChanged: (v) => setState(() => _selectedMeals['diner'] = v!),
            ),
            CheckboxListTile(
              title: Text(
                "Souper",
                style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
              ),
              value: _selectedMeals['souper'],
              activeColor: Theme.of(context).colorScheme.primary,
              onChanged: (v) => setState(() => _selectedMeals['souper'] = v!),
            ),

            const SizedBox(height: 15),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Theme.of(context).colorScheme.onPrimary,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onPressed: () {
                  // Validation simple
                  if (!_selectedMeals.values.contains(true)) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Sélectionnez au moins un repas!"))
                    );
                    return;
                  }
                  
                  final selectedList = _selectedMeals.entries
                      .where((e) => e.value)
                      .map((e) => e.key)
                      .toList();

                  Navigator.pop(context, {
                    'numberOfPeople': _numberOfPeople,
                    'numberOfDays': _numberOfDays,
                    'selectedMeals': selectedList,
                  });
                },
                child: const Text("VALIDER ET GÉNÉRER"),
              ),
            )
          ],
        ),
      ),
    );
  }
}
