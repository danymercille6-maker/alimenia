# Système de classement des articles (inventaire)

Ce document explique comment les articles sont classés lorsque l’utilisateur les ajoute
au Frigo, Garde‑manger ou Épices. Il couvre la détection de la catégorie, la destination
de stockage et les règles de correction automatique.

## Fichiers principaux

- `lib/pages/inventory/ingredient_categories.dart` : catégories + mots‑clés + mémoire.
- `lib/pages/inventory/base_storage_page.dart` : ajout manuel + redirection auto.
- `lib/pages/inventory/enhanced_scanner_page.dart` : scanner + ajout automatique.

## 1) Détection des catégories (CategoryManager)

### Sources des catégories

Chaque “storage” a ses catégories et mots‑clés :

- Frigo : `CategoryManager.frigo`
- Garde‑manger : `CategoryManager.gardeManger`
- Épices : `CategoryManager.epices`

Chaque catégorie a une liste de mots‑clés qui sert à scorer la meilleure correspondance.

### Mémoire utilisateur (apprentissage)

Quand l’utilisateur enregistre un article, l’app apprend l’association nom → catégorie :

```
CategoryManager.learnAssociation(name, category, storageKey)
```

Cette mémoire est prioritaire sur la détection automatique :
1. Recherche exacte du nom.
2. Recherche par mots.
3. Recherche inverse (mot appris contenu dans le nom).

### Détection automatique

Si aucune association n’est connue :
- un score est calculé selon les mots‑clés
- la catégorie avec le meilleur score est utilisée
- si aucun match, la catégorie devient `divers`

Référence :
`CategoryManager.detectCategory()` dans `lib/pages/inventory/ingredient_categories.dart`.

## 2) Détermination de la destination (Frigo / Garde‑manger / Épices)

### Ajout manuel (BaseStoragePage)

Quand l’utilisateur ajoute un article dans une page inventaire :

- Si l’utilisateur n’a pas changé la destination, l’app utilise `_getCorrectStorageKey(name)` pour décider la destination.
- Si la destination choisie par l’utilisateur est différente, elle est respectée et mémorisée (`userSelectedStorage`).

Référence : `_getCorrectStorageKey()` dans `lib/pages/inventory/base_storage_page.dart`.

Règles fortes (extraits) :

- Épices → `ingredients_epices`
- Patates / pommes de terre → `ingredients_gardemanger`
- Viandes & poissons → `ingredients_frigo`
- Produits laitiers & œufs → `ingredients_frigo`
- Fruits & légumes → `ingredients_frigo`
- Condiments frais → `ingredients_frigo`
- Boulangerie → `ingredients_gardemanger`
- Divers → `ingredients_gardemanger`

### Ajout via scanner (EnhancedScannerPage)

Le scanner tente d’abord d’utiliser le stockage détecté par l’IA.
Sinon il applique `CategoryManager.detectStorageKeyForIngredient(name)` :

1. Condiments frais → Frigo
2. Épices sèches → Épices
3. Conserves → Garde‑manger
4. Huiles / vinaigres → Garde‑manger
5. Logique de priorité entre storages (Frigo vs Garde‑manger vs Épices)
6. Fallback par détection de catégorie, puis Frigo par défaut

Référence :
`CategoryManager.detectStorageKeyForIngredient()` dans `lib/pages/inventory/ingredient_categories.dart`
et `_detectStorageFromName()` dans `lib/pages/inventory/enhanced_scanner_page.dart`.

## 3) Correction automatique (auto‑redirect)

Au chargement d’une page inventaire :

- Les items mal placés sont redirigés vers le bon storage.
- Les épices sont forcées dans `ingredients_epices`.
- **Exception** : si `userSelectedStorage` est défini, on respecte le choix utilisateur.

Référence :
`_loadItems()` et `_migrateMisplacedItems()` dans `lib/pages/inventory/base_storage_page.dart`.

## 4) Regroupement et filtrage des catégories

Les items sont regroupés par catégorie, puis filtrés selon la page :

- `CategoryManager.groupItems()` recalcule la catégorie si elle est vide ou `divers`.
- `_shouldDisplayInStorage()` évite d’afficher, par exemple :
  - épices sèches dans le Frigo,
  - huiles/vinaigres dans le Frigo,
  - condiments frais dans le Garde‑manger.

Référence :
`groupItems()` et `_shouldDisplayInStorage()` dans `lib/pages/inventory/ingredient_categories.dart`.

## 5) Catégorie affichée vs catégorie stockée

Lors du chargement, la catégorie est normalisée :

- si la catégorie stockée est invalide → re‑détection automatique;
- si `divers`/`autres` → re‑détection automatique;
- sinon, la catégorie existante est conservée.

Référence : `_loadItems()` dans `lib/pages/inventory/base_storage_page.dart`.

