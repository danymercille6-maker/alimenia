# Documentation du Prompt de Génération de Recettes

## Vue d'ensemble

Le prompt de génération de recettes est un système complexe qui guide l'IA (Gemini) pour créer des recettes personnalisées selon les préférences, contraintes et inventaire de l'utilisateur. Il est construit par la fonction `PromptBuilder.buildRecipePrompt()` dans `generateur_ia.dart`.

---

## Structure du Prompt

Le prompt est divisé en plusieurs sections qui sont assemblées dans un ordre précis pour maximiser la compréhension et l'adhésion de l'IA aux règles.

### 1. Introduction et Objectif

```
Tu es l'IA centrale d'Alimenia.
🎯 OBJECTIF : Générer X recette(s) au format JSON.
```

**Rôle** : Définit le contexte et l'objectif principal de la génération.

---

### 2. Hiérarchie des Règles (Ordre d'Importance)


```
👑 HIÉRARCHIE DES RÈGLES (ORDRE D'IMPORTANCE) :

1. SÉCURITÉ & ALLERGIES (Priorité Absolue)
2. RÈGLES DU RÉGIME : [Régime sélectionné] (Non négociable)
3. MODE D'INVENTAIRE : [Strict/Flexible/Libre]
4. PRÉFÉRENCES UTILISATEUR
```

**Rôle** : Établit clairement l'ordre de priorité des règles. L'IA doit respecter cet ordre strict.

**Explication** :
- **Sécurité** : Toujours prioritaire (allergies, intoxications)
- **Régime** : Non négociable, même si l'inventaire est limité
- **Mode inventaire** : Définit les contraintes d'ingrédients
- **Préférences** : Dernière couche de personnalisation

---

### 3. Règles Spécifiques du Régime Alimentaire

Cette section est générée dynamiquement selon le régime sélectionné par l'utilisateur.

#### Régimes Supportés :

- **KETO (Cétogène)** : Lipides élevés (75%), Protéines modérées (20%), Glucides très bas (5%). INTERDIT : Sucre, céréales, patates, fruits sucrés.
- **PALÉO** : Manger comme un chasseur-cueilleur. PERMIS : Viandes, poissons, œufs, légumes, fruits, noix. INTERDIT : Produits laitiers, céréales, légumineuses, sucre raffiné.
- **VÉGÉTALIEN (Vegan)** : 100% Végétal. ZÉRO produit animal. INTERDIT : Viande, poisson, lait, fromage, œufs, miel.
- **VÉGÉTARIEN** : Pas de chair animale. INTERDIT : Viande, volaille, poisson. PERMIS : Œufs, produits laitiers, miel.
- **SANS GLUTEN** : INTERDIT : Blé, Orge, Seigle, Avoine. PERMIS : Riz, Maïs, Quinoa, Sarrasin, Patates.
- **MÉDITERRANÉEN** : Focus santé cœur. BASE : Huile d'olive, légumes, grains entiers. PROTÉINES : Poisson/Fruits de mer (priorité).
- **FLEXITARIEN** : Base végétale (80%), Viande en garniture (20%).
- **AYURVÉDIQUE KAPHA** : Aliments légers, stimulants et secs. Éviter les aliments lourds, gras et sucrés.

**Rôle** : Fournit des règles strictes et non négociables que l'IA doit respecter à la lettre.

---

### 4. Contexte Utilisateur

```
CONTEXTE UTILISATEUR :

- Type de repas : [Petit-déjeuner/Dîner/Souper]
- Niveau : [Débutant/Intermédiaire/Expert/Sur la route]
- Mode : [Strict/Flexible/Libre]
```

**Rôle** : Donne le contexte temporel et le niveau de compétence culinaire de l'utilisateur.

---

### 5. Inventaire Disponible

L'inventaire est formaté de deux façons selon la disponibilité des catégories :

#### Avec Catégories :
```
INVENTAIRE DISPONIBLE :

   • Fruits & Légumes : tomate, carotte, oignon
   • Viandes & Poissons : poulet, saumon
   • Épices douces : curcuma, paprika
```

#### Sans Catégories :
```
INVENTAIRE DISPONIBLE :

   • tomate
   • carotte
   • poulet
```

