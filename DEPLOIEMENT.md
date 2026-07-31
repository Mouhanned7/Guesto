# Déploiement de Guesto sur https://www.guesto-service.com

Le code est prêt : toutes les adresses sont pilotées par des variables, il n'y
a **rien à modifier dans les sources** pour passer en production.

En local, l'app continue de fonctionner par IP (`SITE_FALLBACK` dans
`src/lib/qr-config.ts`) — les deux environnements cohabitent.

---

## 1. Ce que le domaine débloque

| | Local (`http://192.168.x.x`) | Production (`https://www.guesto-service.com`) |
|---|---|---|
| Menu, commandes, temps réel | ✅ | ✅ |
| QR codes | ✅ (réseau local) | ✅ (partout) |
| **Push web (téléphone)** | ❌ HTTPS requis | ✅ |
| Installation PWA | limitée | ✅ |

C'est le point important : **le push web sur téléphone n'est possible qu'en
HTTPS**. Le domaine résout ce blocage.

---

## 2. Hébergement

L'App Client / back-office est une application **Next.js 16** : elle a besoin
d'un **serveur Node.js**, pas d'un hébergement de fichiers statiques.

Deux options selon ce dont vous disposez sur `guesto-service.com` :

**A — Vercel** (le plus simple, gratuit pour démarrer)
1. Importer le dépôt sur <https://vercel.com>
2. *Root Directory* : `app_client_backoffice`
3. Ajouter le domaine `guesto-service.com` dans *Settings → Domains* (Vercel indique
   les enregistrements DNS à créer chez votre registrar)

**B — Votre propre serveur (VPS)**
```bash
cd app_client_backoffice
npm ci
npm run build
npm run start          # écoute sur le port 3000
```
Puis un reverse proxy (Nginx/Apache) devant, avec un certificat TLS
(Let's Encrypt). Le certificat est **obligatoire** pour le push.

---

## 3. Variables d'environnement en production

À définir sur l'hébergeur (Vercel → *Settings → Environment Variables*, ou le
fichier `.env.production` sur un VPS) :

```bash
# Adresse publique : bascule automatiquement les QR codes vers le domaine.
NEXT_PUBLIC_SITE_URL=https://www.guesto-service.com

# Supabase (identiques au développement)
NEXT_PUBLIC_SUPABASE_URL=https://jrbirsjowuktpvaympgr.supabase.co
NEXT_PUBLIC_SUPABASE_ANON_KEY=sb_publishable_nV2j7YAz9TW1qhSrmDFqVg_PNR2FZFH

# Notifications push
NEXT_PUBLIC_ONESIGNAL_APP_ID=cca86234-8df6-48a2-a7ab-51ce0b567045

# Origine déclarée dans OneSignal. Une app OneSignal est verrouillée sur UNE
# seule origine : si cette valeur ne correspond pas à l'adresse réellement
# ouverte par le navigateur, le SDK refuse de démarrer et AUCUN push web ne
# part — sans autre signal qu'un message en console.
NEXT_PUBLIC_ONESIGNAL_ORIGIN=https://www.guesto-service.com

# 🔒 SECRET — jamais dans Git, seulement dans l'hébergeur.
SUPABASE_SERVICE_ROLE_KEY=...
```

> `NEXT_PUBLIC_SITE_URL` suffit à faire pointer **tous les QR codes** vers
> `https://www.guesto-service.com` : `SITE_FALLBACK` n'est utilisée qu'à défaut.
> Aucune modification de code n'est nécessaire.
>
> ⚠️ Ces variables sont **inlinées au build** (préfixe `NEXT_PUBLIC_`) :
> après les avoir ajoutées ou modifiées sur Vercel, il faut **redéployer**.
> Les changer sans redéployer ne produit aucun effet.

---

## 4. Basculer les notifications push

### a) Edge Function — lien ouvert au clic

```bash
npx supabase secrets set SITE_URL=https://www.guesto-service.com
```

Aucun redéploiement : le secret est relu à chaque exécution.

> ⚠️ Faites-le **une fois le site en ligne**. Tant que vous testez en local,
> laissez `http://localhost:3000`, sinon les notifications renverront vers une
> adresse encore inexistante.

### b) OneSignal — origine autorisée

Dashboard OneSignal → **Settings → Push & In-App → Web** :
- *Site URL* : `https://www.guesto-service.com`
- décocher « My site is not fully HTTPS »

Le service worker est déjà servi à la bonne adresse
(`https://www.guesto-service.com/OneSignalSDKWorker.js`), rien à faire de plus.

### c) App Serveur (Flutter)

Rien à changer : le push mobile ne dépend pas du domaine.

---

## 5. Supabase — autoriser le domaine

Dashboard Supabase → **Authentication → URL Configuration** :
- *Site URL* : `https://www.guesto-service.com`
- *Redirect URLs* : ajouter `https://www.guesto-service.com/auth/callback`

Sans cela, **la connexion Google échouera** en production (redirection
refusée).

---

## 6. Vérifications après mise en ligne

1. `https://www.guesto-service.com/menu` s'affiche.
2. Back-office → **Tables** → un QR : l'URL affichée commence bien par
   `https://www.guesto-service.com/t/…`.
3. Scanner ce QR avec un téléphone → l'app s'ouvre sur la bonne table.
4. Accepter les notifications, passer une commande, la faire avancer depuis
   l'App Serveur → le push arrive **sur le téléphone**.
5. Connexion Google depuis le téléphone.

---

## 7. Après la mise en ligne

- **Révoquer la clé OneSignal** utilisée pendant les tests (elle a circulé
  hors coffre) : *Settings → Keys & IDs* → *Add Key*, puis
  `npx supabase secrets set ONESIGNAL_REST_API_KEY=…`
- Les QR codes imprimés pointeront désormais vers le domaine : **réimprimez-les**
  s'ils avaient été générés avec une adresse IP.
