# ⚠️ Avertissements de Lint - Code Non Utilisé

Ce document liste tous les avertissements de lint concernant du code non utilisé dans le projet.

**Date de génération :** $(date)

---

## 📁 Fichier : `pages/recipes/generateur_ia.dart`

### 🔴 Fonctions/Méthodes Non Utilisées

#### 1. `_getDietRulesFromId` (Ligne 1148)
- **Type :** Méthode non référencée
- **Description :** Cette fonction est déclarée mais jamais appelée dans le code
- **Action suggérée :** Supprimer si vraiment inutile, ou vérifier si elle devrait être utilisée quelque part

#### 2. `_getDietRules` (Ligne 1174)
- **Type :** Méthode non référencée
- **Description :** Cette fonction est déclarée mais jamais appelée dans le code
- **Action suggérée :** Supprimer si vraiment inutile, ou vérifier si elle devrait être utilisée quelque part

#### 3. `_cleanMarkdownResponse` (Ligne 2869)
- **Type :** Méthode non référencée
- **Description :** Cette fonction est déclarée mais jamais appelée dans le code
- **Action suggérée :** Supprimer si vraiment inutile, ou vérifier si elle devrait être utilisée quelque part

#### 4. `_updateStorage` (Ligne 3663)
- **Type :** Méthode non référencée
- **Description :** Cette fonction est déclarée mais jamais appelée dans le code
- **Action suggérée :** Supprimer si vraiment inutile, ou vérifier si elle devrait être utilisée quelque part

#### 5. `_validateRecipes` (Ligne 3972)
- **Type :** Méthode non référencée
- **Description :** Cette fonction est déclarée mais jamais appelée dans le code
- **Action suggérée :** Supprimer si vraiment inutile, ou vérifier si elle devrait être utilisée quelque part

#### 6. `_buildOldTextDisplay` (Ligne 5037)
- **Type :** Méthode non référencée
- **Description :** Cette fonction est déclarée mais jamais appelée dans le code
- **Action suggérée :** Supprimer si vraiment inutile, ou vérifier si elle devrait être utilisée quelque part

#### 7. `_buildParsedRecipesList_DEPRECATED` (Ligne 5208)
- **Type :** Méthode non référencée
- **Description :** Cette fonction est déclarée mais jamais appelée dans le code
- **Note :** Le nom contient "_DEPRECATED", ce qui suggère qu'elle est intentionnellement obsolète
- **Action suggérée :** Supprimer si vraiment inutile (code obsolète)

#### 8. `_buildSingleParsedRecipe` (Ligne 6561)
- **Type :** Méthode non référencée
- **Description :** Cette fonction est déclarée mais jamais appelée dans le code
- **Action suggérée :** Supprimer si vraiment inutile, ou vérifier si elle devrait être utilisée quelque part

---

### 🟡 Variables Non Utilisées

#### 1. `minCalories` (Ligne 4226)
- **Type :** Variable locale non utilisée
- **Description :** Cette variable est déclarée mais sa valeur n'est jamais lue
- **Action suggérée :** Supprimer la déclaration si inutile, ou utiliser la variable si elle était prévue pour une validation

---

### 🔴 Code Mort (Dead Code)

#### 1. Ligne 4077
- **Type :** Code inaccessible
- **Description :** Code qui ne peut jamais être exécuté (probablement après un `return` ou dans une condition impossible)
- **Action suggérée :** Examiner le contexte et supprimer le code mort

---

## 📝 Notes Générales

### Impact
- ✅ **Le code fonctionne correctement** - Ce sont des avertissements, pas des erreurs
- ⚠️ **Augmente la taille du projet** - Code mort = poids inutile
- 🧹 **Nettoyage recommandé** - Pour maintenir un code propre

### Recommandations

1. **Avant de supprimer :**
   - Vérifier si le code est utilisé ailleurs (recherche globale)
   - Vérifier si c'est du code prévu pour une fonctionnalité future
   - Vérifier les commentaires pour comprendre l'intention

2. **Code marqué DEPRECATED :**
   - Peut être supprimé en toute sécurité si vraiment obsolète
   - Vérifier qu'aucune autre partie du code ne l'utilise

3. **Code mort :**
   - Examiner le contexte pour comprendre pourquoi il est inaccessible
   - Peut indiquer un bug ou une logique incorrecte

---

## 🔍 Comment Vérifier

Pour vérifier si une fonction est vraiment inutilisée :

```bash
# Rechercher toutes les occurrences d'une fonction
grep -r "_getDietRulesFromId" lib/
```

Si la recherche ne retourne que la déclaration, la fonction est probablement inutilisée.

---

## ✅ Checklist de Nettoyage

- [ ] `_getDietRulesFromId` - Vérifier et supprimer si inutile
- [ ] `_getDietRules` - Vérifier et supprimer si inutile
- [ ] `_cleanMarkdownResponse` - Vérifier et supprimer si inutile
- [ ] `_updateStorage` - Vérifier et supprimer si inutile
- [ ] `_validateRecipes` - Vérifier et supprimer si inutile
- [ ] `_buildOldTextDisplay` - Vérifier et supprimer si inutile
- [ ] `_buildParsedRecipesList_DEPRECATED` - Supprimer (code obsolète)
- [ ] `_buildSingleParsedRecipe` - Vérifier et supprimer si inutile
- [ ] `minCalories` (ligne 4226) - Vérifier et supprimer si inutile
- [ ] Code mort ligne 4077 - Examiner et corriger

---

**Note :** Ce fichier peut être mis à jour régulièrement en relançant le linter.

