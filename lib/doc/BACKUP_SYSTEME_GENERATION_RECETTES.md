# Backup — Système de génération des recettes (Alimentia)

Ce document est une sauvegarde fonctionnelle du système de génération de recettes tel qu’il est
actuellement implémenté dans le projet. Il consolide la logique, les sources et les points d’entrée,
et sert de référence rapide pour maintenance, migration ou audit.

## Portée

- Génération IA (prompt, appels API, parsing JSON).
- Sélection et priorisation des ingrédients (inventaire + préférences).
- Contraintes régime / mode d’inventaire / cohérence culinaire.
- Ajustements portions et validation des quantités.
- Apprentissage (feedback + mémoire de goûts).
- Déduction automatique des ingrédients après cuisson.

## Fichiers clés (source de vérité)

- `lib/pages/recipes/generateur_ia.dart`
  - Modèles de données recette, construction du prompt, appel Gemini, parsing JSON,
    validation des quantités, ajustement portions, gestion accompagnement.
- `lib/services/recipe_feedback_manager.dart`
  - Apprentissage des rejets et génération de règles d’évitement.
- `lib/services/preferences_learning_service.dart`
  - Mémoire à long terme (tags aimés/évités) + mémoire de style.
- `lib/services/recipe_deduction_service.dart`
  - Déduction auto des ingrédients dans l’inventaire.
- `lib/services/menu_planner_service.dart`
  - Estimation de repas possibles / historique de recettes.
- Documentation détaillée existante :
  - `PROMPT_GENERATEUR_RECETTES.md`
  - `lib/doc/prompt_recettes.md`
  - `lib/doc/LOGIQUE_MAGIQUE_ALIMENTIA.md`
  - `lib/doc/GENERATEUR_BUILD_CONTEXT.md`

## Flux principal (vue d’ensemble)

1. L’utilisateur choisit mode d’inventaire, préférences, type de repas, etc.
2. L’app charge inventaire + préférences + exclusions + mémoire (feedback & goûts).
3. Les ingrédients sont triés par priorité (expiration, obligatoires, additionnels).
4. Construction du prompt IA (régime + règles + inventaire + préférences).
5. Appel Gemini → réponse JSON → parsing robustifié.
6. Validation et correction des quantités → ajustement portions/jours.
7. Affichage des recettes et, si demandé, image DALL‑E.
8. Si l’utilisateur “cuisine”, déduction automatique des ingrédients.

## Génération IA — points techniques

### Service IA (Gemini + DALL‑E)

Emplacement : `lib/pages/recipes/generateur_ia.dart` (classe `AIService`).

- Endpoint Gemini : `https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent`
- Clé requise : `GEMINI_API_KEY` (dans `.env`)
- Gestion des erreurs : 429 (retry), 400 (prompt trop long), 403 (clé invalide)
- DALL‑E (optionnel) : `https://api.openai.com/v1/images/generations` + `OPENAI_API_KEY`

### Prompt IA (construction)

Emplacement : `PromptBuilder.buildRecipePrompt()` dans `lib/pages/recipes/generateur_ia.dart`.

Principes structurants :

- Hiérarchie stricte des règles (sécurité → inventaire → régime → préférences).
- Mode d’inventaire : strict / flexible / libre.
- Règles culinaires (cohérence avant quantité).
- Exigences JSON strictes (pas de texte hors JSON).
- Règles apprises (feedback) + mémoire utilisateur + mémoire de style.
- Règles de portions maximales pour empêcher des quantités absurdes.

Référence documentaire : `PROMPT_GENERATEUR_RECETTES.md` et `lib/doc/prompt_recettes.md`.

### Sélection des ingrédients

Dans `_generateRecipe()` :

- Ingrédients prioritaires (proches expiration) ajoutés en premier.
- Ingrédients obligatoires (aliments sélectionnés).
- Ingrédients additionnels pour compléter.
- En mode strict : filtrage pour conserver uniquement les items présents en inventaire.
- Filtre “protéines autorisées” appliqué hors mode libre.
- Compte des ingrédients solides injecté au prompt.

### Validation de la compatibilité régime/inventaire

Dans `_generateRecipe()` :

- Vérifie incompatibilités régime vs inventaire (bloque ou avertit en mode strict).
- Avertissement si inventaire limité (2–3 solides max).

## Parsing et post‑traitement des recettes

Dans `generateur_ia.dart` :

- Nettoyage JSON (extraction entre `{` et `}`).
- Parsing tolérant aux formats (objet unique, tableau, `recettes`).
- Normalisation des sections d’ingrédients, instructions, suggestions.
- Suppression mélange d’œufs avec autre protéine (hors petit‑déj).
- Accompagnement obligatoire si plat principal incomplet.
- Validation des quantités absurdes avant multiplicateur.

## Ajustement des portions

L’IA génère une base fixe de 2 personnes. Ensuite :

