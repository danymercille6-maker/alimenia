// recettes_enregistrees_page.dart - Version Finale (Corrigée pour le Titre Markdown)
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'generateur_ia.dart'
    show ParsedIngredient, RecipeParser, RecipeData, RecipeInfo, IngredientSection, IngredientItem;
import '../../services/recipe_deduction_service.dart';
import '../guides/page_guide_widget.dart';
import '../../models/nutrition_database.dart';
import '../../models/nutrition_model.dart';
import '../../services/nutrition_service.dart';
import 'package:flutter/services.dart';

// Classe pour stocker les informations de la recette extraites
class RecetteInfo {
  final String titre;
  final String contenu;
  final String calories; // Champ calories

  RecetteInfo({
    required this.titre,
    required this.contenu,
    this.calories = 'Calories : N/A', // Valeur par défaut
  });
}

class RecettesEnregistreesPage extends StatefulWidget {
  const RecettesEnregistreesPage({super.key});

  @override
  State<RecettesEnregistreesPage> createState() =>
      _RecettesEnregistreesPageState();
}

class _RecettesEnregistreesPageState extends State<RecettesEnregistreesPage> {
  List<String> _recettesRaw = [];
  List<RecetteInfo> _recettesDisplay = [];

  @override
  void initState() {
    super.initState();
    _loadRecettes();
  }

  Future<void> _loadRecettes() async {
    final prefs = await SharedPreferences.getInstance();
    List<String> rawRecettes = prefs.getStringList('recettes_enregistrees') ?? [];

    List<RecetteInfo> extractedInfo = rawRecettes.map((recette) {
      return _extractRecipeInfo(recette);
    }).toList();

    setState(() {
      _recettesRaw = rawRecettes;
      _recettesDisplay = extractedInfo;
    });
  }

