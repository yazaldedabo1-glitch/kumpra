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
La base MySQL est sauvegardée chaque nuit à 3 h (UTC, même heure qu'à Bissau) par
`kumpra-backup.timer`, qui lance `deploy/backup.sh` :
- copie cohérente de la base sans arrêter le site, compressée puis **chiffrée** (AES-256, GPG) ;
- mot de passe de chiffrement `BACKUP_PASSPHRASE` dans `/root/kumpra-secrets.txt`.
  **Le noter aussi hors du serveur** (gestionnaire de mots de passe) : sans lui, les sauvegardes
  sont illisibles ;
- 14 jours gardés dans `/var/backups/kumpra/`.

### Copie hors du serveur (obligatoire avant les vraies commandes)
Une sauvegarde qui reste sur le serveur disparaît avec lui. Avec n'importe quel stockage
compatible S3 (celui des photos, ou un autre fournisseur) :
1. `rclone config` en root : créer un « remote » nommé par exemple `sauvegarde`.
2. Créer `/root/kumpra-backup.env` (`chmod 600`) :
   ```
   BACKUP_REMOTE=sauvegarde:kumpra-sauvegardes
   KEEP_REMOTE_DAYS=60
   ```
3. Tester : `systemctl start kumpra-backup && journalctl -u kumpra-backup -n 20`

Les photos (`backend/storage/app/public`) sont alors copiées au même endroit, dans `photos/`.

### Vérifier et restaurer
```
ls -lh /var/backups/kumpra/
bash /srv/kumpra/deploy/restore.sh /var/backups/kumpra/<fichier>.sql.gz.gpg          # vérifie seulement
bash /srv/kumpra/deploy/restore.sh /var/backups/kumpra/<fichier>.sql.gz.gpg --apply  # remplace la base
```
Avec `--apply`, le site passe en maintenance le temps de la restauration. Un fichier copié
hors du serveur se récupère avec `rclone copy sauvegarde:kumpra-sauvegardes/db/<fichier> /tmp/`.
Faire un essai de restauration (sans `--apply`) une fois par mois.