- `Quantité = (Base) × (nbPersonnes / 2) × nbJours`
- `nbJours` vient de `recipe_days_count` (SharedPreferences).
- Adaptation nutritionnelle par type de repas si option active.

## Apprentissage et mémoire (feedback)

### Rejets de recettes

Fichier : `lib/services/recipe_feedback_manager.dart`

- Enregistre les rejets (titre, raison, ingrédients, type repas).
- Extrait des patterns (ex: soupe sans solide, eau + épices, etc.).
- Génère jusqu’à 4 règles courtes injectées dans le prompt.

### Mémoire des préférences

Fichier : `lib/services/preferences_learning_service.dart`

- Tags aimés/évités (20 max) → résumé injecté au prompt.
- Mémoire de style (textures, méthodes, saveurs) → résumé séparé.

## Déduction automatique d’inventaire

Fichier : `lib/services/recipe_deduction_service.dart`

Logique principale :

- Parsing intelligent des quantités (g, kg, ml, L, tasse, unités).
- Ratio basé sur portions réellement cuisinées.
- Matching flou (accents, pluriels, casse, mots partiels).
- Conversions d’unités basiques (kg↔g, L↔ml, tasse↔ml).
- Historique de déduction + possibilité d’annuler.

## Paramètres persistés (SharedPreferences)

Clés notables :

- `GEMINI_API_KEY` / `OPENAI_API_KEY` via `.env`
- `excluded_ingredients`
- `recipe_days_count`
- `recipe_deduction_history`
- `recipe_feedback_memory`
- `preferences_learning_*`

## Points de contrôle / risques connus

- Prompt très long → risque de 400 (prompt trop long).
- Strict mode : blocage si inventaire incompatible avec régime.
- JSON non conforme → parsing échoue → message d’erreur.
- Quantités absurdes → corrigées avant multiplicateur.

## Références rapides (extraits utiles)

- Appel IA : `AIService.generateRecipe()`
- Prompt : `PromptBuilder.buildRecipePrompt()`
- Déduction : `RecipeDeductionService.deductRecipeIngredients()`
- Feedback : `RecipeFeedbackManager.getLearnedRules()`
- Mémoire : `PreferencesLearningService.getProfileSummary()`

---

Backup généré automatiquement pour l’équipe. Si besoin d’une sauvegarde
plus exhaustive (ex: copie complète du prompt), voir :
`PROMPT_GENERATEUR_RECETTES.md` et `lib/doc/prompt_recettes.md`.
# Backup — Système de génération des recettes (Alimentia)

Ce document est une sauvegarde fonctionnelle du système de génération de recettes tel qu’il est
actuellement implémenté dans le projet. Il consolide la logique, les sources et les points d’entrée,
et sert de référence rapide pour maintenance, migration ou audit.

## Portée

- Génération IA (prompt, appels API, parsing JSON).
- Sélection et priorisation des ingrédients (inventaire + préférences).
- Contraintes régime / mode d’inventaire / cohérence culinaire.
- Ajustements portions et validation des quantités.
- Apprentissage (feedback + mémoire de goûts).
- Déduction automatique des ingrédients après cuisson.

## Fichiers clés (source de vérité)

- `lib/pages/recipes/generateur_ia.dart`
  - Modèles de données recette, construction du prompt, appel Gemini, parsing JSON,
    validation des quantités, ajustement portions, gestion accompagnement.
- `lib/services/recipe_feedback_manager.dart`
  - Apprentissage des rejets et génération de règles d’évitement.
- `lib/services/preferences_learning_service.dart`
  - Mémoire à long terme (tags aimés/évités) + mémoire de style.
- `lib/services/recipe_deduction_service.dart`
  - Déduction auto des ingrédients dans l’inventaire.
- `lib/services/menu_planner_service.dart`
  - Estimation de repas possibles / historique de recettes.
- Documentation détaillée existante :
  - `PROMPT_GENERATEUR_RECETTES.md`
  - `lib/doc/prompt_recettes.md`
  - `lib/doc/LOGIQUE_MAGIQUE_ALIMENTIA.md`
  - `lib/doc/GENERATEUR_BUILD_CONTEXT.md`

## Flux principal (vue d’ensemble)

1. L’utilisateur choisit mode d’inventaire, préférences, type de repas, etc.
2. L’app charge inventaire + préférences + exclusions + mémoire (feedback & goûts).
3. Les ingrédients sont triés par priorité (expiration, obligatoires, additionnels).
4. Construction du prompt IA (régime + règles + inventaire + préférences).
5. Appel Gemini → réponse JSON → parsing robustifié.
6. Validation et correction des quantités → ajustement portions/jours.
7. Affichage des recettes et, si demandé, image DALL‑E.
8. Si l’utilisateur “cuisine”, déduction automatique des ingrédients.

## Génération IA — points techniques

### Service IA (Gemini + DALL‑E)

