# Logique "Magique" - Application Alimentia
## Système de Gestion Automatique : Scan → Inventaire → Recette → Mise à Jour

**Date** : Janvier 2025  
**Concept** : Flux automatique de gestion d'inventaire intelligent

---

## 🎯 Concept Principal

La "magie" d'Alimentia réside dans un flux automatique et intelligent qui permet à l'utilisateur de :

1. **Scanner** des produits → Le frigo se remplit automatiquement
2. **Cuisiner** une recette → Le frigo se met à jour automatiquement

**Objectif** : Plus besoin de gérer manuellement l'inventaire, tout se fait automatiquement !

---

## 📱 Flux Complet "Magique"

```
┌─────────────────┐
│  Scan produit   │
│  (code-barres)  │
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│  Ajout au frigo │
│  (inventaire)   │
└────────┬────────┘
         │
         ▼
┌─────────────────┐      ┌──────────────────┐
│  Inventaire     │◄─────│  Scanner plusieurs│
│  se remplit     │      │  produits         │
└────────┬────────┘      └──────────────────┘
         │
         ▼
┌─────────────────┐
│  Génération     │
│  recette IA     │
│  (basée sur     │
│   inventaire)   │
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│  Utilisateur    │
│  cuisine la     │
│  recette        │
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│  🎯 MAGIE 🎯     │
│  Déduction auto │
│  des ingrédients│
│  utilisés       │
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│  Inventaire     │
│  mis à jour     │
│  automatiquement│
└─────────────────┘
```

---

## 🔄 Étapes Détaillées

### 1. **Scan → Frigo Rempli**

#### Processus :

1. **L'utilisateur ouvre le scanner**
   - Accès via la page de gestion d'inventaire
   - Activation de la caméra pour scanner les codes-barres

2. **Scan d'un produit**
   - Détection du code-barres par la caméra
   - Lecture du code (EAN, UPC, etc.)

3. **Recherche du produit**
   - L'application cherche le produit dans une base de données
   - Si trouvé → Récupération des informations (nom, catégorie)
   - Si non trouvé → L'utilisateur peut créer le produit manuellement

4. **Ajout automatique à l'inventaire**
   - Le produit est ajouté à la catégorie appropriée :
     - **Réfrigérateur** : Produits frais, laitages, viandes
     - **Congélateur** : Produits surgelés
     - **Garde-manger** : Produits secs, conserves
     - **Épices** : Épices et assaisonnements
   - Quantité initiale définie (par défaut : 1 unité, ou quantité scannée)

5. **Mise à jour de l'interface**
   - L'inventaire se met à jour en temps réel
   - Affichage du nombre total d'ingrédients disponibles

#### Où dans le code :

- **`lib/pages/inventory/enhanced_scanner_page.dart`** : Scanner de codes-barres
- **`lib/pages/inventory/base_storage_page.dart`** : Gestion des inventaires
- **`SharedPreferences`** : Stockage des listes d'ingrédients
  - `ingredients_frigo` : Liste des ingrédients du frigo
  - `ingredients_gardemanger` : Liste du garde-manger
  - `ingredients_epices` : Liste des épices

---

### 2. **Recette → Frigo à Jour Automatiquement**

#### Processus :

**Étape A : Génération de Recette**

1. L'utilisateur accède au générateur de recettes IA
2. L'IA analyse l'inventaire actuel (ingrédients disponibles)
3. L'IA génère une recette personnalisée basée sur :
   - Les ingrédients disponibles dans l'inventaire
   - Les préférences alimentaires (Vegan, Sans Gluten, Keto, etc.)
   - Les régimes spécifiques sélectionnés
4. La recette contient :
   - Liste des ingrédients avec quantités
   - Nombre de portions
   - Instructions de préparation

**Étape B : Préparation de la Recette**

1. L'utilisateur consulte la recette générée
2. Il décide de cuisiner cette recette
3. Il clique sur "J'ai fait cette recette" ou "Cuisiner & déduire"
4. L'application demande : **"Combien de portions avez-vous préparées ?"**
   - Exemple : Recette pour 4 portions, mais l'utilisateur en fait 2

