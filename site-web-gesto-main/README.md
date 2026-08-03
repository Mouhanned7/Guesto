# Guesto — site vitrine

Site vitrine de **Guesto**, la plateforme qui digitalise les cafés et restaurants :
menu QR, application serveur, backoffice et studio photo/vidéo (RZ Prod, Tabarka).

🔗 **En ligne :** https://site-web-gestu.vercel.app

## Contenu

- `index.html` — le site complet (HTML, CSS et JavaScript natifs, sans dépendance ni build)
- `assets/` — vidéos et photos du site
  - `assets/flow/` — captures des trois applications (client, serveur, backoffice)
  - `assets/portfolio/` — photos et vidéos des restaurants partenaires

## Fonctionnement

Le site est une page unique, en français, avec :

- un thème **clair / sombre** mémorisé dans le navigateur ;
- le **parcours d'une commande** en 8 étapes, illustré par les vraies interfaces ;
- la démonstration **backoffice → application client** (couleurs, produits, catégories) ;
- le **portfolio** photo et vidéo des restaurants ;
- deux **formulaires** (restaurant partenaire et accès serveur) avec validation en direct.

Aucune étape de compilation : ouvrir `index.html` suffit.

## Applications Guesto

| | |
|---|---|
| Backoffice restaurant | https://www.guesto-service.com/admin/login |
| Application client | https://www.guesto-service.com |

## Déploiement

Hébergé sur Vercel. Le fichier `.vercelignore` exclut les médias sources non utilisés.

---

© RZ Prod — Tabarka, Tunisie
