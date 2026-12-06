#!/usr/bin/env bash
# Installation d'un serveur neuf pour Kumpra (Ubuntu 24.04 LTS, à lancer une seule fois en root).
#   DOMAIN=kumpra.example ADMIN_EMAIL=moi@example.com bash provision.sh
# Installe : Nginx, PHP 8.3-FPM, MySQL 8, Redis, Meilisearch, Node.js 22, Composer, Certbot,
# pare-feu (SSH, HTTP, HTTPS seulement) et Fail2ban. Les mots de passe générés sont écrits dans
# /root/kumpra-secrets.txt (lisible par root seulement) et jamais affichés.
set -euo pipefail

: "${DOMAIN:?DOMAIN manquant (ex. kumpra.gw)}"
: "${ADMIN_EMAIL:?ADMIN_EMAIL manquant (pour les certificats HTTPS)}"
REPO_URL="${REPO_URL:-https://github.com/yazaldedabo1-glitch/kumpra.git}"
MEILI_VERSION="${MEILI_VERSION:-v1.15.2}"
APP_DIR=/srv/kumpra
SECRETS=/root/kumpra-secrets.txt

[ "$(id -u)" -eq 0 ] || { echo "À lancer en root" >&2; exit 1; }
. /etc/os-release
[ "$ID" = ubuntu ] || { echo "Prévu pour Ubuntu 24.04" >&2; exit 1; }

export DEBIAN_FRONTEND=noninteractive
timedatectl set-timezone UTC
apt-get update -q
apt-get upgrade -yq
apt-get install -yq nginx mysql-server redis-server git unzip curl ufw fail2ban certbot python3-certbot-nginx rclone \
  php8.3-fpm php8.3-cli php8.3-mysql php8.3-redis php8.3-mbstring php8.3-xml php8.3-curl php8.3-zip \
  php8.3-bcmath php8.3-intl php8.3-gd php8.3-imagick

# Composer (vérifié par sa signature officielle)
if ! command -v composer >/dev/null; then
  expected="$(curl -fsSL https://composer.github.io/installer.sig)"
  curl -fsSL https://getcomposer.org/installer -o /tmp/composer-setup.php
  [ "$(sha384sum /tmp/composer-setup.php | cut -d' ' -f1)" = "$expected" ] || { echo "Installeur Composer invalide" >&2; exit 1; }
  php /tmp/composer-setup.php --quiet --install-dir=/usr/local/bin --filename=composer
  rm /tmp/composer-setup.php
fi

# Node.js 22 (dépôt officiel NodeSource)
if ! command -v node >/dev/null; then
  curl -fsSL https://deb.nodesource.com/setup_22.x | bash -
  apt-get install -yq nodejs
fi

# Meilisearch (binaire officiel, version fixée), écoute seulement en local
if [ ! -x /usr/local/bin/meilisearch ]; then
  curl -fsSL "https://github.com/meilisearch/meilisearch/releases/download/${MEILI_VERSION}/meilisearch-linux-amd64" -o /usr/local/bin/meilisearch
  chmod +x /usr/local/bin/meilisearch
fi
id meilisearch >/dev/null 2>&1 || useradd --system --home /var/lib/meilisearch --create-home meilisearch

# Utilisateur de l'application
id kumpra >/dev/null 2>&1 || useradd --create-home --shell /bin/bash kumpra
usermod -aG www-data kumpra

# Secrets générés une seule fois
if [ ! -f "$SECRETS" ]; then
  umask 077
  {
    echo "DB_PASSWORD=$(openssl rand -hex 24)"
    echo "MEILISEARCH_KEY=$(openssl rand -hex 24)"
  } > "$SECRETS"
fi
# Mot de passe des sauvegardes (ajouté aussi sur un serveur déjà installé)
if ! grep -q '^BACKUP_PASSPHRASE=' "$SECRETS"; then
  (umask 077; echo "BACKUP_PASSPHRASE=$(openssl rand -hex 32)" >> "$SECRETS")
