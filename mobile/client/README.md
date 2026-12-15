# Kumpra — app client (Flutter)

App Android du client : catalogue, recherche, fiche produit, panier multi-vendeurs, lieu de livraison (point GPS + quartier + point de repère + téléphone/WhatsApp), paiement à la livraison ou Orange Money, suivi des commandes. Design : maquettes de Sabi (`design-tokens.json`), couleurs et tailles dans `lib/theme.dart`.

## Lancer

```bash
flutter pub get
flutter run                     # données de démonstration intégrées
flutter run --dart-define=API_URL=https://api.exemple.gw   # vraie API Laravel (sans /api/v1)
# Partage WhatsApp : lien vers la vitrine. Par défaut, adresse de l'API sans « api. » ; sinon --dart-define=SITE_URL=https://exemple.gw
flutter analyze && flutter test
```

## Organisation

- `lib/data/` : `Repository` (interface), `DemoRepository` (données de démo hors ligne), `ApiRepository` (API `/api/v1` : catalogue, connexion par code, panier, adresse, commande, mes commandes).
- `lib/state/app_state.dart` : langue, session, panier, adresse, moyen de paiement, commandes.

## Commande
Au moment de confirmer, l'app demande la connexion (numéro prérempli avec le téléphone de livraison, code par WhatsApp ou SMS, nom facultatif). Avec l'API, elle recrée le panier du serveur à partir du panier du téléphone, crée l'adresse (GPS, quartier, repère, téléphone, WhatsApp) une seule fois, puis passe la commande avec un en-tête `Idempotency-Key` : si le réseau coupe, « Confirmer » peut être relancé sans créer de doublon. Avec Orange Money, l'écran de confirmation ouvre la page de paiement d'Orange (simulée sur le serveur tant que le compte marchand n'est pas ouvert), puis vérifie le paiement au retour dans l'app ou avec « Já paguei, verificar ». Sans paiement en 30 minutes, le serveur annule la commande. En démo, le code est 123456.
- `lib/screens/` : un fichier par écran des maquettes.
- `lib/theme.dart` : six thèmes au choix (`kThemes` : Clássico, Oceano, Pôr do sol, Hibisco, Violeta, Noite sombre), mêmes identifiants que le site. Bouton palette en haut à droite de l'accueil et de Conta ; le choix est gardé sur le téléphone. Les couleurs se lisent avec `K.verde`, `K.surface`… (jamais `Colors.white` pour un fond de carte).
- `lib/l10n.dart` : textes `pt` (référence), `kea` (kriol, à faire relire) et `fr`.

## Préversion web

La même app est compilée pour le web et affichée dans un cadre de téléphone, pour suivre le développement sans émulateur :

```bash
flutter build web --release --no-web-resources-cdn
```

`web/index.html` affiche l'app en plein écran sur téléphone et dans un cadre 360 px sur ordinateur. CanvasKit et la police Roboto sont embarqués : la page ne dépend d'aucun serveur externe.

## Reste à faire

Vraie carte GPS, suivi de livraison détaillé, photos réelles (WebP), cache hors ligne du catalogue, notifications.
