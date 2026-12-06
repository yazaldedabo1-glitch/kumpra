# Mise en ligne de Kumpra (serveur unique)

Un seul serveur Ubuntu 24.04 en Europe (Paris ou Lisbonne de préférence) fait tourner :
l'API Laravel (`api.<domaine>`), le site Next.js (`<domaine>`), MySQL 8, Redis, Meilisearch,
la file d'attente et les tâches planifiées. 4 cœurs et 8 Go de mémoire suffisent pour le lancement.

## Une seule fois
1. Commander le serveur (Ubuntu 24.04) et le nom de domaine.
2. Chez le registraire du domaine, créer trois enregistrements A vers l'adresse IP du serveur :
   `<domaine>`, `www.<domaine>`, `api.<domaine>`.
3. Sur le serveur, en root :
   ```
   git clone https://github.com/yazaldedabo1-glitch/kumpra.git /srv/kumpra
   DOMAIN=<domaine> ADMIN_EMAIL=<email> bash /srv/kumpra/deploy/provision.sh
   ```
4. Créer `/srv/kumpra/backend/.env` à partir de `deploy/env.backend.production`
   (mots de passe générés dans `/root/kumpra-secrets.txt`), puis
   `chown kumpra:www-data /srv/kumpra/backend/.env && chmod 640 /srv/kumpra/backend/.env`.
5. Créer `/srv/kumpra/web/.env.production` à partir de `deploy/env.web.production`.
6. Clé Firebase (notifications push) : copier `firebase-admin.json` dans `/home/kumpra/secrets/`
   (`chmod 600`, propriétaire kumpra). Ne jamais la mettre dans le dépôt.
7. Premier déploiement : `sudo -u kumpra bash /srv/kumpra/deploy/deploy.sh`
8. HTTPS : `certbot --nginx -d <domaine> -d www.<domaine> -d api.<domaine> -m <email> --agree-tos -n`
9. Compte admin : `cd /srv/kumpra/backend && sudo -u kumpra php artisan tinker` puis créer
   l'utilisateur admin avec son numéro de téléphone.

## À chaque nouvelle version
```
sudo -u kumpra bash /srv/kumpra/deploy/deploy.sh
```
Le script prend la dernière version de `main`, installe les dépendances, lance les migrations,
reconstruit les caches et le site, puis redémarre PHP, la file d'attente et le site.

## Apps Android
Construire avec l'adresse de l'API :
```
flutter build apk --release --dart-define=API_URL=https://api.<domaine>
```

## Sauvegardes
- Base MySQL : à ajouter (dump quotidien envoyé hors du serveur) avant les premières vraies commandes.
- Photos : `backend/storage/app/public` tant que les images ne sont pas sur un stockage S3.
