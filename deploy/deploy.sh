#!/usr/bin/env bash
# Mise à jour du serveur : dernière version de main, dépendances, migrations, caches, redémarrage.
# À lancer en tant qu'utilisateur kumpra :  sudo -u kumpra bash /srv/kumpra/deploy/deploy.sh
set -euo pipefail
APP_DIR=/srv/kumpra
cd "$APP_DIR"

git fetch --quiet origin main
git reset --hard --quiet origin/main
echo "Version : $(git log -1 --format='%h %s')"

# API Laravel
cd "$APP_DIR/backend"
[ -f .env ] || { echo "backend/.env manquant (voir deploy/env.backend.production)" >&2; exit 1; }
composer install --no-dev --optimize-autoloader --no-interaction --quiet
grep -q '^APP_KEY=base64:' .env || php artisan key:generate --force
php artisan down --retry=15 || true
php artisan migrate --force
php artisan storage:link 2>/dev/null || true
php artisan config:cache
php artisan route:cache
php artisan view:cache
php artisan event:cache
php artisan scout:sync-index-settings 2>/dev/null || true
php artisan up

# Site Next.js
cd "$APP_DIR/web"
[ -f .env.production ] || { echo "web/.env.production manquant (voir deploy/env.web.production)" >&2; exit 1; }
npm ci --no-audit --no-fund --silent
npm run build --silent

# Redémarrage (droits sudo limités à ces commandes, voir deploy/README.md)
sudo systemctl restart php8.3-fpm kumpra-queue kumpra-web
echo "Déploiement terminé."
