# mobile/livreur — App Flutter du livreur (estafeta)

App Android pour les livreurs à moto de Kumpra à Bissau.

## Ce qu'elle fait
- Connexion par numéro de téléphone + code (WhatsApp, repli SMS). Un compte qui n'est pas livreur est refusé.
- **Entregas** : courses assignées du jour, montant total à encaisser.
- **Détail d'une course** : client (appel, WhatsApp), lieu (quartier, point de repère, coordonnées GPS, bouton « Abrir no mapa »), boutiques où récupérer les articles (appel boutique), note du client.
- Actions : « Recolhi tudo » (récupération), « Entregue ao cliente » avec le cash reçu (prérempli, alerte si le montant diffère), « Não consegui entregar » avec motif.
- **Histórico** : courses livrées ou échouées.
- **Caixa** : argent en main à remettre à Kumpra, langue (pt, kriol, fr), déconnexion.

API utilisée : `POST /api/v1/auth/otp/request|verify`, `GET /courier/deliveries[?history=1]`, `POST /courier/deliveries/{id}/pickup|deliver|fail`, `GET /courier/cash`.

## Lancer
Flutter 3.50 ou plus récent.

```bash
flutter pub get
flutter run                                   # démo intégrée (code 123456)
flutter run --dart-define=API_URL=https://api.exemple.gw   # vraie API
flutter test
```

Sans `API_URL`, l'app tourne sur des données de démonstration (quatre courses à Bissau). Le kriol est à faire relire.

## Plus tard
Carte intégrée avec position du livreur, file d'actions hors ligne, photo de preuve de livraison, notifications push des nouvelles courses.
