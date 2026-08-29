# Livrer une mise à jour de l'App Serveur

L'application n'est pas sur le Play Store. Elle se met à jour elle-même : au
démarrage, elle lit `https://www.guesto-service.com/app/version.json`, se compare
à lui, et propose de télécharger le nouvel APK.

> **L'installation silencieuse n'existe pas** pour une application ordinaire.
> Seul un propriétaire d'appareil (MDM) ou une app signée par le système peut
> installer sans rien demander. Le serveur voit donc l'écran d'installation
> d'Android et confirme — une fois par mise à jour. Ce qu'on lui épargne, c'est
> d'aller chercher le fichier sur le site et, surtout, de deviner qu'une
> nouvelle version existe.

---

## 1. La clé de signature — à faire UNE fois, avant tout le reste

Android n'accepte une mise à jour que si le nouvel APK porte **exactement la même
signature** que l'installation en place. Tant que le projet signe avec la clé de
debug (celle de la machine de build, générée automatiquement), la première
compilation faite ailleurs produira une application que les téléphones
refuseront de mettre à jour.

**PowerShell — une seule ligne.** Les retours à la ligne avec `\` sont de la
syntaxe bash : PowerShell lirait chaque morceau comme une commande à part et
répondrait « `-keystore` n'est pas reconnu ».

```powershell
keytool -genkeypair -v -keystore C:\Users\<vous>\guesto-serveur-release.jks -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias guesto -dname "CN=Guesto, OU=Guesto, O=Guesto, L=Tunis, ST=Tunis, C=TN"
```

`keytool` vient du JDK d'Android Studio. S'il n'est pas dans le PATH :
`& "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -genkeypair ...`

`-dname` passe l'identité du certificat en argument, et c'est délibéré : sans
lui, `keytool` pose six questions puis demande confirmation — et **il attend
`yes`, en anglais**. Toute autre réponse (`oui`, `o`, `c`…) est comprise comme
un refus et relance le questionnaire indéfiniment. Ces valeurs ne sont jamais
affichées à personne, elles ne font qu'identifier le certificat.

Restent deux invites : le mot de passe du keystore (saisi deux fois), puis
celui de la clé — **Entrée** reprend le même, c'est le plus simple.

Si une tentative précédente a laissé un fichier derrière elle, supprimez-le
d'abord (`Remove-Item ...guesto-serveur-release.jks`), sinon `keytool` refuse :
« alias guesto already exists ».

L'avertissement « format propriétaire JKS, migrez vers PKCS12 » est sans
conséquence : Android accepte les deux formats.

Puis recopiez `android/key.properties.exemple` en `android/key.properties` et
renseignez les quatre valeurs. Les deux fichiers sont ignorés par Git.

**Sauvegardez le `.jks` ailleurs que sur ce PC.** Il ne se régénère pas. Le
perdre oblige chaque serveur à désinstaller l'application — et à perdre sa
session — pour repasser sur une nouvelle clé.

> Le passage de la clé de debug à la vraie clé impose **une** désinstallation à
> tout le parc. Faites-le tant qu'il tient sur quelques téléphones.

---

## 2. Le rituel de livraison

Trois gestes, dans cet ordre. Les sauter à moitié est pire que ne rien faire :
un APK neuf avec un manifeste périmé ne sera jamais proposé, et l'inverse envoie
les serveurs télécharger une version qui n'existe pas.

### a. Incrémenter la version

`pubspec.yaml` — le nombre après le `+` est celui que l'application compare :

```yaml
version: 1.2.0+3        # était 1.1.0+2
```

### b. Compiler et publier l'APK

```bash
cd app_serveur/app_serveur
flutter build apk --release
cp build/app/outputs/flutter-apk/app-release.apk \
   ../../app_client_backoffice/public/app/guesto-serveur.apk
```

### c. Mettre à jour le manifeste

`app_client_backoffice/public/app/version.json`, **dans le même commit** :

```json
{
  "versionCode": 3,
  "versionName": "1.2.0",
  "minVersionCode": 1,
  "notes": ["Ce qui change, vu depuis la salle"]
}
```

Puis fusionnez dans `main` — **Vercel déploie `main`**, pas la branche de
travail. Tant que la fusion n'est pas faite, ni l'APK ni le manifeste ne sont en
ligne.

---

## 3. `minVersionCode` — le plancher

En dessous, l'écran de mise à jour ne se referme plus : ni « Plus tard », ni
retour arrière.

Ne le relevez que lorsqu'une ancienne version devient réellement **dangereuse**,
pas simplement dépassée :

- un titre de notification a changé côté SQL, donc l'ancienne app joue le mauvais
  son (ou aucun) ;
- une colonne ou une fonction sur laquelle elle s'appuie a disparu ;
- une étape du cycle de commande a changé de comportement.

Le reste du temps, laissez-le : bloquer un serveur en plein service pour une
amélioration d'affichage coûte plus cher que l'amélioration.

---

## 4. Vérifier que ça marche

1. Installez l'APK **précédent** sur un téléphone.
2. Publiez le nouveau (étapes 2a → 2c) et déployez.
3. Ouvrez l'application : la feuille « Nouvelle version disponible » doit
   apparaître dans les secondes qui suivent l'arrivée sur l'espace de travail.
4. « Mettre à jour maintenant » → au premier passage, Android demande
   l'autorisation « Installer des applications inconnues ». Accordez-la, revenez,
   réappuyez.
5. Le téléchargement s'affiche en pourcentage, puis l'écran d'installation
   s'ouvre. Après installation, l'application redémarre à la nouvelle version.

**Si rien ne se propose** : vérifiez que `version.json` est bien servi
(`curl https://www.guesto-service.com/app/version.json`) et que son
`versionCode` est **strictement supérieur** à celui installé — c'est lui qui est
comparé, jamais `versionName`.

**Si l'installation échoue sans message** : les deux APK sont signés avec des
clés différentes. Désinstallez, réinstallez, et vérifiez `key.properties`.
