# mobile/vendeur — App Flutter du vendeur (vendedor)

App Android pour que les vendeurs ouvrent eux-mêmes leur boutique sur Kumpra, puis la gèrent depuis leur téléphone.

## Ce qu'elle fait
**Connexion** : téléphone ou e-mail + mot de passe (code SMS en option).

**Inscription** (« Criar conta de vendedor ») : un seul formulaire avec le compte (nom complet, téléphone, e-mail facultatif, mot de passe répété), la boutique (nom, quartier, WhatsApp, description) et les conditions : bouton « Ler as condições » (contrat en pt, kriol ou fr, lisible sans compte via `GET /seller-contract`) et case à cocher obligatoire. L'acceptation est enregistrée comme le contrat signé (nom, langue lue, date, IP). Il ne reste ensuite que la vérification d'identité.

**Ouverture de la boutique** (aussi pour un compte créé par code SMS) :
1. **A sua loja** : nom, quartier, WhatsApp, ce qu'il vend.
2. **Identidade** : bilhete d'identité recto et verso (ou page photo du passeport), pris avec l'appareil photo ou la galerie, et **selfie vidéo** de 3 secondes avec la caméra avant (« 1, 2, 3 »). Chaque pièce part seule dès qu'elle est prise.
3. **Contrato** : contrat vendeur lu en portugais, kriol ou français, nom complet, case « Li e aceito este contrato », bouton « Aceitar e validar ». Copie PDF téléchargeable ensuite.

Puis « Em verificação » jusqu'à la décision de l'équipe Kumpra (SMS au vendeur). Une boutique refusée affiche le motif et peut corriger son dossier.

**Une fois la boutique validée** :
- **Encomendas** : commandes à confirmer puis à préparer (« Pronta para o estafeta »), badge du nombre à traiter, bandeau « Nova encomenda! ».
- **Produtos** : liste avec stock et statut, nouveau produit (nom, catégorie, prix, stock), photos prises avec le téléphone (8 maximum).
- **Receitas** : solde à recevoir, commission, reversements.
- **Conta** : mon contrat (copie PDF), mon identité, langue, thème, déconnexion.
- Nouvelle version du contrat : bandeau jusqu'à l'acceptation.

Alertes de nouvelles commandes : notification push quand Firebase est configuré pour cette app (voir ci-dessous), sinon l'app regarde les commandes chaque minute quand elle est ouverte, et le serveur envoie le SMS.

API utilisée : `auth/otp/*`, `seller/shop`, `seller/shop/identity`, `seller/contract` (+ `copy-link`), `seller/orders`, `seller/products` (+ `images`), `seller/payouts`, `categories`, `devices` (`app: seller`).

## Lancer
Flutter 3.50 ou plus récent.

```bash
flutter pub get
flutter run                                   # démo intégrée (code 123456)
flutter run --dart-define=API_URL=https://api.exemple.gw   # vraie API
flutter test
```

En démo, un bouton « Demonstração: validar a loja » simule la validation par l'équipe.

## Notifications push
Ajouter l'app Android `gw.kumpra.kumpra_vendeur` dans le projet Firebase Kumpra, puis recopier les valeurs de son `google-services.json` dans `lib/firebase_config.dart` (voir `docs/notifications-push.md`).

Le kriol est à faire relire.
