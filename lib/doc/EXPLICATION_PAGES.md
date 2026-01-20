# Untitled1_Alimentia — Guide simple des pages

Ce fichier explique **chaque page** (et quelques boîtes de dialogue importantes) en mots simples.
Objectif : comprendre **ce que tu vois**, **ce que tu peux faire**, et **quelles données sont utilisées**.

---

## Sommaire
- [Écran d’accueil](#écran-daccueil--enhanced_home_pagedart)
- [Connexion](#connexion--authlogin_pagedart)
- [Inscription](#inscription--authregistration_pagedart)
- [Paramètres](#paramètres--settings_pagedart)
- [Guide complet de l’app](#guide-complet-de-lapp--pagesapp_guide_pagedart)
- [Bouton d’aide sur chaque page](#bouton-daide-sur-chaque-page--pagesguidespage_guide_widgetdart)
- [Inventaire](#inventaire)
- [Nutrition](#nutrition)
- [Recettes](#recettes)
- [Liste d’épicerie](#liste-dépicérie)
- [Glossaire](#glossaire)
- [FAQ](#faq)
- [Captures d’écran](#captures-décran)

## Écran d’accueil — `enhanced_home_page.dart`
- **À quoi ça sert** : la page principale avec les gros boutons pour aller partout.
- **Ce qu’on voit** : le titre ALIMENIA, les cartes/boutons d’accès rapides (recettes, inventaires, nutrition, etc.).
- **Ce qu’on peut faire** : naviguer vers les autres modules, ouvrir les paramètres, changer la langue.
- **Données utilisées** : préférences de langue + compteurs/états internes.

---

## Connexion — `auth/login_page.dart`
- **À quoi ça sert** : se connecter avec email + mot de passe.
- **Ce qu’on voit** : champs email/mot de passe, bouton de connexion, option de sauvegarde.
- **Ce qu’on peut faire** : entrer ses identifiants, se connecter, aller à l’enregistrement.
- **Données utilisées** : `SharedPreferences` (hash du mot de passe, email, option “remember”).

## Inscription — `auth/registration_page.dart`
- **À quoi ça sert** : créer un compte local.
- **Ce qu’on voit** : nom, email, mot de passe, confirmation.
- **Ce qu’on peut faire** : créer un compte + sauvegarder les identifiants.
- **Données utilisées** : `SharedPreferences` (infos utilisateur et hash).

---

## Paramètres — `settings_page.dart`
- **À quoi ça sert** : changer langue, gérer compte, sauvegardes.
- **Ce qu’on voit** : sections (langue, connexion, backups…).
- **Ce qu’on peut faire** : changer la langue, se connecter/déconnecter, exporter/importer des données.
- **Données utilisées** : `SharedPreferences` + services de backup.

---

## Guide complet de l’app — `pages/app_guide_page.dart`
- **À quoi ça sert** : mini-tutoriel en plusieurs pages.
- **Ce qu’on voit** : cartes explicatives avec icônes et texte.
- **Ce qu’on peut faire** : faire défiler, lire les explications.
- **Données utilisées** : statiques (pas de stockage).

## Bouton d’aide sur chaque page — `pages/guides/page_guide_widget.dart`
- **À quoi ça sert** : afficher un **bouton “?”** contextuel.
- **Ce qu’on voit** : un bouton d’aide dans l’AppBar.
- **Ce qu’on peut faire** : ouvrir un guide rapide pour la page.
- **Données utilisées** : `PageGuideData` (contenu statique du guide).

---

# Inventaire

## Inventaire (Frigo / Garde‑manger / Épices) — `pages/inventory/base_storage_page.dart`
- **À quoi ça sert** : page générique d’inventaire.
- **Ce qu’on voit** : liste d’ingrédients, sections, boutons d’action.
- **Ce qu’on peut faire** : ajouter/supprimer/éditer des ingrédients, reclasser, tout effacer.
- **Données utilisées** : `SharedPreferences` (liste d’items en JSON).

## Scanner intelligent — `pages/inventory/enhanced_scanner_page.dart`
- **À quoi ça sert** : scanner **codes‑barres**, **factures**, **images**.
- **Ce qu’on voit** : onglets scanner, état du scan, résultats.
- **Ce qu’on peut faire** : scanner un produit, récupérer ses infos, l’ajouter à l’inventaire.
- **Données utilisées** : Open Food Facts + inventaire local.

## Scanner simple — `pages/inventory/barcode_scanner_page.dart`
- **À quoi ça sert** : scan rapide d’un code‑barres.
- **Ce qu’on voit** : caméra + résultat texte.
- **Ce qu’on peut faire** : scanner un produit et renvoyer son nom.
- **Données utilisées** : Open Food Facts.

## Scan photo d’ingrédient — `pages/inventory/scan_ingredient_page.dart`
- **À quoi ça sert** : prendre une photo et enregistrer un ingrédient “simulé”.
- **Ce qu’on voit** : boutons caméra + aperçu.
- **Ce qu’on peut faire** : capturer, ajouter dans Frigo/Garde‑manger/Épices.
- **Données utilisées** : `SharedPreferences` (liste des ingrédients).

## Vue rapide inventaires — `pages/inventory/inventory_quick_view.dart`
- **À quoi ça sert** : résumé des 3 inventaires.
- **Ce qu’on voit** : trois sections (Frigo, Garde‑manger, Épices).
- **Ce qu’on peut faire** : consulter rapidement et ouvrir un inventaire.
- **Données utilisées** : `SharedPreferences`.

## Catégories d’ingrédients — `pages/inventory/ingredient_categories.dart`
- **À quoi ça sert** : détecter automatiquement la catégorie d’un ingrédient.
- **Ce qu’on voit** : invisible (logique interne).
- **Ce qu’on peut faire** : rien directement, mais l’app s’en sert.
- **Données utilisées** : listes de mots‑clés + préférences.

---

# Nutrition

## Tableau nutritionnel — `pages/nutrition/nutrition_dashboard.dart`
- **À quoi ça sert** : vue principale de la nutrition du jour.
- **Ce qu’on voit** : calories, macros, progression.
- **Ce qu’on peut faire** : gérer objectifs, voir historique, rafraîchir, reset.
- **Données utilisées** : `NutritionService` (aliments consommés + objectifs).

## Tableau nutritionnel (version moderne) — `pages/nutrition/enhanced_nutrition_dashboard.dart`
- **À quoi ça sert** : version plus graphique du tableau nutritionnel.
- **Ce qu’on voit** : cartes et graphes améliorés.
- **Ce qu’on peut faire** : voir progrès et sections repas.
- **Données utilisées** : `NutritionService`.

## Ajouter un aliment — `pages/nutrition/add_food_page.dart`
- **À quoi ça sert** : ajouter un aliment consommé.
- **Ce qu’on voit** : champ de recherche + quantité + type de repas.
- **Ce qu’on peut faire** : rechercher un aliment, le consommer, sauvegarder.
- **Données utilisées** : `NutritionDatabase` + `NutritionService`.

## Objectifs nutritionnels — `pages/nutrition/nutrition_goals_page.dart`
- **À quoi ça sert** : régler tes objectifs (calories, macros).
- **Ce qu’on voit** : champs numériques et bouton sauvegarder.
- **Ce qu’on peut faire** : modifier puis enregistrer.
- **Données utilisées** : `NutritionService`.

## Historique nutrition — `pages/nutrition/nutrition_history_page.dart`
- **À quoi ça sert** : consulter les repas passés + stats semaine.
- **Ce qu’on voit** : onglets (récent, stats, semaine).
- **Ce qu’on peut faire** : supprimer un aliment, changer de période.
- **Données utilisées** : `NutritionService` + `NutritionDatabase`.

## Préférences alimentaires (onglets) — `pages/nutrition/meal_selection_page.dart`
- **À quoi ça sert** : choisir tes types de repas, protéines, lipides, diète, paramètres.
- **Ce qu’on voit** : onglets + cartes de sélection.
- **Ce qu’on peut faire** : cocher les préférences et sauvegarder.
- **Données utilisées** : `SharedPreferences`.

## Sélection d’aliments de base — `pages/nutrition/select_foods_page.dart`
- **À quoi ça sert** : choisir des aliments rapides depuis l’inventaire.
- **Ce qu’on voit** : barre de recherche + liste filtrée.
- **Ce qu’on peut faire** : sélectionner/désélectionner, valider la liste.
- **Données utilisées** : ingrédients de l’inventaire.

## Dialogue configuration repas — `pages/nutrition/meal_config_dialog.dart`
- **À quoi ça sert** : choisir nombre de personnes + repas par jour.
- **Ce qu’on voit** : sliders.
- **Ce qu’on peut faire** : régler les paramètres et valider.
- **Données utilisées** : valeurs temporaires (retournées au parent).

---

# Recettes

## Générateur IA — `pages/recipes/generateur_ia.dart`
- **À quoi ça sert** : générer des recettes avec l’IA.
- **Ce qu’on voit** : sélection ingrédients, modes (strict/flexible/libre), résultats.
- **Ce qu’on peut faire** : générer, partager, sauvegarder, ajouter à l’épicerie.
- **Données utilisées** : inventaire, préférences, `RecipeDeductionService`, `NutritionService`, règles de régimes.

## Recettes enregistrées — `pages/recipes/recettes_enregistrees_page.dart`
- **À quoi ça sert** : liste des recettes sauvegardées.
- **Ce qu’on voit** : titres + détails (calories si trouvées).
- **Ce qu’on peut faire** : ouvrir une recette, comptabiliser, supprimer.
- **Données utilisées** : `SharedPreferences` (recettes stockées).

## Préférences recettes — `pages/recipes/preferences_page.dart`
- **À quoi ça sert** : choisir diète, protéines, allergènes, complexité.
- **Ce qu’on voit** : sections + dropdowns + checkboxes.
- **Ce qu’on peut faire** : régler et sauvegarder.
- **Données utilisées** : `SharedPreferences`.

## Historique des déductions — `pages/recipes/deduction_history_page.dart`
- **À quoi ça sert** : voir les ingrédients déduits après avoir cuisiné.
- **Ce qu’on voit** : liste des déductions (date, portions).
- **Ce qu’on peut faire** : annuler une déduction, vider l’historique.
- **Données utilisées** : `RecipeDeductionService`.

## Ingrédients exclus — `pages/recipes/excluded_ingredients_page.dart`
- **À quoi ça sert** : liste noire d’ingrédients.
- **Ce qu’on voit** : recherche + liste.
- **Ce qu’on peut faire** : ajouter, supprimer, filtrer.
- **Données utilisées** : `SharedPreferences`.

## Règles de diète — `pages/recipes/diet_rules_engine.dart`
- **À quoi ça sert** : règles de génération pour chaque régime (Keto, Vegan, etc.).
- **Ce qu’on voit** : invisible (logique interne).
- **Ce qu’on peut faire** : rien directement, utilisé par l’IA.

---

# Liste d’épicerie

## Liste d’épicerie — `pages/shopping/shopping_list_page.dart`
- **À quoi ça sert** : créer, afficher et partager des listes.
- **Ce qu’on voit** : listes sauvegardées + catégories d’items.
- **Ce qu’on peut faire** : générer, cocher, partager, supprimer.
- **Données utilisées** : `SharedPreferences` + génération IA.

---

# Notes utiles
- Les préférences et listes sont **stockées localement** via `SharedPreferences`.
- La nutrition utilise `NutritionService` + `NutritionDatabase`.
- Les guides contextuels viennent de `PageGuideWidget`.

---

# Glossaire
- **SharedPreferences** : petit coffre local pour sauvegarder des valeurs simples (texte, nombres, listes).
- **NutritionService** : service qui lit/écrit les repas consommés et les objectifs.
- **NutritionDatabase** : base locale des aliments et valeurs nutritionnelles.
- **RecipeDeductionService** : retire automatiquement des ingrédients de l’inventaire après une recette.
- **PageGuideWidget** : système de bouton “?” pour afficher un guide rapide.

---

# FAQ
- **Pourquoi je ne vois pas mes aliments?**  
  Vérifie que tu es sur le bon inventaire (Frigo / Garde‑manger / Épices) et que tu as sauvegardé l’ajout.
- **Pourquoi mes calories sont à 0?**  
  Tu n’as peut‑être pas encore ajouté d’aliments pour la date sélectionnée.
- **Pourquoi l’IA ne respecte pas un ingrédient?**  
  Assure‑toi que tes préférences (diète, allergènes, exclusions) sont bien sauvegardées.
- **Où sont sauvegardées mes données?**  
  Localement sur l’appareil via `SharedPreferences`.

---

# Captures d’écran
Ajoute ici tes images (exemples) :
- `docs/screenshots/01-accueil.png` — Écran d’accueil
- `docs/screenshots/02-inventaire.png` — Inventaire
- `docs/screenshots/03-generateur-ia.png` — Générateur IA
- `docs/screenshots/04-nutrition.png` — Analyse nutritionnelle
- `docs/screenshots/05-epicerie.png` — Liste d’épicerie