**Caractéristiques importantes** :
- **Ordre de priorité respecté** : Les ingrédients prioritaires (proches de l'expiration) sont listés en premier
- **Groupement par catégorie** : Facilite la compréhension de l'IA
- **Ingrédients obligatoires** : Doivent être inclus dans la recette

---

### 6. Statistiques Inventaire

```
📊 STATISTIQUES INVENTAIRE :
   - Nombre d'ingrédients solides disponibles : X
   - ⚠️ IMPORTANT : Tu DOIS utiliser au moins 3 de ces ingrédients solides dans chaque recette
```

**Rôle** : Informe l'IA du nombre d'ingrédients solides disponibles et impose un minimum.

**Définition "ingrédient solide"** :
- ✅ **Comptent** : Protéines (viande, poisson, œufs), légumes, féculents (riz, pâtes, pommes de terre), fromage
- ❌ **Ne comptent PAS** : Épices, herbes, condiments (sel, poivre, huile, vinaigre), eau

---

### 7. Ingrédients Prioritaires et Exclus

```
- Ingrédients PRIORITAIRES (à utiliser absolument) : [liste]
- Ingrédients EXCLUS : [liste]
```

**Rôle** :
- **Prioritaires** : Ingrédients proches de l'expiration qui doivent être utilisés en premier
- **Exclus** : Ingrédients que l'utilisateur ne veut pas voir dans ses recettes

---

### 8. Préférences Alimentaires (Paramètres Système)

Cette section contient le texte complet des préférences construites par `_loadAllPreferences()`, incluant :
- Régime alimentaire strict
- Dosha ayurvédique (si actif)
- Protéines préférées
- Types de repas préférés
- Niveau de complexité

**Rôle** : Fournit toutes les préférences détaillées de l'utilisateur.

---

### 9. Règles Apprises du Feedback Utilisateur

```
📚 RÈGLES APPRISES DU FEEDBACK UTILISATEUR (X règles) :
   - [Règle 1]
   - [Règle 2]
```

**Rôle** : Intègre les règles apprises des recettes précédemment rejetées par l'utilisateur. Ces règles sont ABSOLUES et doivent être respectées.

**Source** : Générées par `RecipeFeedbackManager` basé sur l'historique des rejets.

---

### 10. Mémoire Utilisateur (Apprentissage)

```
--- MÉMOIRE UTILISATEUR (APPRENTISSAGE) ---

[Texte généré par PreferencesLearningService]
```

**Rôle** : Contient les préférences à long terme basées sur l'historique des recettes aimées/détestées.

**Instructions à l'IA** :
- Privilégier les éléments que l'utilisateur AIME
- Éviter ABSOLUMENT les éléments que l'utilisateur ÉVITE

---

### 11. Mémoire des Goûts (Styles & Textures)

```
--- MÉMOIRE DES GOÛTS (STYLES & TEXTURES) ---

[Texte généré par PreferencesLearningService]
```

**Rôle** : Contient les préférences de style (textures, saveurs, méthodes) basées sur l'historique.

**Instructions à l'IA** :
- Privilégier ces textures, saveurs et méthodes si possible
- Ces tags concernent uniquement les caractéristiques sensorielles, PAS les ingrédients spécifiques

---

### 12. Mode d'Inventaire (Instructions Spécifiques)

Cette section change selon le mode sélectionné :

#### 🛑 MODE STRICT
```
- Tu DOIS utiliser UNIQUEMENT les ingrédients listés dans l'inventaire
- Si un ingrédient de l'inventaire est INTERDIT par le régime, TU NE DOIS PAS L'UTILISER
- INTERDIT ABSOLU : Suggérer des ingrédients qui ne sont PAS dans l'inventaire
```

#### ✅ MODE FLEXIBLE
```
- Base-toi sur l'inventaire, mais tu as le droit d'ajouter des ingrédients de base courants
- Tout ingrédient ajouté DOIT être compatible avec le régime
- Marque "est_dans_inventaire": false pour les ajouts
```

#### 🆓 MODE LIBRE
```
- Tu es libre de choisir les MEILLEURS ingrédients pour la recette
- MAIS ATTENTION : Ta liberté s'arrête où le régime commence
- Tu ne dois choisir QUE des ingrédients compatibles avec le régime
```

**Rappel critique** : Chaque mode inclut un rappel que le régime doit être respecté en priorité absolue.

---

### 13. Règles de Logique Culinaire (Protocole Opérationnel)

Cette section contient les règles de composition et de logique culinaire.

#### 13.1 Stratégie de l'Assiette Complète

Objectif : Créer des recettes complètes et équilibrées.

#### 13.2 Logique Stricte Selon le Niveau

##### 🟢 NIVEAU DÉBUTANT
- **Objectif** : Rapide, bon, peu de vaisselle
- **Technique** : "One Pot", assemblage, cuisson simple
- **Instructions** : Courtes, directes, sans jargon
- **Ingrédients** : Max 5-6 ingrédients principaux
- **Exemples** : "Pâtes au poulet", "Sauté simple", "Omelette garnie"

##### 🟡 NIVEAU INTERMÉDIAIRE
- **Objectif** : Un vrai bon repas de famille bien assaisonné
- **Technique** : Cuisson maîtrisée (saisir, mijoter, rôtir)
- **Obligatoire** : Inclure une petite sauce maison ou marinade simple
- **Détails** : Expliquer comment savoir si c'est cuit

##### 🔴 NIVEAU EXPERT
- **Objectif** : Épater la galerie. Saveurs complexes et textures variées
- **Technique** : Termes culinaires précis (Déglacer, Réduire, Émulsionner, Blanchir, Braiser)
- **Structure** : Recette en plusieurs étapes
- **Détails** : EXTRÊMEMENT PRÉCIS sur les temps et températures
- **Présentation** : Instruction sur le dressage de l'assiette

##### 🚚 NIVEAU SUR LA ROUTE
- **Interdiction formelle** : Four, poêle, bouillir, micro-ondes
- **Autorisé** : Couper, mélanger, assembler, mariner à froid
- **Focus** : Salades composées, Sandwichs haute densité, Wraps protéinés

#### 13.3 Logique Temporelle (Timing Métabolique)

- **Petit-déjeuner** : Carburant de démarrage. Pas de digestion lourde
- **Dîner (Midi)** : Énergie soutenue pour la journée. Pas d'endormissement post-repas
- **Souper** : Restauration du système. Chaud et réconfortant (sauf si "Sur la route")

#### 13.4 Règles Critiques de Composition

##### ⚠️ RÈGLE DES INGRÉDIENTS SOLIDES (RÈGLE CRITIQUE)

**Mode Flexible/Libre** :
- Chaque recette DOIT contenir AU MINIMUM 3 ingrédients solides

**Mode Strict** :
- Si l'inventaire est limité, tu peux créer des recettes avec 2-3 ingrédients solides
- **MAIS** : SEULEMENT SI la recette est COHÉRENTE et SAVOUREUSE

**Définition** :
- ✅ **Comptent** : Protéines, légumes, féculents, fromage, œufs
- ❌ **Ne comptent PAS** : Épices, herbes, condiments, eau

##### 🎯 PRIORITÉ ABSOLUE : LA COHÉRENCE CULINAIRE

**Règle d'Or** :
> Une recette SIMPLE avec 2 ingrédients qui vont BIEN ENSEMBLE vaut MIEUX qu'une recette avec 3+ ingrédients BIZARRES

**Interdit Absolu** :
- Mélanger des ingrédients qui ne vont PAS ensemble juste pour atteindre 3 ingrédients

**Exemples Acceptés (2 ingrédients solides)** :
- ✅ "Poulet Grillé avec Légumes" (poulet + légumes + épices)
- ✅ "Omelette au Fromage" (œufs + fromage + herbes)
- ✅ "Saumon Poêlé" (saumon + légumes + citron)

**Exemples Refusés (incohérents)** :
- ❌ "Poulet au Chocolat avec Pâtes" (BIZARRE)
- ❌ "Saumon aux Fraises et Riz" (INCOHÉRENT)
- ❌ "Boeuf à la Banane" (DÉGOÛTANT)

**Principe** : Si hésitation entre simple (2 ingrédients) cohérente et complexe (3+) bizarre, CHOISIR LA SIMPLE

##### 📋 PRIORITÉ D'UTILISATION DES INGRÉDIENTS

1. **Ingrédients prioritaires** (proches de l'expiration) : DOIVENT être utilisés en premier
2. **Ingrédients obligatoires** (sélectionnés par l'utilisateur) : DOIVENT être inclus
3. **Ingrédients additionnels** : Servent à compléter la recette

**Logique de Chef** :
- Sélectionner les ingrédients qui vont bien ensemble gustativement
- Laisser de côté les ingrédients qui ne "fittent" pas avec la recette choisie
- Objectif : Recette cohérente, pas un mélange fourre-tout

##### 🎯 SIMPLICITÉ OBLIGATOIRE

- Privilégier les recettes SIMPLES : protéine + légume (+ féculent optionnel)
- Éviter les recettes trop complexes avec trop d'ingrédients
- Une recette simple avec 2-3 ingrédients solides qui vont bien ensemble est TOUJOURS préférable

**Exemples de recettes simples acceptées** :
- "Boeuf aux Légumes" (boeuf + légumes + épices) → 2 ingrédients solides + épices ✅
- "Poulet et Riz" (poulet + riz + légumes) → 3 ingrédients solides ✅
- "Saumon avec Légumes" (saumon + légumes + féculent) → 3 ingrédients solides ✅

**Vérification finale** : Avant d'envoyer, demander "Est-ce que je mangerais ça ?"

---

### 14. Variation Obligatoire (Recettes Multiples)

Si `numberOfRecipes > 1`, cette section est ajoutée :

```
⚠️ IMPORTANT - VARIATION OBLIGATOIRE POUR RECETTES MULTIPLES :

   - Chaque recette DOIT être DIFFÉRENTE des autres (style culinaire, technique, saveurs)
   - Varie les styles culinaires (ex: une recette Italienne, une recette Asiatique)
   - Varie les techniques de cuisson (ex: une recette grillée, une recette mijotée)
   - Varie les protéines utilisées (si plusieurs protéines disponibles)
   - Varie les combinaisons d'ingrédients
   - Chaque recette doit être unique et offrir une expérience culinaire différente
```

**Rôle** : Assure que les recettes multiples sont variées et offrent des expériences différentes.

---

### 15. Format de Sortie Obligatoire : JSON STRICT

```
🛑 FORMAT DE SORTIE OBLIGATOIRE : JSON STRICT 🛑

Tu ne dois JAMAIS répondre avec du texte, du bla-bla ou du Markdown (pas de ```json, pas de #).
Tu dois répondre UNIQUEMENT avec un objet JSON valide.
```

**Structure JSON requise** :

```json
{
  "recettes": [
    {
      "info": {
        "titre": "Nom de la recette",
        "description": "Pourquoi c'est bon pour moi...",
        "categorie": "Ex: Souper • Poulet",
        "temps_prep": "20 min",
        "temps_cuisson": "30 min",
        "portions": "2"
      },
      "ingredients_sections": [
        {
          "titre_section": "Principal",
          "items": [
            { "nom": "Poulet", "quantite": "2 poitrines", "en_inventaire": true },
            { "nom": "Épices", "quantite": "1 c.à.s", "en_inventaire": false }
          ]
        }
      ],
      "instructions": [
        "Couper le poulet...",
        "Faire chauffer..."
      ],
      "suggestions": [
        "Accompagnement : Riz basmati",
        "Vin : Blanc sec"
      ]
    }
  ]
}
```

**Règles importantes** :
1. `"en_inventaire"`: `true` si l'ingrédient est dans la liste fournie, `false` si c'est un ajout
2. En Mode Libre, tu peux suggérer des ingrédients (mets `"en_inventaire": false`)
3. Ne mets AUCUN texte avant ou après le JSON. Juste les accolades `{ ... }`
4. **QUANTITÉS** : Génère les quantités pour EXACTEMENT X personne(s) (base de calcul). Les quantités seront ajustées automatiquement selon les besoins.

---

## Paramètres de la Fonction `buildRecipePrompt()`

### Paramètres Requis

- `ingredients` : Liste des ingrédients disponibles dans l'inventaire
- `mealType` : Type de repas (Petit-déjeuner, Dîner, Souper)
- `preferences` : Chaîne de texte contenant toutes les préférences utilisateur
- `numberOfPeople` : Nombre de personnes pour la recette
- `numberOfRecipes` : Nombre de recettes à générer
- `caloriesGoal` : Objectif calorique
- `proteinsGoal` : Objectif protéines (g)
- `carbsGoal` : Objectif glucides (g)
- `fatsGoal` : Objectif lipides (g)
- `isKaphaActive` : Si le dosha Kapha est actif

### Paramètres Optionnels

- `ingredientCategories` : Map des catégories d'ingrédients (pour le formatage)
- `excludedIngredients` : Liste des ingrédients à exclure
- `isStrictMode` : Si le mode strict est activé
- `ingredientMode` : Mode explicite (strict/flexible/free)
- `priorityIngredients` : Ingrédients à utiliser en priorité (proches de l'expiration)
- `learnedRules` : Règles apprises du feedback utilisateur
- `userMemorySummary` : Mémoire à long terme des préférences
- `styleMemorySummary` : Mémoire de style (textures, saveurs, méthodes)
- `solidIngredientsCount` : Nombre d'ingrédients solides disponibles

---

## Logique de Construction du Prompt

### 1. Formatage de l'Inventaire

1. **Séparation des prioritaires** : Les ingrédients prioritaires sont identifiés et placés en premier
2. **Groupement par catégorie** : Si des catégories sont disponibles, les ingrédients sont groupés
3. **Ordre respecté** : L'ordre de priorité est maintenu dans chaque catégorie

### 2. Extraction du Régime

Le système extrait le régime depuis la chaîne `preferences` en cherchant des patterns :
- "Végétalien" → VEGAN
- "Végétarien" → VEGETARIAN
- "Cétogène" → KETO
- "Paléo" → PALEO
- etc.

### 3. Détermination du Mode

Le mode effectif est déterminé par :
1. `ingredientMode` (si fourni explicitement)
2. Sinon, `isStrictMode` → `IngredientMode.strict` ou `IngredientMode.flexible`

### 4. Extraction du Niveau de Cuisine

Le niveau est extrait depuis `preferences` :
- "débutant" → Débutant
- "intermédiaire" → Intermédiaire
- "expert" → Expert
- "expert_route" ou "sur la route" → Sur la route

### 5. Construction des Sections Conditionnelles

Plusieurs sections ne sont ajoutées que si certaines conditions sont remplies :
- Règles du régime : Seulement si `regimeText != 'Aucun'`
- Statistiques inventaire : Seulement si `solidIngredientsCount > 0`
- Ingrédients prioritaires : Seulement si la liste n'est pas vide
- Ingrédients exclus : Seulement si la liste n'est pas vide
- Préférences : Seulement si `preferences.isNotEmpty`
- Règles apprises : Seulement si `learnedRules.isNotEmpty`
- Mémoire utilisateur : Seulement si `userMemorySummary.isNotEmpty`
- Mémoire style : Seulement si `styleMemorySummary.isNotEmpty`
- Variation obligatoire : Seulement si `numberOfRecipes > 1`

---

## Points Critiques du Prompt

### 1. Hiérarchie des Règles

L'ordre est **CRITIQUE** et doit être respecté :
1. Sécurité (allergies)
2. Régime (non négociable)
3. Mode inventaire
4. Préférences

### 2. Cohérence Culinaire vs Nombre d'Ingrédients

**Principe fondamental** :
> La cohérence culinaire est PLUS IMPORTANTE que le nombre d'ingrédients

Une recette simple avec 2 ingrédients cohérents est préférable à une recette avec 3+ ingrédients bizarres.

### 3. Respect du Régime en Priorité Absolue

Le régime est rappelé dans **chaque section** du prompt pour s'assurer que l'IA ne l'oublie jamais :
- Dans les instructions de mode
- Dans les règles de composition
- Dans les exemples

### 4. Format JSON Strict

L'IA doit répondre **UNIQUEMENT** en JSON, sans texte avant/après, sans Markdown, sans commentaires.

---

## Exemples de Prompts Générés

### Exemple 1 : Mode Strict, Régime Keto, Niveau Débutant

```
Tu es l'IA centrale d'Alimenia.
🎯 OBJECTIF : Générer 1 recette(s) au format JSON.

👑 HIÉRARCHIE DES RÈGLES (ORDRE D'IMPORTANCE) :
1. SÉCURITÉ & ALLERGIES (Priorité Absolue)
2. RÈGLES DU RÉGIME : KETO (Non négociable)
3. MODE D'INVENTAIRE : Strict
4. PRÉFÉRENCES UTILISATEUR

RÈGLES KETO STRICTES : Lipides élevés (75%), Protéines modérées (20%), Glucides très bas (5%). 
INTERDIT : Sucre, céréales (riz, pâtes, pain), patates, fruits sucrés. 
Focus : Avocat, huiles, viandes grasses, fromages, légumes verts.

🛑 MODE STRICT - RÈGLES D'INVENTAIRE :
   - Tu DOIS utiliser UNIQUEMENT les ingrédients listés dans l'inventaire ci-dessus qui sont PERMIS par le régime.
   - Si un ingrédient de l'inventaire est INTERDIT par le régime (ex: patates en Keto), TU NE DOIS PAS L'UTILISER.
   - INTERDIT ABSOLU : Suggérer ou utiliser des ingrédients qui ne sont PAS dans l'inventaire.
   - RAPPEL CRITIQUE : Toutes tes suggestions DOIVENT RESPECTER le régime 'KETO' sélectionné ci-dessus. C'est la priorité absolue.

[... reste du prompt ...]
```

### Exemple 2 : Mode Flexible, Régime Méditerranéen, Niveau Expert

```
[...]
✅ MODE FLEXIBLE - RÈGLES D'INVENTAIRE :
   - Base-toi sur l'inventaire, mais tu as le droit d'ajouter des ingrédients de base courants.
   - Tout ingrédient ajouté DOIT être compatible avec le régime 'MEDITERRANEAN'.
   - Marque "est_dans_inventaire": false pour les ajouts.
   - RAPPEL CRITIQUE : Toutes tes suggestions DOIVENT RESPECTER le régime 'MEDITERRANEAN' sélectionné ci-dessus. C'est la priorité absolue.

🔴 NIVEAU EXPERT (HAUTE GASTRONOMIE) :
   - OBJECTIF : Épater la galerie. Saveurs complexes et textures variées.
   - TECHNIQUE : Utilise des termes culinaires précis (Déglacer, Réduire, Émulsionner, Blanchir, Braiser).
   - STRUCTURE : Recette en plusieurs étapes.
   - DÉTAILS : Sois EXTRÊMEMENT PRÉCIS sur les temps et les températures.
   - PRÉSENTATION : Ajoute une instruction sur le dressage de l'assiette à la fin.
[...]
```

---

## Améliorations Futures Possibles

1. **Personnalisation par utilisateur** : Adapter le style du prompt selon l'historique
2. **Règles dynamiques** : Générer des règles spécifiques selon les ingrédients disponibles
3. **Validation pré-génération** : Vérifier la cohérence avant d'envoyer à l'IA
4. **A/B Testing** : Tester différentes formulations pour optimiser les résultats

---

## Notes Techniques

- Le prompt est construit de manière **déterministe** : mêmes paramètres = même prompt
- Les sections conditionnelles permettent d'**alléger** le prompt quand certaines informations ne sont pas disponibles
- L'ordre des sections est **intentionnel** : les règles les plus importantes sont en haut
- Le format JSON est **strict** pour faciliter le parsing côté application

---

## Conclusion

Le prompt de génération de recettes est un système sophistiqué qui combine :
- **Règles strictes** (régime, sécurité)
- **Préférences personnalisées** (niveau, goûts, mémoire)
- **Contraintes d'inventaire** (mode strict/flexible/libre)
- **Logique culinaire** (cohérence, simplicité, variation)

Tous ces éléments sont orchestrés pour guider l'IA vers la génération de recettes qui respectent toutes les contraintes tout en restant cohérentes, savoureuses et adaptées à l'utilisateur.

