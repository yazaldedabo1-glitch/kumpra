# Kumpra — app client (Flutter)

App Android du client : catalogue, recherche, fiche produit, panier multi-vendeurs, lieu de livraison (point GPS + quartier + point de repère + téléphone/WhatsApp), paiement à la livraison ou Orange Money, suivi des commandes. Design : maquettes de Sabi (`design-tokens.json`), couleurs et tailles dans `lib/theme.dart`.

## Lancer

```bash
flutter pub get
flutter run                     # données de démonstration intégrées
flutter run --dart-define=API_URL=https://…/api/v1   # catalogue réel (API Laravel)
flutter analyze && flutter test
```

## Organisation

- `lib/data/` : `Repository` (interface), `DemoRepository` (données de démo hors ligne), `ApiRepository` (API `/api/v1`, commande à brancher avec l'écran de connexion).
- `lib/state/app_state.dart` : langue, panier, adresse, moyen de paiement, commandes.
- `lib/screens/` : un fichier par écran des maquettes.
- `lib/l10n.dart` : textes `pt` (référence), `kea` (kriol, à faire relire) et `fr`.

## Préversion web

La même app est compilée pour le web et affichée dans un cadre de téléphone, pour suivre le développement sans émulateur :

```bash
flutter build web --release --no-web-resources-cdn
```

`web/index.html` affiche l'app en plein écran sur téléphone et dans un cadre 360 px sur ordinateur. CanvasKit et la police Roboto sont embarqués : la page ne dépend d'aucun serveur externe.

## Reste à faire

Connexion par téléphone + code SMS, commande via l'API, vraie carte GPS, photos réelles (WebP), cache hors ligne du catalogue, notifications.
