# Essai de bout en bout contre le vrai serveur

Vérifie que le site (vitrine, espace vendeur, admin), l'app client et l'app livreur fonctionnent ensemble avec l'API Laravel, sans données de démonstration.

## 1. Serveur avec données d'exemple

```bash
cd backend
export DB_CONNECTION=sqlite DB_DATABASE=/tmp/kumpra.sqlite QUEUE_CONNECTION=sync CACHE_STORE=file \
       SCOUT_DRIVER=collection SESSION_DRIVER=file SMS_DRIVER=log OTP_CHANNELS=sms \
       ORANGE_MONEY_DRIVER=fake APP_URL=http://127.0.0.1:8000 LOG_CHANNEL=single
touch /tmp/kumpra.sqlite && php artisan migrate --force && php artisan db:seed --class=DemoSeeder --force
php artisan serve --host=127.0.0.1 --port=8000
```

`DemoSeeder` (refusé en production) crée 4 boutiques vérifiées, 7 produits et les comptes :
admin `955 000 001`, vendeurs `955 000 101` à `104`, livreur `955 000 201`, client `955 123 456`.
Les codes de connexion sont écrits dans `storage/logs/laravel.log` (pilote SMS `log`). Un même numéro ne peut demander qu'un code par minute.

## 2. Site + parcours complet

```bash
cd web
API_URL=http://127.0.0.1:8000 npm run build && API_URL=http://127.0.0.1:8000 npx next start -p 3100 &
node scripts/e2e-real.cjs http://127.0.0.1:3100 http://127.0.0.1:8000 ../backend/storage/logs/laravel.log [dossier-captures]
```

Le script fait : commande du client chez deux boutiques (API, comme l'app) → confirmation par chaque vendeur (site) → course confiée au livreur (admin) → récupération, livraison et cash (API, comme l'app livreur) → rapprochement du cash (admin) → produit soumis par un vendeur puis validé → commande Orange Money payée sur la page simulée.

## 3. Apps Flutter contre le même serveur

```bash
LIVE_API=http://127.0.0.1:8000 LARAVEL_LOG=$PWD/backend/storage/logs/laravel.log \
  flutter test test/live_api_test.dart     # dans mobile/client, puis mobile/livreur
```

Ces tests sont ignorés sans `LIVE_API` (donc en CI). Pour l'app livreur, une course doit être confiée au livreur `955 000 201` (étape 2).

## 4. Sur un vrai téléphone, par le wifi (PC Windows)

Le téléphone et le PC doivent être sur le même wifi. `<IP>` est l'adresse du PC sur ce wifi (`ipconfig`, ligne « Adresse IPv4 »).

1. Serveur comme à l'étape 1, mais écoute sur le réseau : `php artisan serve --host=0.0.0.0 --port=8000` et `APP_URL=http://<IP>:8000`.
   Windows demande d'autoriser PHP sur le réseau privé : accepter (réseau privé seulement).
2. Site sur le PC : étape 2 avec `API_URL=http://127.0.0.1:8000`, puis ouvrir http://localhost:3100 (vendeur et admin).
3. Apps en version de test (seule la version de test accepte `http://`) :
   ```
   flutter build apk --debug --dart-define=API_URL=http://<IP>:8000
   adb install -r build/app/outputs/flutter-apk/app-debug.apk
   ```
4. Codes de connexion : ils s'écrivent dans `backend/storage/logs/laravel.log`. Pour les voir en direct :
   `Get-Content backend\storage\logs\laravel.log -Wait -Tail 0 | Select-String "Kumpra"`.