Emplacement : `lib/pages/recipes/generateur_ia.dart` (classe `AIService`).

- Endpoint Gemini : `https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent`
- Clé requise : `GEMINI_API_KEY` (dans `.env`)
- Gestion des erreurs : 429 (retry), 400 (prompt trop long), 403 (clé invalide)
- DALL‑E (optionnel) : `https://api.openai.com/v1/images/generations` + `OPENAI_API_KEY`

### Prompt IA (construction)

Emplacement : `PromptBuilder.buildRecipePrompt()` dans `lib/pages/recipes/generateur_ia.dart`.

Principes structurants :

- Hiérarchie stricte des règles (sécurité → inventaire → régime → préférences).
- Mode d’inventaire : strict / flexible / libre.
- Règles culinaires (cohérence avant quantité).
- Exigences JSON strictes (pas de texte hors JSON).
- Règles apprises (feedback) + mémoire utilisateur + mémoire de style.
- Règles de portions maximales pour empêcher des quantités absurdes.

Référence documentaire : `PROMPT_GENERATEUR_RECETTES.md` et `lib/doc/prompt_recettes.md`.

### Sélection des ingrédients

Dans `_generateRecipe()` :

- Ingrédients prioritaires (proches expiration) ajoutés en premier.
- Ingrédients obligatoires (aliments sélectionnés).
- Ingrédients additionnels pour compléter.
- En mode strict : filtrage pour conserver uniquement les items présents en inventaire.
- Filtre “protéines autorisées” appliqué hors mode libre.
- Compte des ingrédients solides injecté au prompt.

### Validation de la compatibilité régime/inventaire

Dans `_generateRecipe()` :

- Vérifie incompatibilités régime vs inventaire (bloque ou avertit en mode strict).
- Avertissement si inventaire limité (2–3 solides max).

## Parsing et post‑traitement des recettes

Dans `generateur_ia.dart` :

- Nettoyage JSON (extraction entre `{` et `}`).
- Parsing tolérant aux formats (objet unique, tableau, `recettes`).
- Normalisation des sections d’ingrédients, instructions, suggestions.
- Suppression mélange d’œufs avec autre protéine (hors petit‑déj).
- Accompagnement obligatoire si plat principal incomplet.
- Validation des quantités absurdes avant multiplicateur.

## Ajustement des portions

L’IA génère une base fixe de 2 personnes. Ensuite :

- `Quantité = (Base) × (nbPersonnes / 2) × nbJours`
- `nbJours` vient de `recipe_days_count` (SharedPreferences).
- Adaptation nutritionnelle par type de repas si option active.

## Apprentissage et mémoire (feedback)

### Rejets de recettes

Fichier : `lib/services/recipe_feedback_manager.dart`

- Enregistre les rejets (titre, raison, ingrédients, type repas).
- Extrait des patterns (ex: soupe sans solide, eau + épices, etc.).
- Génère jusqu’à 4 règles courtes injectées dans le prompt.

### Mémoire des préférences

Fichier : `lib/services/preferences_learning_service.dart`

- Tags aimés/évités (20 max) → résumé injecté au prompt.
- Mémoire de style (textures, méthodes, saveurs) → résumé séparé.

## Déduction automatique d’inventaire

Fichier : `lib/services/recipe_deduction_service.dart`

Logique principale :

- Parsing intelligent des quantités (g, kg, ml, L, tasse, unités).
- Ratio basé sur portions réellement cuisinées.
- Matching flou (accents, pluriels, casse, mots partiels).
- Conversions d’unités basiques (kg↔g, L↔ml, tasse↔ml).
- Historique de déduction + possibilité d’annuler.

## Paramètres persistés (SharedPreferences)

Clés notables :

- `GEMINI_API_KEY` / `OPENAI_API_KEY` via `.env`
- `excluded_ingredients`
- `recipe_days_count`
- `recipe_deduction_history`
- `recipe_feedback_memory`
- `preferences_learning_*`

## Points de contrôle / risques connus

- Prompt très long → risque de 400 (prompt trop long).
- Strict mode : blocage si inventaire incompatible avec régime.
- JSON non conforme → parsing échoue → message d’erreur.
- Quantités absurdes → corrigées avant multiplicateur.

## Références rapides (extraits utiles)

- Appel IA : `AIService.generateRecipe()`
- Prompt : `PromptBuilder.buildRecipePrompt()`
- Déduction : `RecipeDeductionService.deductRecipeIngredients()`
- Feedback : `RecipeFeedbackManager.getLearnedRules()`
- Mémoire : `PreferencesLearningService.getProfileSummary()`

---

Backup généré automatiquement pour l’équipe. Si besoin d’une sauvegarde
plus exhaustive (ex: copie complète du prompt), voir :
`PROMPT_GENERATEUR_RECETTES.md` et `lib/doc/prompt_recettes.md`.

