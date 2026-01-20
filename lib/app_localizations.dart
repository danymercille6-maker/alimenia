// app_localizations.dart - Système de traduction français/anglais

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppLocalizations extends ChangeNotifier {
  static const String _languageKey = 'app_language';
  static const String _defaultLanguage = 'fr';

  // Singleton
  static AppLocalizations? _instance;
  static AppLocalizations get instance => _instance ??= AppLocalizations._();
  AppLocalizations._();

  String _currentLanguage = _defaultLanguage;
  String get currentLanguage => _currentLanguage;

  // Initialiser la langue depuis SharedPreferences
  // Synchronise avec is_french pour compatibilité
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    // Priorité : app_language, sinon is_french, sinon défaut
    final appLanguage = prefs.getString(_languageKey);
    final isFrenchBool = prefs.getBool('is_french');
    
    if (appLanguage != null) {
      _currentLanguage = appLanguage;
      // Synchroniser is_french avec app_language
      await prefs.setBool('is_french', appLanguage == 'fr');
    } else if (isFrenchBool != null) {
      // Synchroniser app_language avec is_french
      _currentLanguage = isFrenchBool ? 'fr' : 'en';
      await prefs.setString(_languageKey, _currentLanguage);
    } else {
      _currentLanguage = _defaultLanguage;
      await prefs.setString(_languageKey, _defaultLanguage);
      await prefs.setBool('is_french', true);
    }
  }

  // Changer la langue
  Future<void> setLanguage(String language) async {
    if (language != 'fr' && language != 'en') return;
    _currentLanguage = language;
    final prefs = await SharedPreferences.getInstance();
    // Synchroniser les deux systèmes
    await prefs.setString(_languageKey, language);
    await prefs.setBool('is_french', language == 'fr');
    // Notifier les listeners pour forcer un rebuild
    notifyListeners();
  }

  // Vérifier si français
  bool get isFrench => _currentLanguage == 'fr';

  // ============================================================================
  // TRADUCTIONS - Interface principale
  // ============================================================================
  // Nom de l'application - Modifier ici pour changer le nom partout
  static const String _appName = 'Alimenia';
  
  String get appTitle => _appName;
  
  String get welcome => isFrench ? 'Bienvenue sur $_appName' : 'Welcome to $_appName';
  String get welcomeSubtitle => isFrench 
      ? 'Votre assistant culinaire intelligent' 
      : 'Your intelligent culinary assistant';
  
  String get ingredientsAvailableText => isFrench 
      ? 'ingrédients disponibles' 
      : 'ingredients available';
  String get ingredientsAvailable => isFrench 
      ? 'ingrédient(s) disponible(s)' 
      : 'ingredient(s) available';
  
  // ============================================================================
  // TRADUCTIONS - Menu et Navigation
  // ============================================================================
  String get menu => isFrench ? 'Menu' : 'Menu';
  String get settings => isFrench ? 'Paramètres' : 'Settings';
  String get language => isFrench ? 'Langue' : 'Language';
  String get french => isFrench ? 'Français' : 'French';
  String get english => isFrench ? 'Anglais' : 'English';
  String get excludedIngredients => isFrench 
      ? 'Ingrédients exclus' 
      : 'Excluded Ingredients';
  String get addExcludedIngredient => isFrench 
      ? 'Ajouter un ingrédient à exclure' 
      : 'Add excluded ingredient';
  String get searchIngredient => isFrench 
      ? 'Rechercher un ingrédient...' 
      : 'Search an ingredient...';
  String get noExcludedIngredients => isFrench 
      ? 'Aucun ingrédient exclu' 
      : 'No excluded ingredients';
  String get delete => isFrench ? 'Supprimer' : 'Delete';
  String get cancel => isFrench ? 'Annuler' : 'Cancel';
  String get save => isFrench ? 'Enregistrer' : 'Save';
  String get close => isFrench ? 'Fermer' : 'Close';
  
  // ============================================================================
  // TRADUCTIONS - Actions principales
  // ============================================================================
  String get scanner => isFrench ? 'Scanner' : 'Scanner';
  String get scannerSubtitle => isFrench ? 'Code-barres & plus' : 'Barcode & more';
  String get nutrition => isFrench ? 'Nutrition' : 'Nutrition';
  String get nutritionSubtitle => isFrench ? 'Suivi complet' : 'Complete tracking';
  String get preferences => isFrench ? 'Préférences' : 'Preferences';
  String get preferencesSubtitle => isFrench ? 'Personnaliser' : 'Customize';
  String get shopping => isFrench ? 'Épicerie' : 'Shopping';
  String get shoppingSubtitle => isFrench ? 'Liste intelligente' : 'Smart list';
  String get recipes => isFrench ? 'Recettes' : 'Recipes';
  String get recipesSubtitle => isFrench ? 'Mes favoris' : 'My favorites';
  String get aiChef => isFrench ? 'IA Chef' : 'AI Chef';
  String get aiChefSubtitle => isFrench ? 'Créer une recette' : 'Create a recipe';
  
  // ============================================================================
  // TRADUCTIONS - Statistiques
  // ============================================================================
  String get quickStats => isFrench ? 'Statistiques rapides' : 'Quick Statistics';
  String get ingredients => isFrench ? 'Ingrédients' : 'Ingredients';
  String get recipesCount => isFrench ? 'Recettes' : 'Recipes';
  
  // ============================================================================
  // TRADUCTIONS - Conseils
  // ============================================================================
  String get tips => isFrench ? 'Conseils' : 'Tips';
  String get tip1 => isFrench 
      ? '💡 Utilisez le générateur IA pour créer des recettes personnalisées'
      : '💡 Use the AI generator to create personalized recipes';
  String get tip2 => isFrench 
      ? '📊 Suivez vos apports nutritionnels quotidiennement'
      : '📊 Track your daily nutritional intake';
  String get tip3 => isFrench 
      ? '🛒 Générez des listes d\'épicerie intelligentes'
      : '🛒 Generate smart grocery lists';
  String get tip4 => isFrench 
      ? '⭐ Sauvegardez vos recettes favorites'
      : '⭐ Save your favorite recipes';
  
  // ============================================================================
  // TRADUCTIONS - Inventaires
  // ============================================================================
  String get myInventories => isFrench ? 'Mes Inventaires' : 'My Inventories';
  String get fridge => isFrench ? 'Frigo' : 'Fridge';
  String get pantry => isFrench ? 'Garde-Manger' : 'Pantry';
  String get spices => isFrench ? 'Épices' : 'Spices';
  String get manage => isFrench ? 'Gérer' : 'Manage';
  String get viewAllInventories => isFrench 
      ? 'Voir tous les inventaires' 
      : 'View all inventories';
  String get allInventories => isFrench 
      ? 'Tous mes Inventaires' 
      : 'All my Inventories';
  String get emptyInventory => isFrench 
      ? 'Aucun article dans votre' 
      : 'No items in your';
  
  // ============================================================================
  // TRADUCTIONS - Chargement
  // ============================================================================
  String get loading => isFrench ? 'Chargement...' : 'Loading...';
  
  // ============================================================================
  // TRADUCTIONS - Exclusions
  // ============================================================================
  String get excludedIngredientsTitle => isFrench 
      ? 'Ingrédients à exclure' 
      : 'Excluded Ingredients';
  String get excludedIngredientsDescription => isFrench 
      ? 'Ces ingrédients ne seront pas inclus dans les listes d\'épicerie générées.'
      : 'These ingredients will not be included in generated grocery lists.';
  String get addIngredient => isFrench ? 'Ajouter' : 'Add';
  String get ingredientName => isFrench ? 'Nom de l\'ingrédient' : 'Ingredient name';
  String get ingredientAdded => isFrench 
      ? 'Ingrédient ajouté à la liste d\'exclusion' 
      : 'Ingredient added to exclusion list';
  String get ingredientRemoved => isFrench 
      ? 'Ingrédient retiré de la liste d\'exclusion' 
      : 'Ingredient removed from exclusion list';
  String get confirmDelete => isFrench 
      ? 'Voulez-vous vraiment supprimer cet ingrédient de la liste d\'exclusion ?'
      : 'Do you really want to remove this ingredient from the exclusion list?';
  
  // ============================================================================
  // TRADUCTIONS - Générateur IA
  // ============================================================================
  String get recipeGenerator => isFrench ? 'Générateur de Recettes IA' : 'AI Recipe Generator';
  String get generateNewRecipe => isFrench ? 'Générer une nouvelle recette' : 'Generate a new recipe';
  String get limitedInventory => isFrench ? 'Inventaire limité' : 'Limited Inventory';
  String get missingCategories => isFrench ? 'Il manque des catégories essentielles :' : 'Missing essential categories:';
  String get generateAnyway => isFrench ? 'Générer quand même' : 'Generate anyway';
  String get groceryList => isFrench ? 'Liste d\'épicerie' : 'Grocery List';
  String get error => isFrench ? 'Erreur' : 'Error';
  String get errorPrefix => isFrench ? 'Erreur : ' : 'Error: ';
  
  // ============================================================================
  // TRADUCTIONS - Liste d'épicerie
  // ============================================================================
  String get generateList => isFrench ? 'Générer une liste' : 'Generate a list';
  String get chooseGenerationMethod => isFrench 
      ? 'Choisissez comment générer votre liste d\'épicerie :\n\n• Génération rapide : Liste basée sur vos préférences\n• Générateur IA : Plus d\'options et de personnalisation'
      : 'Choose how to generate your grocery list:\n\n• Quick generation: List based on your preferences\n• AI Generator: More options and customization';
  String get quickGeneration => isFrench ? 'Génération rapide' : 'Quick generation';
  String get aiGenerator => isFrench ? 'Générateur IA' : 'AI Generator';
  String get generatingList => isFrench ? 'Génération de votre liste...' : 'Generating your list...';
  String get addIngredientsFirst => isFrench 
      ? 'Ajoutez des ingrédients à votre inventaire d\'abord'
      : 'Add ingredients to your inventory first';
  String get savedLists => isFrench ? 'Listes sauvegardées' : 'Saved Lists';
  String get noSavedLists => isFrench ? 'Aucune liste sauvegardée' : 'No saved lists';
  String get totalCost => isFrench ? 'Coût total' : 'Total Cost';
  String get regularPrice => isFrench ? 'Prix régulier' : 'Regular Price';
  String get salePrice => isFrench ? 'Prix en solde' : 'Sale Price';
  String get savings => isFrench ? 'Économies' : 'Savings';
  String get store => isFrench ? 'Magasin' : 'Store';
  String get possibleMeals => isFrench ? 'Recettes & Menus possibles' : 'Possible Recipes & Menus';
  String get menuSuggestions => isFrench ? 'Suggestions de combinaisons :' : 'Combination suggestions:';
  String get weekPlanning => isFrench ? 'Planification de la semaine' : 'Week Planning';
  String get meals => isFrench ? 'repas' : 'meals';
  String get savingsWithSales => isFrench ? 'Économies avec spéciaux:' : 'Savings with sales:';
  String get whatDoYouWant => isFrench ? 'Que voulez-vous faire ?' : 'What would you like to do?';
  String get youOnlyHave => isFrench ? 'Vous avez seulement' : 'You only have';
  String get ingredientsCount => isFrench ? 'ingrédient(s).' : 'ingredient(s).';
  String get proteinsCategory => isFrench ? 'Protéines' : 'Proteins';
  String get starchesCategory => isFrench ? 'Féculents' : 'Starches';
  String get vegetablesCategory => isFrench ? 'Légumes' : 'Vegetables';
  String get essentialsCategory => isFrench ? 'Essentiels' : 'Essentials';
  String get createdOn => isFrench ? 'Créée le' : 'Created on';
  String get noGroceryList => isFrench ? 'Aucune liste d\'épicerie' : 'No grocery list';
  
  // ============================================================================
  // TRADUCTIONS - Nutrition
  // ============================================================================
  String get nutritionTracking => isFrench ? 'Suivi Nutritionnel' : 'Nutrition Tracking';
  String get manageNutritionGoals => isFrench ? 'Gérer mes Objectifs Nutritionnels' : 'Manage my Nutrition Goals';
  String get history => isFrench ? 'Historique' : 'History';
  String get reset => isFrench ? 'Remise à zéro' : 'Reset';
  String get confirmReset => isFrench ? 'Confirmer la remise à zéro' : 'Confirm Reset';
  String get resetMessage => isFrench 
      ? 'Voulez-vous vraiment effacer toutes les données nutritionnelles d\'aujourd\'hui ?'
      : 'Do you really want to clear all nutritional data for today?';
  String get dataCleared => isFrench ? 'Données effacées avec succès' : 'Data cleared successfully';
  String get calories => isFrench ? 'Calories' : 'Calories';
  String get remaining => isFrench ? 'Reste' : 'Remaining';
  String get goalExceeded => isFrench ? 'Objectif dépassé de' : 'Goal exceeded by';
  String get macronutrients => isFrench ? 'Macronutriments' : 'Macronutrients';
  String get proteins => isFrench ? 'Protéines' : 'Proteins';
  String get carbs => isFrench ? 'Glucides' : 'Carbs';
  String get fats => isFrench ? 'Lipides' : 'Fats';
  String get recordedMeals => isFrench ? 'Repas enregistrés' : 'Recorded Meals';
  String get noMealsRecorded => isFrench ? 'Aucun repas enregistré pour cette date.' : 'No meals recorded for this date.';
  String get today => isFrench ? 'Aujourd\'hui' : 'Today';
  
  // ============================================================================
  // TRADUCTIONS - Magasins
  // ============================================================================
  String get selectStore => isFrench ? 'Sélectionnez votre magasin' : 'Select Your Store';
  String get storeSelectionInfo => isFrench 
      ? 'Les prix seront ajustés selon le magasin choisi pour une estimation plus précise.'
      : 'Prices will be adjusted according to the selected store for a more accurate estimate.';
  
  // ============================================================================
  // TRADUCTIONS - Général
  // ============================================================================
  String get ok => isFrench ? 'OK' : 'OK';
  String get yes => isFrench ? 'Oui' : 'Yes';
  String get no => isFrench ? 'Non' : 'No';
  String get understood => isFrench ? 'Compris' : 'Understood';
  String get help => isFrench ? 'Aide' : 'Help';
  String get about => isFrench ? 'À propos' : 'About';
  String get aboutText => isFrench 
      ? '${AppLocalizations._appName} est votre assistant culinaire intelligent.\n\nGérez vos ingrédients, suivez votre nutrition et générez des recettes personnalisées avec l\'IA.'
      : '${AppLocalizations._appName} is your intelligent culinary assistant.\n\nManage your ingredients, track your nutrition and generate personalized recipes with AI.';
  String get articles => isFrench ? 'article(s)' : 'item(s)';
  String get total => isFrench ? 'Total' : 'Total';
  String get share => isFrench ? 'Partager' : 'Share';
  String get shareComingSoon => isFrench ? 'Fonction de partage à venir' : 'Share feature coming soon';
  
  // ============================================================================
  // TRADUCTIONS - Base Storage (Frigo, Garde-manger, Épices)
  // ============================================================================
  String get itemDeleted => isFrench ? '%s supprimé(e) avec succès.' : '%s deleted successfully.';
  String get editItem => isFrench ? 'Modifier un %s' : 'Edit a %s';
  String get addItem => isFrench ? 'Ajouter un %s' : 'Add a %s';
  String get itemName => isFrench ? 'Nom de l\'%s' : '%s name';
  String get quantityLabel => isFrench ? 'Quantité' : 'Quantity';
  String get saveButton => isFrench ? 'Sauvegarder' : 'Save';
  String get scanCancelled => isFrench ? 'Scan annulé ou produit non trouvé.' : 'Scan cancelled or product not found.';
  String get edit => isFrench ? 'Modifier' : 'Edit';
  String get addManually => isFrench ? 'Ajouter manuellement' : 'Add manually';
  String get scanButton => isFrench ? 'Scanner' : 'Scan';
  
  // ============================================================================
  // TRADUCTIONS - Scanner
  // ============================================================================
  String get readyToScan => isFrench ? 'Prêt à scanner' : 'Ready to scan';
  String get codeDetected => isFrench ? 'Code détecté: %s\nRecherche du produit...' : 'Code detected: %s\nSearching for product...';
  String get productFound => isFrench ? 'Produit trouvé !' : 'Product found!';
  String get productNotFound => isFrench ? 'Produit non trouvé. Essayez de scanner à nouveau.' : 'Product not found. Try scanning again.';
  String get analyzingReceipt => isFrench ? 'Analyse de la facture en cours...' : 'Analyzing receipt...';
  String get analyzingImage => isFrench ? 'Analyse de l\'image en cours...' : 'Analyzing image...';
  String get unnamedProduct => isFrench ? 'Produit non nommé' : 'Unnamed product';
  
  // ============================================================================
  // TRADUCTIONS - Meal Selection
  // ============================================================================
  String get foodPreferences => isFrench ? 'Préférences Alimentaires' : 'Food Preferences';
  String get mealsTab => isFrench ? 'Repas' : 'Meals';
  String get proteinsTab => isFrench ? 'Protéines' : 'Proteins';
  String get fatsTab => isFrench ? 'Lipides' : 'Fats';
  String get dietTab => isFrench ? 'Diète' : 'Diet';
  String get settingsTab => isFrench ? 'Paramètres' : 'Settings';
  String get proteinSources => isFrench ? 'Sources de Protéines' : 'Protein Sources';
  String get chooseProteins => isFrench ? 'Choisissez les protéines que vous souhaitez privilégier (ou éviter).' : 'Choose the proteins you want to prioritize (or avoid).';
  String get fatTypes => isFrench ? 'Types de Lipides/Graisses' : 'Types of Fats';
  String get chooseFats => isFrench ? 'Indiquez les types de matières grasses à privilégier pour la cuisine.' : 'Indicate the types of fats to prioritize for cooking.';
  String get dietType => isFrench ? 'Type de Diète/Régime' : 'Diet Type';
  
  // ============================================================================
  // TRADUCTIONS - Store Selection Dialog
  // ============================================================================
  String get chooseYourStore => isFrench ? 'Choisissez votre magasin' : 'Choose Your Store';
  String get searchStore => isFrench ? 'Rechercher un magasin...' : 'Search for a store...';
  String get noStoresFound => isFrench ? 'Aucun magasin trouvé' : 'No stores found';
  String get confirm => isFrench ? 'Confirmer' : 'Confirm';
  String get storeChanged => isFrench ? 'Magasin changé en %s' : 'Store changed to %s';
  String get veryEconomical => isFrench ? 'Très économique' : 'Very economical';
  String get economical => isFrench ? 'Économique' : 'Economical';
  String get averagePrice => isFrench ? 'Prix moyen' : 'Average price';
  String get slightlyMoreExpensive => isFrench ? 'Légèrement plus cher' : 'Slightly more expensive';
  String get premium => isFrench ? 'Premium' : 'Premium';
  
  // ============================================================================
  // TRADUCTIONS - Meal Config Dialog
  // ============================================================================
  String get mealConfiguration => isFrench ? 'Configuration des repas' : 'Meal Configuration';
  String get configureList => isFrench ? 'Configurez votre liste d\'épicerie selon vos besoins :' : 'Configure your grocery list according to your needs:';
  String get numberOfPeopleLabel => isFrench ? 'Nombre de personnes' : 'Number of people';
  String get mealsPerDayLabel => isFrench ? 'Repas par jour' : 'Meals per day';
  String get howManyMeals => isFrench ? 'Combien de repas principaux par jour ?' : 'How many main meals per day?';
  String listAdjusted(int people, int meals, int mealsPerWeek) => isFrench 
      ? 'La liste sera ajustée pour $people personne(s) avec $meals repas par jour ($mealsPerWeek repas/semaine).' 
      : 'The list will be adjusted for $people person(s) with $meals meals per day ($mealsPerWeek meals/week).';
  String get person => isFrench ? 'personne(s)' : 'person(s)';
  String get mealsPerDayText => isFrench ? 'repas/jour' : 'meals/day';
  String get mealsPerWeekText => isFrench ? 'repas/semaine' : 'meals/week';
  
  // ============================================================================
  // TRADUCTIONS - Nutrition Dashboard (restants)
  // ============================================================================
  String get todayMeals => isFrench ? 'Repas d\'aujourd\'hui' : 'Today\'s Meals';
  String get breakfast => isFrench ? 'Petit-déjeuner' : 'Breakfast';
  String get snacks => isFrench ? 'Collations' : 'Snacks';
  String get caloriesText => isFrench ? 'calories' : 'calories';
  
  // ============================================================================
  // TRADUCTIONS - Liste d'épicerie (supplémentaires)
  // ============================================================================
  String get realTimePricing => isFrench ? 'Prix en temps réel' : 'Real-time pricing';
  String get realTimePricingSubtitle => isFrench 
      ? 'Ajoute automatiquement le coût estimé selon la province et le magasin sélectionné'
      : 'Automatically adds estimated cost according to selected province and store';
  String get prioritizeSaleItems => isFrench ? 'Privilégier les articles en spécial' : 'Prioritize sale items';
  String get prioritizeSaleItemsSubtitle => isFrench 
      ? 'Ajoute une consigne au prompt pour favoriser les produits en promotion'
      : 'Adds a prompt instruction to favor promotional products';
  String get prioritizeSaleItemsInfo => isFrench 
      ? 'Le générateur IA choisira des alternatives moins chères lorsque c\'est possible et indiquera les produits à surveiller en promo.'
      : 'The AI generator will choose cheaper alternatives when possible and indicate products to watch for promotions.';
  String get priceConfiguration => isFrench ? 'Configuration des prix' : 'Price Configuration';
  String get notSelected => isFrench ? 'Non sélectionné' : 'Not selected';
  String get notSelectedFeminine => isFrench ? 'Non sélectionnée' : 'Not selected';
  String get configureToEnablePricing => isFrench 
      ? 'Configurez pour activer les prix en temps réel'
      : 'Configure to enable real-time pricing';
  String get ingredientMode => isFrench ? 'Mode d\'ingrédients' : 'Ingredient Mode';
  String get strictMode => isFrench ? 'Strict (Inventaire réel uniquement)' : 'Strict (Real inventory only)';
  String get strictModeSubtitle => isFrench 
      ? 'Utilise uniquement les ingrédients présents dans votre inventaire'
      : 'Uses only ingredients present in your inventory';
  String get flexibleMode => isFrench ? 'Flexible (inventaire + garde-manger commun)' : 'Flexible (inventory + common pantry)';
  String get flexibleModeSubtitle => isFrench 
      ? 'Utilise votre inventaire + ingrédients de base communs (sel, poivre, huile, etc.)'
      : 'Uses your inventory + common basic ingredients (salt, pepper, oil, etc.)';
  String get creativeMode => isFrench ? 'Créatif (marché complet)' : 'Creative (full market)';
  String get creativeModeSubtitle => isFrench 
      ? 'L\'IA peut suggérer des achats pour compléter votre liste'
      : 'AI can suggest purchases to complete your list';
  String get rotationMode => isFrench ? 'Rotation des restes (anti-gaspillage)' : 'Leftover rotation (anti-waste)';
  String get rotationModeSubtitle => isFrench 
      ? 'Crée une liste basée sur les restes de votre inventaire pour favoriser la rotation'
      : 'Creates a list based on leftovers in your inventory to promote rotation';
  String get continueButton => isFrench ? 'Continuer' : 'Continue';
  String get deleteList => isFrench ? 'Supprimer la liste ?' : 'Delete list?';
  String get deleteListMessage => isFrench ? 'Cette action est irréversible.' : 'This action is irreversible.';
  String get deleteButton => isFrench ? 'Supprimer' : 'Delete';
  String get groceryListsTitle => isFrench ? 'Listes d\'Épicerie' : 'Grocery Lists';
  String get generateFirstList => isFrench ? 'Générer ma première liste' : 'Generate my first list';
  String get chooseIngredientMode => isFrench 
      ? 'Choisissez la façon dont l\'IA doit tenir compte de vos inventaires avant de générer la liste d\'épicerie.'
      : 'Choose how the AI should consider your inventories before generating the grocery list.';
  String get strictModeDescription => isFrench 
      ? 'Utilise exclusivement vos ingrédients actuels. Idéal pour éviter les doublons.'
      : 'Uses exclusively your current ingredients. Ideal for avoiding duplicates.';
  String get flexibleModeDescription => isFrench 
      ? 'Ajoute des articles courants pour compléter vos repas.'
      : 'Adds common items to complete your meals.';
  String get creativeModeDescription => isFrench 
      ? 'Permet à l\'IA d\'ajouter n\'importe quel ingrédient, même hors inventaire, pour varier les menus.'
      : 'Allows the AI to add any ingredient, even outside inventory, to vary menus.';
  String get rotationModeDescription => isFrench 
      ? 'Analyse vos restes pour proposer seulement les ajouts nécessaires et continuer la rotation des inventaires.'
      : 'Analyzes your leftovers to suggest only necessary additions and continue inventory rotation.';
  String get createNewGroceryList => isFrench ? 'Créer une nouvelle liste d\'épicerie' : 'Create a new grocery list';
  String get noGroceryListMessage => isFrench 
      ? 'Générez votre première liste d\'épicerie personnalisée\nselon vos préférences alimentaires'
      : 'Generate your first personalized grocery list\naccording to your food preferences';
  String get howItWorks => isFrench ? 'Comment ça marche ?' : 'How does it work?';
  String get groceryListSaved => isFrench ? 'Liste d\'épicerie sauvegardée !' : 'Grocery list saved!';
  String get languageChangedToFrench => isFrench ? 'Langue changée en français' : 'Language changed to French';
  String get languageChangedToEnglish => isFrench ? 'Langue changée en anglais' : 'Language changed to English';
  String get configurationUpdatedSuccessfully => isFrench 
      ? 'Configuration mise à jour avec succès' 
      : 'Configuration updated successfully';
  String get pricingDisabled => isFrench ? 'Suivi des prix désactivé' : 'Pricing disabled';
  String get dietaryPreferences => isFrench ? 'Préférences Alimentaires' : 'Dietary Preferences';
  String get editButton => isFrench ? 'Modifier' : 'Edit';
  String get dietLabel => isFrench ? 'Régime' : 'Diet';
  String get noneLabel => isFrench ? 'Aucun' : 'None';
  String get proteinsLabel => isFrench ? 'Protéines' : 'Proteins';
  String get preferredCount => isFrench ? 'préférée(s)' : 'preferred';
  String get fatsLabel => isFrench ? 'Matières grasses' : 'Fats';
  String get preferenceCount => isFrench ? 'préférence(s)' : 'preference(s)';
  String get mealTypesLabel => isFrench ? 'Types de repas' : 'Meal Types';
  String get selectedCount => isFrench ? 'sélectionné(s)' : 'selected';
  String get complexityLabel => isFrench ? 'Complexité' : 'Complexity';
  String get noPreferencesDefined => isFrench 
      ? 'Aucune préférence définie. Cliquez sur "Modifier" pour en ajouter.'
      : 'No preferences defined. Click "Edit" to add some.';
  String get availableIngredients => isFrench ? 'Ingrédients Disponibles' : 'Available Ingredients';
  String get addButton => isFrench ? 'Ajouter' : 'Add';
  String get addIngredientsMessage => isFrench 
      ? 'Ajoutez des ingrédients à votre inventaire pour générer des recettes personnalisées.'
      : 'Add ingredients to your inventory to generate personalized recipes.';
  String get strictModeTitle => isFrench ? 'Strict' : 'Strict';
  String get strictModeTitleDescription => isFrench 
      ? 'Uniquement les ingrédients de votre inventaire'
      : 'Only ingredients from your inventory';
  String get flexibleModeTitle => isFrench ? 'Flexible' : 'Flexible';
  String get flexibleModeTitleDescription => isFrench 
      ? 'Inventaire + ingrédients de base courants'
      : 'Inventory + common basic ingredients';
  String get freeModeTitle => isFrench ? 'Libre' : 'Free';
  String get freeModeDescription => isFrench 
      ? 'L\'IA peut suggérer des achats'
      : 'AI can suggest purchases';
  String get recommended => isFrench ? 'Recommandé' : 'Recommended';
  String get inventory => isFrench ? 'Inventaire' : 'Inventory';
  String get otherCount => isFrench ? 'autre(s)' : 'other(s)';
  String get account => isFrench ? 'Compte' : 'Account';
  String get logout => isFrench ? 'Déconnexion' : 'Logout';
  
  // ============================================================================
  // TRADUCTIONS - Enhanced Home Page (déjà définis plus haut, pas de doublons)
  // ============================================================================
}