  Future<void> _saveRecettes() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('recettes_enregistrees', _recettesRaw);
  }

  // MODIFIÉ: Fonction d'extraction Intelligente ciblant le titre Markdown (**)
  RecetteInfo _extractRecipeInfo(String rawContent) {
    final lines = rawContent.split('\n');
    String titre = 'Recette Enregistrée';
    String calories = 'Calories : N/A';
    bool titleFound = false;

    // Phrases d'introduction typiques de l'IA à ignorer
    final List<String> introPhrases = [
      'absolument ! voici une recette',
      'parfait ! voici une recette',
      'voici la recette',
      'excellent choix',
      'voilà une recette',
      'une recette qui respecte',
      'en respectant les règles'
    ];

    for (final line in lines) {
      final trimmedLine = line.trim();
      final lowerLine = trimmedLine.toLowerCase();

      // 1. Chercher le titre (cibler les lignes formatées avec **)
      if (!titleFound && trimmedLine.isNotEmpty) {
        // Option A: Le titre est formaté en **...** (comme "Pâtes au Tofu...")
        if (trimmedLine.startsWith('**') && trimmedLine.endsWith('**') && trimmedLine.length < 100) {
          titre = trimmedLine.replaceAll(RegExp(r'\*\*'), '').trim();
          titleFound = true;
        }
        // Option B: Si pas de ** et c'est le début, vérifier si c'est une introduction
        else if (titre == 'Recette Enregistrée') {
          bool isIntro = introPhrases.any((intro) => lowerLine.startsWith(intro));

          if (!isIntro && trimmedLine.length < 50) {
            // Si la première ligne valide est courte, c'est probablement le titre
            titre = trimmedLine.replaceAll(RegExp(r'^\*+|\*+|#+\s*'), '').trim();
            titleFound = true;
          }
        }
      }

      // 2. Extraction des calories (peut être trouvé avant ou après le titre)
      if (lowerLine.contains('calor') || lowerLine.contains('kcal')) {
        calories = trimmedLine; // Prend toute la ligne
      }

      // Si nous avons un titre fiable et les calories, on peut arrêter
      if (titleFound && calories != 'Calories : N/A') {
        break;
      }
    }

    return RecetteInfo(
      titre: titre,
      contenu: rawContent,
      calories: calories,
    );
  }

  // Boîte de dialogue stylisée pour l'affichage complet de la recette
  void _showRecette(String titre, String contenu, int index) {
    showDialog(
      context: context,
      builder: (context) {
        // IMPORTANT: Un AlertDialog hérite déjà de Directionality via le MaterialApp parent.
        return AlertDialog(
          backgroundColor: Colors.white,
          title: Text(
            titre.toUpperCase(),
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: Colors.black87,
              letterSpacing: 0.5,
            ),
          ),
          content: SingleChildScrollView(
            child: Text(
              contenu,
              style: const TextStyle(
                fontSize: 14,
                color: Colors.black87,
                height: 1.6,
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _cookRecette(index);
              },
              child: const Text(
                "J'AI FAIT CETTE RECETTE",
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                  letterSpacing: 1.0,
                ),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _countRecipeNutritionFromText(contenu, titre);
              },
              child: const Text(
                'COMPTABILISER',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                  letterSpacing: 1.0,
                ),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(
                'FERMER',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.normal,
                  color: Colors.black54,
                  letterSpacing: 1.0,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _deleteRecette(int index) {
    String titre = _recettesDisplay[index].titre;

    setState(() {
      _recettesRaw.removeAt(index);
      _recettesDisplay.removeAt(index);
    });
    _saveRecettes();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Recette "$titre" supprimée !',
            style: TextStyle(color: Theme.of(context).colorScheme.onPrimary),
          ),
          backgroundColor: Theme.of(context).colorScheme.primary,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // NOTE: Le Scaffold est un enfant de MaterialApp dans la structure normale de Flutter,
    // ce qui résout le problème de 'No Directionality widget found'.
    return PageGuideWidget(
      pageType: PageGuideType.savedRecipes,
      child: Scaffold(
      appBar: AppBar(
        title: const Text('MES RECETTES'),
        elevation: 0,
      ),
      backgroundColor: Colors.white,
      body: _recettesDisplay.isEmpty
          ? Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
          children: [
              const Text(
                'AUCUNE RECETTE',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: Colors.black87,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 16),
              const Divider(
                thickness: 2,
                color: Colors.black87,
                height: 1,
            ),
              const SizedBox(height: 24),
              const Text(
              "Vous n'avez pas encore de recettes enregistrées.",
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.black87,
                  height: 1.6,
              ),
            ),
            const SizedBox(height: 8),
              const Text(
              "Utilisez le générateur IA pour en sauvegarder !",
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.black54,
                  letterSpacing: 0.8,
                ),
              ),
            ],
            ),
        ),
      )
          : ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        itemCount: _recettesDisplay.length,
        itemBuilder: (context, index) {
          final RecetteInfo info = _recettesDisplay[index];

          return Container(
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              border: Border.all(
                color: Colors.black87,
                width: 1,
              ),
            ),
            child: InkWell(
              onTap: () => _showRecette(info.titre, _recettesRaw[index], index),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      info.titre.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: Colors.black87,
                        letterSpacing: 0.5,
                        height: 1.2,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
                    if (info.calories.isNotEmpty && info.calories != 'Calories : N/A') ...[
                      const SizedBox(height: 8),
                      Text(
                        info.calories.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.black54,
                          letterSpacing: 1.0,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'cook') {
                    _cookRecette(index);
                  } else if (value == 'nutrition') {
                    _addToNutritionTracking(index);
                  } else if (value == 'delete') {
                    _deleteRecette(index);
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'nutrition',
                              child: const Text('AJOUTER AU SUIVI NUTRITIONNEL'),
                  ),
                  PopupMenuItem(
                    value: 'cook',
                              child: const Text('CUISINER & DÉDUIRE'),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                              child: const Text('SUPPRIMER'),
                            ),
                      ],
                    ),
                      ],
                  ),
                ],
                ),
              ),
            ),
          );
        },
      ),
      ),
    );
  }

  /// Extrait les ingrédients avec une méthode alternative si RecipeParser échoue
  List<ParsedIngredient> _extractIngredientsFallback(String recipeText) {
    final List<ParsedIngredient> ingredients = [];
    final lines = recipeText.split('\n');
    bool inIngredientsSection = false;
    
    // Chercher une section d'ingrédients
    for (int i = 0; i < lines.length; i++) {
      final line = lines[i].trim();
      final lowerLine = line.toLowerCase();
      
      // Détecter le début d'une section d'ingrédients
      if (lowerLine.contains('ingrédient') && 
          (lowerLine.contains('**') || lowerLine.contains('##') || 
           lowerLine.contains('sélectionné') || lowerLine.contains('pour'))) {
        inIngredientsSection = true;
        continue;
      }
      
      // Si on est dans la section d'ingrédients, arrêter aux instructions
      if (inIngredientsSection && 
          (lowerLine.contains('instruction') || lowerLine.contains('préparation') || 
           lowerLine.contains('étape par étape') || lowerLine.contains('**analyse'))) {
        break;
      }
      
      // Si on n'a pas trouvé de section explicite mais qu'on trouve des lignes avec des tirets/points
      if (!inIngredientsSection && i < 30) {
        if ((line.startsWith('-') || line.startsWith('•') || line.startsWith('*') ||
             RegExp(r'^\d+').hasMatch(line)) && line.length > 3) {
          inIngredientsSection = true;
        }
      }
      
      // Essayer d'extraire un ingrédient de cette ligne
      if (inIngredientsSection || i < 50) {
        final trimmed = line.trim();
        if (trimmed.isEmpty || trimmed.length < 3) continue;
        
        // Ignorer les lignes qui sont clairement des titres
        if (trimmed.startsWith('**') || trimmed.startsWith('##') || 
            lowerLine.contains('calories') || lowerLine.contains('nutrition')) {
          continue;
        }
        
        // Patterns pour détecter les ingrédients similaires à RecipeParser.parseIngredientLine
        // Pattern 1: "- 2 cuillères de sucre" ou "- 500g de farine"
        String? quantityStr;
        String? unitStr;
        String? name;
        
        // Essayer le pattern avec tiret/point en début de ligne (similaire à RecipeParser)
        final pattern1 = RegExp(
          r'^[\-\•\*]\s*(\d+(?:[.,]\d+)?)?\s*([a-z]{1,15})?\s*(?:de|du|des|un|une|le|la|les|frais|fraîche)?\s*(.+)',
          caseSensitive: false,
        );
        var match1 = pattern1.firstMatch(trimmed);
        if (match1 != null) {
          quantityStr = match1.group(1)?.replaceAll(',', '.');
          unitStr = match1.group(2);
          name = match1.group(3)?.trim();
        } else {
          // Pattern 2: "2 cuillères de sucre" ou "500g de farine" (sans tiret)
          final pattern2 = RegExp(
            r'(\d+(?:[.,]\d+)?)\s*(g|kg|ml|l|cuillère|cuillères|c\.|c\.à\.s|tasse|tasses|pièce|pièces|gousse|gousses|unité)?\s*(?:de|du|des)?\s*(.+)',
            caseSensitive: false,
          );
          var match2 = pattern2.firstMatch(trimmed);
          if (match2 != null) {
            quantityStr = match2.group(1)?.replaceAll(',', '.');
            unitStr = match2.group(2);
            name = match2.group(3)?.trim();
          }
        }
        
        if (name != null && name.isNotEmpty && name.length > 2) {
          double quantity = double.tryParse(quantityStr ?? '1') ?? 1.0;
          String unit = 'unité';
          
          // Détecter l'unité
          final lowerTrimmed = trimmed.toLowerCase();
          if (unitStr != null && unitStr.isNotEmpty) {
            unit = unitStr;
          } else if (lowerTrimmed.contains('kg')) {
            unit = 'kg';
          } else if (lowerTrimmed.contains(RegExp(r'\bg\b')) && !lowerTrimmed.contains('gousse')) {
            unit = 'g';
          } else if (lowerTrimmed.contains('ml') || lowerTrimmed.contains(RegExp(r'\bl\b'))) {
            unit = 'ml';
          } else if (lowerTrimmed.contains('cuillère')) {
            unit = 'cuillère';
          } else if (lowerTrimmed.contains('tasse')) {
            unit = 'tasse';
          } else if (lowerTrimmed.contains('gousse')) {
            unit = 'gousse';
          }
          
          // Nettoyer le nom (enlever les parenthèses et leur contenu, les virgules)
          String cleanName = name.split('(')[0].trim();
          cleanName = cleanName.split(',')[0].trim();
          cleanName = cleanName.split('(')[0].trim(); // Au cas où il y aurait plusieurs parenthèses
          
          if (cleanName.length > 2) {
            ingredients.add(ParsedIngredient(
              name: cleanName,
              quantity: quantity,
              unit: unit,
            ));
          }
        }
      }
    }
    
    return ingredients;
  }

  /// Crée un RecipeData minimal à partir du texte brut
  RecipeData? _createRecipeDataFromText(String rawRecette, String titre) {
    List<ParsedIngredient> ingredients = RecipeParser.extractFromRecipeText(rawRecette);
    
    // Si RecipeParser n'a rien trouvé, essayer la méthode de fallback
    if (ingredients.isEmpty) {
      ingredients = _extractIngredientsFallback(rawRecette);
    }
    
    if (ingredients.isEmpty) return null;

    // Extraire le nombre de portions depuis le texte
    int portions = 4; // Par défaut
    final portionsMatch = RegExp(r'(\d+)\s*(?:portion|personne|convive)', caseSensitive: false)
        .firstMatch(rawRecette);
    if (portionsMatch != null) {
      portions = int.tryParse(portionsMatch.group(1) ?? '4') ?? 4;
    }

    // Convertir les ParsedIngredient en IngredientItem
    final ingredientItems = ingredients.map((ing) {
      // Formater la quantité comme dans les recettes (ex: "2 gousses", "500g")
      String quantite = '${ing.quantity}';
      if (ing.quantity % 1 == 0) {
        quantite = ing.quantity.toInt().toString();
      }
      quantite += ' ${ing.unit}';
      
      return IngredientItem(
        nom: ing.name,
        quantite: quantite,
        enInventaire: true,
      );
    }).toList();

    // Créer un RecipeInfo minimal
    final recipeInfo = RecipeInfo(
      titre: titre,
      description: 'Recette enregistrée',
      portions: '$portions portions',
      categorie: 'Dîner',
      tempsPrep: 'N/A',
      tempsCuisson: 'N/A',
    );

    // Créer une section d'ingrédients
    final ingredientSection = IngredientSection(
      titreSection: 'Ingrédients',
      items: ingredientItems,
    );

    // Créer le RecipeData
    return RecipeData(
      info: recipeInfo,
      ingredientsSections: [ingredientSection],
      instructions: const [], // On n'a pas besoin des instructions pour la déduction
      suggestions: const [],
      accompagnement: null,
    );
  }

  Future<void> _cookRecette(int index) async {
    final rawRecette = _recettesRaw[index];
    final titre = _recettesDisplay[index].titre;
    
    // Créer un RecipeData minimal à partir du texte
    final recipeData = _createRecipeDataFromText(rawRecette, titre);
    
    if (recipeData == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Impossible de détecter les ingrédients de cette recette.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // Parser le nombre de portions de la recette
    int recipePortions = 4;
    final portionsMatch = RegExp(r'(\d+)').firstMatch(recipeData.info.portions);
    if (portionsMatch != null) {
      recipePortions = int.tryParse(portionsMatch.group(1) ?? '4') ?? 4;
    }

    // Demander le nombre de portions utilisées
    if (!mounted) return;
    
    final portionsController = TextEditingController(text: recipePortions.toString());
    final portionsUsed = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.restaurant_menu, color: Colors.blue),
            const SizedBox(width: 8),
            Expanded(
              child: Text('Déduire les ingrédients - $titre'),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Cette recette est pour $recipePortions portions.',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: portionsController,
              decoration: const InputDecoration(
                labelText: 'Nombre de portions faites',
                hintText: 'Ex: 2',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 8),
            Text(
              'Les ingrédients seront déduits proportionnellement.',
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              final portions = int.tryParse(portionsController.text.trim()) ?? recipePortions;
              Navigator.of(context).pop(portions);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
            ),
            child: const Text('Déduire'),
          ),
        ],
      ),
    );

    if (portionsUsed == null || !mounted) return;

    // Afficher un indicateur de chargement
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(),
      ),
    );

    try {
      // 🎯 LOGIQUE MAGIQUE : Effectuer la déduction avec le service
      final result = await RecipeDeductionService.deductRecipeIngredients(
        recipe: recipeData,
        portionsCooked: portionsUsed,
      );

      if (!mounted) return;
      Navigator.of(context).pop(); // Fermer l'indicateur de chargement

      // Enregistrer dans l'historique
      final lastDeductions = RecipeDeductionService.getLastDeductions() ?? [];
      await RecipeDeductionService.addToHistory(
        RecipeDeductionHistory(
          date: DateTime.now(),
          recipeTitle: titre,
          portionsUsed: portionsUsed,
          portionsRecipe: recipePortions,
          ingredientsDeducted: lastDeductions,
        ),
      );

      // Afficher le résultat
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Row(
            children: [
              Icon(
                result.success ? Icons.check_circle : Icons.warning,
                color: result.success ? Colors.green : Colors.orange,
              ),
              const SizedBox(width: 8),
              const Text('Déduction terminée'),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (result.logs.isNotEmpty) ...[
                  const Text(
                    'Ingrédients déduits :',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  ...result.logs.map((log) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.check_circle,
                              size: 16,
                              color: Colors.green,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                log,
                                style: const TextStyle(
                                  color: Colors.black87,
                                ),
                              ),
                            ),
                          ],
                        ),
                      )),
                ],
                if (result.warnings.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Text(
                    'Avertissements :',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.orange,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...result.warnings.map((warning) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.info_outline,
                              size: 16,
                              color: Colors.orange,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                warning,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                      )),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context).pop(); // Fermer l'indicateur de chargement
      
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.error, color: Colors.red),
              SizedBox(width: 8),
              Text('Erreur'),
            ],
          ),
          content: Text('Une erreur est survenue lors de la déduction: $e'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    }
  }


  // Comptabiliser les calories et macronutriments d'une recette sauvegardée
  Future<void> _countRecipeNutritionFromText(String recipeText, String titre) async {
    // Calculer les valeurs nutritionnelles
    final nutrition = _calculateRecipeNutrition(recipeText);
    
    debugPrint('📊 Calcul nutritionnel pour "$titre":');
    debugPrint('   - Calories calculées: ${nutrition.calories}');
    debugPrint('   - Protéines: ${nutrition.proteins}g');
    debugPrint('   - Glucides: ${nutrition.carbs}g');
    debugPrint('   - Lipides: ${nutrition.fats}g');
    
    // Si aucune nutrition trouvée, essayer d'extraire les calories du texte
    double calories = nutrition.calories;
    if (calories == 0 || !calories.isFinite) {
      final calorieMatch = RegExp(r'(\d+)\s*(?:kcal|calories?)', caseSensitive: false)
          .firstMatch(recipeText);
      if (calorieMatch != null) {
        calories = double.tryParse(calorieMatch.group(1) ?? '0') ?? 0;
        debugPrint('   - Calories extraites du texte: $calories');
      }
    }

    // Si toujours aucune calorie, estimation basée sur les ingrédients
    if (calories == 0 || !calories.isFinite) {
      final ingredients = RecipeParser.extractFromRecipeText(recipeText);
      if (ingredients.isEmpty) {
        // Essayer l'extraction alternative
        final lines = recipeText.split('\n');
        int ingredientCount = 0;
        for (final line in lines) {
          final trimmed = line.trim().toLowerCase();
          if (trimmed.contains('ingrédient') || 
              (trimmed.startsWith('-') && trimmed.length > 5) ||
              (RegExp(r'\d+\s*(?:g|kg|ml|l|cuillère|tasse)').hasMatch(trimmed))) {
            ingredientCount++;
          }
        }
        calories = ingredientCount * 75.0;
        debugPrint('   - Estimation basée sur lignes: $ingredientCount ingrédients → $calories kcal');
      } else {
        calories = ingredients.length * 75.0;
        debugPrint('   - Estimation basée sur ingrédients parsés: ${ingredients.length} → $calories kcal');
      }
    }

    // Utiliser les valeurs calculées ou des estimations
    final finalNutrition = nutrition.calories > 0 && nutrition.calories.isFinite
        ? nutrition
        : NutritionData(
            calories: calories.isFinite ? calories : 0,
            proteins: (calories * 0.15).isFinite ? calories * 0.15 : 0,
            carbs: (calories * 0.50).isFinite ? calories * 0.50 : 0,
            fats: (calories * 0.35).isFinite ? calories * 0.35 : 0,
          );
    
    debugPrint('   - Valeurs finales: ${finalNutrition.calories.round()} kcal, ${finalNutrition.proteins.toStringAsFixed(1)}g protéines');
    
    // Préparer les valeurs nutritionnelles pour l'affichage
    final caloriesValue = (finalNutrition.calories.isFinite ? finalNutrition.calories.round() : 0).toString();
    final proteinsValue = finalNutrition.proteins.isFinite ? finalNutrition.proteins.toStringAsFixed(1) : '0.0';
    final carbsValue = finalNutrition.carbs.isFinite ? finalNutrition.carbs.toStringAsFixed(1) : '0.0';
    final fatsValue = finalNutrition.fats.isFinite ? finalNutrition.fats.toStringAsFixed(1) : '0.0';
    
    // Afficher les résultats dans un dialogue avec un bouton pour enregistrer
    final shouldSave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.calculate, color: Colors.orange),
            SizedBox(width: 8),
            Text('Valeurs Nutritionnelles'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Recette: $titre',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              _buildNutritionRow('Calories', caloriesValue, 'kcal', Colors.orange),
              const SizedBox(height: 8),
              _buildNutritionRow('Protéines', proteinsValue, 'g', Colors.red),
              const SizedBox(height: 8),
              _buildNutritionRow('Glucides', carbsValue, 'g', Colors.brown),
              const SizedBox(height: 8),
              _buildNutritionRow('Lipides', fatsValue, 'g', Colors.yellow.shade700),
              const SizedBox(height: 16),
              const Text(
                'Voulez-vous enregistrer ces valeurs dans votre suivi nutritionnel ?',
                style: TextStyle(fontSize: 14, fontStyle: FontStyle.italic),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Annuler'),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.of(context).pop(true),
            icon: const Icon(Icons.check_circle, size: 18),
            label: const Text('Comptabiliser'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
    
    // Si l'utilisateur veut enregistrer, demander le type de repas
    if (shouldSave == true) {
      final mealType = await _showMealTypeDialog();
      if (mealType == null) return;
      
      try {
        await NutritionService.addRecipeNutrition(
          recipeName: titre,
          mealType: mealType,
          calories: finalNutrition.calories.isFinite ? finalNutrition.calories : 0,
          proteins: finalNutrition.proteins.isFinite ? finalNutrition.proteins : 0,
          carbs: finalNutrition.carbs.isFinite ? finalNutrition.carbs : 0,
          fats: finalNutrition.fats.isFinite ? finalNutrition.fats : 0,
        );

        if (!mounted) return;
        
        HapticFeedback.mediumImpact();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Recette "$titre" ajoutée au suivi nutritionnel ($mealType)',
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            duration: const Duration(seconds: 3),
          ),
        );
      } catch (e) {
        if (!mounted) return;
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de l\'enregistrement : $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
  
  Widget _buildNutritionRow(String label, String value, String unit, Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 16),
        ),
        Row(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              unit,
              style: const TextStyle(fontSize: 14),
            ),
          ],
        ),
      ],
    );
  }

  // Calculer les valeurs nutritionnelles d'une recette à partir de ses ingrédients
  NutritionData _calculateRecipeNutrition(String recipeText) {
    // Essayer d'extraire les ingrédients avec RecipeParser
    List<ParsedIngredient> ingredients = RecipeParser.extractFromRecipeText(recipeText);
    
    // Si aucun ingrédient trouvé, essayer une extraction alternative
    if (ingredients.isEmpty) {
      // Chercher des lignes qui ressemblent à des ingrédients (commencent par -, •, ou contiennent des quantités)
      final lines = recipeText.split('\n');
      for (final line in lines) {
        final trimmed = line.trim();
        if (trimmed.isEmpty) continue;
        
        // Chercher des patterns comme "2 cuillères de sucre", "500g de farine", etc.
        final pattern = RegExp(r'(\d+(?:[.,]\d+)?)\s*(?:g|kg|ml|l|cuillère|cuillères|c\.|c\.à\.s|tasse|tasses|pièce|pièces)?\s*(?:de|du|des)?\s*(.+)', caseSensitive: false);
        final match = pattern.firstMatch(trimmed);
        
        if (match != null) {
          final quantityStr = match.group(1)?.replaceAll(',', '.') ?? '1';
          final name = match.group(2)?.trim() ?? '';
          
          if (name.isNotEmpty && name.length > 2) {
            double quantity = double.tryParse(quantityStr) ?? 1.0;
            String unit = 'unité';
            
            // Détecter l'unité
            if (trimmed.toLowerCase().contains('kg')) {
              unit = 'kg';
            } else if (trimmed.toLowerCase().contains('g')) {
              unit = 'g';
            } else if (trimmed.toLowerCase().contains('ml') || trimmed.toLowerCase().contains('l')) {
              unit = 'ml';
            } else if (trimmed.toLowerCase().contains('cuillère')) {
              unit = 'cuillère';
            } else if (trimmed.toLowerCase().contains('tasse')) {
              unit = 'tasse';
            }
            
            ingredients.add(ParsedIngredient(
              name: name,
              quantity: quantity,
              unit: unit,
            ));
          }
        }
      }
    }
    
    NutritionData totalNutrition = const NutritionData();

    for (final ingredient in ingredients) {
      // Chercher l'aliment dans la base de données nutritionnelle
      final foodItem = NutritionDatabase.findFood(ingredient.name);
      
      if (foodItem != null) {
        // Convertir la quantité en grammes si nécessaire
        double quantityInGrams = ingredient.quantity;
        
        // Conversion basique des unités communes
        if (ingredient.unit.toLowerCase().contains('kg')) {
          quantityInGrams = ingredient.quantity * 1000;
        } else if (ingredient.unit.toLowerCase().contains('g')) {
          quantityInGrams = ingredient.quantity;
        } else if (ingredient.unit.toLowerCase().contains('ml') || 
                   ingredient.unit.toLowerCase().contains('l')) {
          // Pour les liquides, approximer 1ml = 1g
          quantityInGrams = ingredient.quantity;
        } else if (ingredient.unit.toLowerCase().contains('cuillère')) {
          // Cuillère à soupe ≈ 15g, cuillère à café ≈ 5g
          quantityInGrams = ingredient.quantity * 15;
        } else if (ingredient.unit.toLowerCase().contains('tasse')) {
          // Tasse ≈ 250g
          quantityInGrams = ingredient.quantity * 250;
        } else {
          // Pour les unités comme "pièce", etc., utiliser une estimation
          // Par défaut, on assume que c'est pour 100g
          quantityInGrams = ingredient.quantity * 100;
        }

        // Calculer la nutrition pour cette quantité
        final nutrition = NutritionDatabase.calculateNutritionForQuantity(
          foodItem,
          quantityInGrams,
        );
        
        totalNutrition = totalNutrition + nutrition;
      }
    }

    return totalNutrition;
  }

  // Ajouter une recette au suivi nutritionnel
  Future<void> _addToNutritionTracking(int index) async {
    final recipeInfo = _recettesDisplay[index];
    final recipeText = _recettesRaw[index];
    
    // Calculer les valeurs nutritionnelles
    final nutrition = _calculateRecipeNutrition(recipeText);
    
    // Si aucune nutrition trouvée, essayer d'extraire les calories du texte
    double calories = nutrition.calories;
    if (calories == 0) {
      // Essayer d'extraire les calories du texte de la recette
      final calorieMatch = RegExp(r'(\d+)\s*(?:kcal|calories?)', caseSensitive: false)
          .firstMatch(recipeText);
      if (calorieMatch != null) {
        calories = double.tryParse(calorieMatch.group(1) ?? '0') ?? 0;
      }
    }

    // Si toujours aucune calorie, utiliser une estimation basée sur les ingrédients
    if (calories == 0) {
      final ingredients = RecipeParser.extractFromRecipeText(recipeText);
      // Estimation approximative : 50-100 calories par ingrédient
      calories = ingredients.length * 75.0;
    }

    // Afficher un dialogue pour sélectionner le type de repas
    final mealType = await _showMealTypeDialog();
    if (mealType == null) return;

    // Si les valeurs nutritionnelles sont faibles, utiliser des estimations
    final finalNutrition = nutrition.calories > 0
        ? nutrition
        : NutritionData(
            calories: calories,
            proteins: calories * 0.15, // ~15% de protéines
            carbs: calories * 0.50,   // ~50% de glucides
            fats: calories * 0.35,     // ~35% de lipides
          );

    try {
      await NutritionService.addRecipeNutrition(
        recipeName: recipeInfo.titre,
        mealType: mealType,
        calories: finalNutrition.calories,
        proteins: finalNutrition.proteins,
        carbs: finalNutrition.carbs,
        fats: finalNutrition.fats,
      );

      if (!mounted) return;
      
      HapticFeedback.mediumImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Recette "${recipeInfo.titre}" ajoutée au suivi nutritionnel ($mealType)',
                ),
              ),
            ],
          ),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          duration: const Duration(seconds: 3),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors de l\'ajout : $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Dialogue pour sélectionner le type de repas
  Future<String?> _showMealTypeDialog() async {
    final mealTypes = [
      {'name': 'petit-déjeuner', 'icon': Icons.wb_sunny_outlined},
      {'name': 'déjeuner', 'icon': Icons.lunch_dining},
      {'name': 'dîner', 'icon': Icons.dinner_dining},
      {'name': 'collation', 'icon': Icons.cookie_outlined},
    ];

    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sélectionner le repas'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: mealTypes.map((meal) {
            return ListTile(
              leading: Icon(meal['icon'] as IconData),
              title: Text(
                (meal['name'] as String).substring(0, 1).toUpperCase() +
                (meal['name'] as String).substring(1),
              ),
              onTap: () => Navigator.of(context).pop(meal['name'] as String),
            );
          }).toList(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Annuler'),
          ),
        ],
      ),
    );
  }
}