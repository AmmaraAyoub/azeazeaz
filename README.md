# L'Atelier 18th – Caisse

Application Android (tablette, côté vendeur) pour prendre les commandes du restaurant
**L'Atelier 18th** (63 rue Myrha, 75018 Paris) et suivre leur préparation.

| Prise de commande | Options d'un produit |
|---|---|
| ![](docs/captures/01_commande_poulet.png) | ![](docs/captures/04_options_croosty.png) |
| **Commandes en cours** | **Historique** |
| ![](docs/captures/05_commandes_en_cours.png) | ![](docs/captures/08_historique.png) |
| **Menu** | **Créer un produit avec ses options** |
| ![](docs/captures/09_menu.png) | ![](docs/captures/14_nouveau_produit_options.png) |

Toutes les captures : [docs/captures](docs/captures).

## Fonctionnalités

- **Prise de commande** : produits par catégorie à gauche, panier à droite.
  - Options par produit (taille pizza / Croosty, base, sauce, gratiné, menu +1 € avec boisson…).
  - Quantités, note par article (« sans oignon ») et note sur la commande.
  - Nom du client (facultatif), sur place / à emporter.
  - **Total calculé automatiquement.**
- **Commandes en cours** : une carte par commande, de la plus ancienne à la plus récente.
  - Chaque article se **coche / décoche** quand il est prêt (barre de progression).
  - Couleur selon l'attente (orange après 15 min, rouge après 25 min).
  - Modifier, annuler, ou marquer **Terminée**.
- **Historique par date** : aujourd'hui par défaut, ou n'importe quel jour passé (jour précédent / suivant,
  ou liste des jours avec leur total) : commandes terminées / annulées, nombre de commandes et total encaissé.
  - **Remettre en cours** une commande validée par erreur (les cases cochées sont conservées).
- **Menu** : ajouter / modifier / supprimer un produit, son prix et ses options
  (groupes de choix comme Taille ou Sauce, avec suppléments ; copie des options d'un autre produit),
  mettre un produit en rupture,
  revenir au menu d'origine.
- Fonctionne **sans internet** : tout est enregistré sur la tablette.
  L'historique est conservé 1 an (un fichier par jour). Numéro de commande remis à 1 chaque jour (à minuit).
- Écran en paysage, ne se met pas en veille.

## Récupérer l'APK

Chaque push lance le workflow **« Construire l'APK »** (onglet *Actions* du dépôt).
Ouvrir le dernier run réussi → section *Artifacts* → `atelier18-caisse-apk` (fichier zip contenant l'APK).
Sur la tablette : autoriser l'installation d'applications de sources inconnues, puis ouvrir l'APK.

### Signature (mises à jour sans désinstaller)

Sans configuration, l'APK est signé avec une clé de debug différente à chaque build :
pour installer une nouvelle version, il faut d'abord désinstaller l'ancienne
(le menu modifié et l'historique sont alors perdus).

Pour avoir une signature fixe, créer une clé une seule fois :

```sh
keytool -genkeypair -v -keystore release.jks -alias atelier18 \
  -keyalg RSA -keysize 2048 -validity 10000
base64 -w0 release.jks   # copier le résultat
```

puis ajouter dans *Settings → Secrets and variables → Actions* du dépôt :

- `ANDROID_KEYSTORE_BASE64` : le résultat de la commande `base64`
- `ANDROID_KEYSTORE_PASSWORD` : le mot de passe choisi

Garder `release.jks` et son mot de passe en lieu sûr (sans eux, impossible de mettre à jour l'appli).

## Développement

```sh
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

Le menu par défaut est dans `lib/menu_data.dart` (prix en centimes).
