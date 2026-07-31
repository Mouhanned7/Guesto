# Activer la connexion Google (App Client)

Le code est **déjà en place** : bouton « Continuer avec Google », route de retour
`/auth/callback`, et conservation du panier lors du passage invité → compte.
Il ne reste que la configuration, en deux endroits : **Google Cloud** puis
**Supabase**.

Durée : ~10 minutes. Gratuit, aucune carte bancaire.

---

## Les adresses dont vous aurez besoin

| Usage | Valeur |
|---|---|
| Projet Supabase | `jrbirsjowuktpvaympgr` |
| **URL de redirection Google** | `https://jrbirsjowuktpvaympgr.supabase.co/auth/v1/callback` |
| Site en production | `https://www.guesto-service.com` |
| Site en développement | `http://localhost:3000` |

> ⚠️ L'URL de redirection Google pointe vers **Supabase**, pas vers votre site.
> C'est l'erreur la plus fréquente : Google renvoie d'abord à Supabase, qui
> renvoie ensuite à votre application.

---

## 1. Google Cloud — créer les identifiants

### 1.1 Créer le projet
<https://console.cloud.google.com> → sélecteur de projet en haut →
**Nouveau projet** → nom : `Guesto` → **Créer**.

### 1.2 Écran de consentement
Menu **APIs & Services → OAuth consent screen** :

- **User Type** : *External* → **Create**
- **App name** : `Guesto`
- **User support email** : votre e-mail
- **Developer contact** : votre e-mail
- **Save and Continue** jusqu'au bout

> Tant que l'application est en mode *Testing*, **seuls les comptes ajoutés
> dans « Test users » peuvent se connecter**. Ajoutez-y votre adresse pour les
> essais, puis cliquez **Publish app** avant la mise en service réelle — sinon
> vos clients auront une erreur « accès bloqué ».

### 1.3 Créer l'identifiant OAuth
Menu **APIs & Services → Credentials** → **Create Credentials** →
**OAuth client ID** :

- **Application type** : *Web application*
- **Name** : `Guesto Web`

**Authorized JavaScript origins** — ajoutez :
```
https://www.guesto-service.com
https://guesto-service.com
http://localhost:3000
```

**Authorized redirect URIs** — ajoutez **exactement** :
```
https://jrbirsjowuktpvaympgr.supabase.co/auth/v1/callback
```

**Create** → une fenêtre affiche le **Client ID** et le **Client Secret**.
Gardez-la ouverte pour l'étape suivante.

---

## 2. Supabase — activer le fournisseur

### 2.1 Google
Dashboard Supabase → **Authentication → Sign In / Providers → Google** :

- Activer **Enable Sign in with Google**
- **Client ID** : collez celui de l'étape 1.3
- **Client Secret** : collez celui de l'étape 1.3
- **Save**

### 2.2 URLs autorisées
**Authentication → URL Configuration** :

- **Site URL** : `https://www.guesto-service.com`
- **Redirect URLs** — ajoutez les lignes :
```
https://www.guesto-service.com/**
https://guesto-service.com/**
http://localhost:3000/**
https://localhost:3000/**
http://192.168.*.*:3000/**
```

> **Chaque adresse utilisée pour ouvrir l'app doit figurer ici** : localhost,
> localhost en https (`npm run dev:https`), l'IP LAN pour tester sur téléphone,
> et le domaine avec ET sans `www`. Quand l'adresse de départ n'est pas dans la
> liste, Supabase retombe silencieusement sur le **Site URL** : le retour
> atterrit alors sur un autre hôte que celui qui détient le cookie PKCE, et la
> connexion échoue avec « PKCE code verifier not found in storage ».

> Sans cette étape, la connexion aboutit chez Google puis échoue au retour
> avec « redirect_to is not allowed » ou « PKCE code verifier not found ».

### 2.3 Sessions anonymes (recommandé)
**Authentication → Sign In / Providers → Anonymous** : activer.

Le client commande **sans compte** (session anonyme). Puis, pour cumuler ses
points, il passe à Google : le code utilise `linkIdentity`, qui **conserve le
même identifiant** — panier et commande en cours suivent.

Pour que cette bascule fonctionne, activez aussi, dans
**Authentication → Settings** : **Allow manual linking**.

Sans cela, la connexion Google créerait un **second compte** et le panier en
cours serait perdu.

---

## 3. Vérifier

1. Ouvrir `http://localhost:3000/connexion`
2. **Continuer avec Google** → choisir un compte
3. Retour automatique sur `/menu`, connecté
4. Page **Profil** : le nom et l'e-mail Google s'affichent

Testez aussi le parcours réel : ajoutez un plat au panier **sans être
connecté**, puis connectez-vous avec Google depuis la pop-up d'avant paiement —
**le panier doit être conservé**.

---

## En cas d'erreur

| Message | Cause | Correction |
|---|---|---|
| `redirect_uri_mismatch` | L'URI de redirection Google ne correspond pas | Vérifiez l'étape 1.3 : ce doit être l'URL **supabase.co**, pas celle de votre site |
| `redirect_to is not allowed` | URL absente de Supabase | Étape 2.2 |
| `Accès bloqué : Guesto n'a pas terminé la validation` | App en mode *Testing* | Ajoutez le compte dans *Test users*, ou **Publish app** |
| `PKCE code verifier not found in storage` | Le retour OAuth a atterri sur une autre adresse que celle qui a lancé la connexion (repli sur le Site URL) | Ajoutez l'adresse EXACTE utilisée dans le navigateur (IP LAN, https, non-www…) aux Redirect URLs — étape 2.2 — et ouvrez toujours l'app depuis la même adresse |
| Connexion OK mais panier perdu | Liaison manuelle désactivée | Étape 2.3 |

---

## Où le bouton apparaît dans l'application

- `/connexion` et `/inscription` — sous le formulaire e-mail
- **Pop-up avant paiement** — en premier choix, pour créer le compte en un clic
  et créditer les points de fidélité

Aucune modification de code n'est nécessaire.