fi
. "$SECRETS"

# MySQL : base utf8mb4 et utilisateur dédié, accessible seulement en local
mysql <<SQL
CREATE DATABASE IF NOT EXISTS kumpra CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE USER IF NOT EXISTS 'kumpra'@'localhost' IDENTIFIED BY '${DB_PASSWORD}';
ALTER USER 'kumpra'@'localhost' IDENTIFIED BY '${DB_PASSWORD}';
GRANT ALL PRIVILEGES ON kumpra.* TO 'kumpra'@'localhost';
FLUSH PRIVILEGES;
SQL

# Redis : local seulement (réglage par défaut d'Ubuntu), redémarrage automatique
systemctl enable --now redis-server

# Code
if [ ! -d "$APP_DIR/.git" ]; then
  git clone "$REPO_URL" "$APP_DIR"
fi
chown -R kumpra:www-data "$APP_DIR"

# Services
sed "s/__MEILI_KEY__/${MEILISEARCH_KEY}/" "$APP_DIR/deploy/systemd/meilisearch.service" > /etc/systemd/system/meilisearch.service
chmod 600 /etc/systemd/system/meilisearch.service
cp "$APP_DIR/deploy/systemd/kumpra-queue.service" "$APP_DIR/deploy/systemd/kumpra-web.service" /etc/systemd/system/
cp "$APP_DIR/deploy/systemd/kumpra-scheduler.service" "$APP_DIR/deploy/systemd/kumpra-scheduler.timer" /etc/systemd/system/
cp "$APP_DIR/deploy/systemd/kumpra-backup.service" "$APP_DIR/deploy/systemd/kumpra-backup.timer" /etc/systemd/system/
systemctl daemon-reload
systemctl enable --now meilisearch
systemctl enable kumpra-queue kumpra-web
systemctl enable --now kumpra-scheduler.timer
systemctl enable --now kumpra-backup.timer

# deploy.sh (lancé par kumpra) peut redémarrer ces services, et rien d'autre
cat > /etc/sudoers.d/kumpra-deploy <<'SUDO'
kumpra ALL=(root) NOPASSWD: /usr/bin/systemctl restart php8.3-fpm kumpra-queue kumpra-web
SUDO
chmod 440 /etc/sudoers.d/kumpra-deploy
visudo -cf /etc/sudoers.d/kumpra-deploy

# PHP : taille des envois de photos (8 Mo par image)
sed -i 's/^upload_max_filesize = .*/upload_max_filesize = 10M/; s/^post_max_size = .*/post_max_size = 12M/' /etc/php/8.3/fpm/php.ini
systemctl restart php8.3-fpm

# Nginx : api.DOMAIN → Laravel, DOMAIN et www → site Next.js
sed "s/__DOMAIN__/${DOMAIN}/g" "$APP_DIR/deploy/nginx/kumpra.conf" > /etc/nginx/sites-available/kumpra.conf
ln -sf /etc/nginx/sites-available/kumpra.conf /etc/nginx/sites-enabled/kumpra.conf
rm -f /etc/nginx/sites-enabled/default
nginx -t && systemctl reload nginx

# Pare-feu
ufw allow OpenSSH
ufw allow 'Nginx Full'
ufw --force enable
systemctl enable --now fail2ban

cat <<MSG

Serveur prêt. Étapes suivantes (voir deploy/README.md) :
 1. Créer $APP_DIR/backend/.env à partir de deploy/env.backend.production (mots de passe dans $SECRETS)
 2. Créer $APP_DIR/web/.env.production à partir de deploy/env.web.production
 3. sudo -u kumpra bash $APP_DIR/deploy/deploy.sh
 4. certbot --nginx -d ${DOMAIN} -d www.${DOMAIN} -d api.${DOMAIN} -m ${ADMIN_EMAIL} --agree-tos -n
 5. Sauvegardes hors du serveur : configurer rclone puis BACKUP_REMOTE (deploy/README.md, « Sauvegardes »)
MSG