**Étape C : Déduction Automatique (LA MAGIE 🎯)**

Pour chaque ingrédient de la recette :

1. **Recherche dans l'inventaire**
   - L'application cherche l'ingrédient dans toutes les catégories d'inventaire
   - Recherche par nom (flexible, tolère les variations)

2. **Calcul de la quantité utilisée**
   - Formule : `quantité_recette × (portions_faites / portions_recette)`
   - Exemple : 
     - Recette : 500g de farine pour 4 portions
     - Portions faites : 2 portions
     - Calcul : 500g × (2/4) = **250g déduits**

3. **Déduction de l'inventaire**
   - Soustrait la quantité calculée de l'inventaire
   - Si l'ingrédient existe dans plusieurs catégories → déduit de la première trouvée
   - Gestion des unités (grammes, millilitres, unités, etc.)

4. **Gestion des cas spéciaux**
   - Si quantité insuffisante → Alerte à l'utilisateur
   - Si ingrédient non trouvé → Avertissement (mais recette quand même déduite)
   - Si quantité atteint 0 → Option de suppression ou conservation à 0

**Étape D : Mise à Jour de l'Inventaire**

1. Sauvegarde automatique de l'inventaire mis à jour
2. Mise à jour de l'interface en temps réel
3. Affichage d'un récapitulatif :
   - Ingrédients déduits avec succès
   - Ingrédients avec quantité insuffisante (avertissements)
   - Ingrédients non trouvés (avertissements)
4. Historique de déduction enregistré (date, recette, portions)

#### Où dans le code :

- **`lib/services/recipe_deduction_service.dart`** : Service principal de déduction
  - `RecipeDeductionService.deductRecipeIngredients()` : Fonction principale
  - Gestion de la déduction proportionnelle
  - Gestion des unités et conversions

- **`lib/pages/recipes/recettes_enregistrees_page.dart`** : 
  - Fonction `_cookRecette()` : Gère l'interface utilisateur
  - Dialogue pour demander les portions
  - Affichage des résultats de déduction

- **`lib/pages/recipes/deduction_history_page.dart`** : 
  - Historique des déductions effectuées
  - Consultation des déductions passées

---

## 💡 Exemple Concret

### Situation Initiale

**Inventaire :**
- Réfrigérateur : 6 œufs, 1L de lait
- Garde-manger : 500g de farine, 200g de sucre

---

### Étape 1 : Génération de Recette

L'utilisateur demande une recette à l'IA avec son inventaire actuel.

**Recette générée : "Pancakes (4 portions)"**
- 300g de farine
- 4 œufs
- 400ml de lait
- 50g de sucre

---

### Étape 2 : Cuisine de la Recette

L'utilisateur prépare la recette, mais seulement **2 portions** (la moitié).

Il clique sur "J'ai fait cette recette" et indique : **2 portions**

---

### Étape 3 : Déduction Automatique

**Calculs automatiques :**

| Ingrédient | Quantité Recette | Portions Faites | Quantité Déduite | Reste Inventaire |
|------------|------------------|-----------------|------------------|------------------|
| Farine | 300g (4 portions) | 2 portions | 300g × (2/4) = **150g** | 500g - 150g = **350g** |
| Œufs | 4 (4 portions) | 2 portions | 4 × (2/4) = **2** | 6 - 2 = **4** |
| Lait | 400ml (4 portions) | 2 portions | 400ml × (2/4) = **200ml** | 1000ml - 200ml = **800ml** |
| Sucre | 50g (4 portions) | 2 portions | 50g × (2/4) = **25g** | 200g - 25g = **175g** |

---

### Étape 4 : Résultat

**Inventaire mis à jour automatiquement :**
- Réfrigérateur : **4 œufs**, **800ml de lait**
- Garde-manger : **350g de farine**, **175g de sucre**

✅ **L'inventaire est maintenant à jour et prêt pour la prochaine recette !**

---

## ✨ Avantages de cette "Magie"

### 1. **Zéro Saisie Manuelle**
- Plus besoin de retirer manuellement les ingrédients de l'inventaire
- Tout est automatique après la cuisson

