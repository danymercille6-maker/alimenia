# Démarche — Sync automatique Firebase (toutes les données)

Objectif : synchroniser **inventaire + listes + recettes + préférences** pour **chaque utilisateur**, avec option **partage famille**.

---

## 1) Pré‑requis

- Créer un projet Firebase.
- Activer **Authentication** (email/mot de passe).
- Activer **Cloud Firestore**.
- Installer Firebase CLI (optionnel mais recommandé).

---

## 2) Structure de données (par utilisateur)

```
users/{uid}/
  inventory/
    frigo/{itemId}
    gardemanger/{itemId}
    epices/{itemId}
  shopping_lists/{listId}
  recipes/{recipeId}
  preferences/{docId}
```

Chaque document contient l’objet JSON correspondant aux données locales.

---

## 3) Migration locale → cloud (première sync)

1. Lire les données locales (`SharedPreferences`).
2. Écrire dans Firestore sous `users/{uid}`.
3. Marquer un flag local `sync_initialized = true`.

---

## 4) Sync automatique (bidirectionnelle)

### A) Upload à chaque changement
- Quand on ajoute/modifie/supprime un item :
  - écrire dans Firestore
  - garder le local à jour

### B) Écoute temps réel
- Abonner l’app aux collections Firestore :
  - `inventory/*`, `shopping_lists`, `recipes`
- Mettre à jour l’affichage dès qu’une donnée change

---

## 5) Gestion hors‑ligne

Firestore gère le cache et la resync automatique.  

---

## 6) Sécurité par utilisateur

Règles Firestore (exemple) :
```
match /users/{userId}/{document=**} {
  allow read, write: if request.auth != null && request.auth.uid == userId;
}
```

---

## 7) Partage famille (optionnel)

Créer une collection `families/{familyId}` :
```
families/{familyId}/
  members/{uid}
  inventory/*
  shopping_lists/*
  recipes/*
```

Le user choisit :  
- **Mode personnel** (par défaut)  
- **Mode famille** (partagé)

---

## 8) Étapes Flutter (résumé)

1. Ajouter `firebase_core`, `firebase_auth`, `cloud_firestore`.
2. Initialiser Firebase dans `main.dart`.
3. Auth : login/signup → obtenir `uid`.
4. Remplacer les accès `SharedPreferences` par un **repository** :
   - `LocalRepository` (offline)
   - `CloudRepository` (Firestore)
5. Ajouter la sync automatique :
   - écriture cloud à chaque modification
   - écoute en temps réel pour rafraîchir l’UI

---

## 9) Déploiement

- Tester iOS/Android/Web/Windows.
- Vérifier quotas Firebase.
- Ajouter sauvegarde locale si offline prolongé.

---

Si tu veux, je peux :
- créer la structure Firestore,
- intégrer Firebase dans le projet,
- migrer automatiquement les données locales.