### 2. **Précision Maximale**
- Calcul proportionnel selon les portions réellement faites
- Gestion fine des quantités et unités

### 3. **Gain de Temps**
- L'utilisateur se concentre sur la cuisine, pas sur la gestion
- Inventaire toujours à jour sans effort

### 4. **Inventaire Toujours Fiable**
- Base de données précise pour les prochaines recettes
- L'IA génère des recettes basées sur l'inventaire réel

### 5. **Réduction du Gaspillage**
- Suivi précis des quantités disponibles
- Alerte si ingrédients proches de l'expiration
- Optimisation de l'utilisation des produits

### 6. **Expérience Utilisateur Fluide**
- Workflow naturel : Scan → Cuisine → Automatique
- Pas de friction, tout est transparent

---

## 🔧 Points Techniques Importants

### Gestion des Unités

Le système gère différents types d'unités :
- **Poids** : grammes (g), kilogrammes (kg)
- **Volume** : millilitres (ml), litres (l)
- **Unité** : pièces, gousses, cuillères, tasses
- **Conversions automatiques** quand nécessaire

### Recherche Flexible d'Ingrédients

La recherche d'ingrédients dans l'inventaire est flexible :
- Correspondance par nom (tolère les variations)
- Recherche dans toutes les catégories
- Gestion des synonymes (ex: "tomate" / "tomates")

### Gestion des Erreurs

- **Ingrédient insuffisant** : Avertissement mais déduction partielle
- **Ingrédient non trouvé** : Avertissement mais recette déduite quand même
- **Quantité exacte** : Déduction complète sans problème

### Historique

- Toutes les déductions sont enregistrées
- Consultation de l'historique disponible
- Traçabilité complète des utilisations

---

## 📊 Workflow Utilisateur Idéal

```
1. Arrivée des courses
   ↓
2. Scan de tous les produits (rapide avec code-barres)
   ↓
3. Inventaire automatiquement rempli
   ↓
4. Demande de recette à l'IA (basée sur inventaire)
   ↓
5. Sélection d'une recette
   ↓
6. Cuisine de la recette
   ↓
7. Indication du nombre de portions faites
   ↓
8. 🎯 DÉDUCTION AUTOMATIQUE
   ↓
9. Inventaire mis à jour
   ↓
10. Retour à l'étape 4 pour la prochaine recette
```

---

## 🎯 Vision Long Terme

Cette logique "magique" peut être étendue avec :

- **Notifications intelligentes** : "Vous avez X ingrédients qui expirent bientôt"
- **Suggestions de recettes** : "Vous pouvez faire Y recettes avec vos ingrédients actuels"
- **Optimisation des courses** : "Vous avez besoin de ces ingrédients pour compléter vos recettes"
- **Statistiques** : "Vous avez utilisé X kg de farine ce mois-ci"
- **Partage famille** : Inventaire partagé entre plusieurs utilisateurs
- **Intégration e-commerce** : Commande automatique des ingrédients manquants

---

## 📝 Notes de Développement

### Fichiers Clés

1. **Scanner** : `lib/pages/inventory/enhanced_scanner_page.dart`
2. **Gestion Inventaire** : `lib/pages/inventory/base_storage_page.dart`
3. **Service Déduction** : `lib/services/recipe_deduction_service.dart`
4. **Interface Déduction** : `lib/pages/recipes/recettes_enregistrees_page.dart` (fonction `_cookRecette()`)
5. **Historique** : `lib/pages/recipes/deduction_history_page.dart`

### Stockage

- **SharedPreferences** : Stockage local des inventaires
- **SQLite** : Base de données pour historique et recettes
- **Structure** : Listes séparées par catégorie (frigo, garde-manger, épices)

### APIs Utilisées

- **Google Gemini API** : Génération de recettes
- **OpenAI GPT-4** : Alternative pour génération de recettes
- **Mobile Scanner** : Lecture de codes-barres

---

**Document créé pour** : Documentation de la logique centrale d'Alimentia  
**Date** : Janvier 2025  
**Version** : 1.0

---

