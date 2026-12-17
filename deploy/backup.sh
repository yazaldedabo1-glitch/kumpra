#!/usr/bin/env bash
# Sauvegarde quotidienne de Kumpra (lancée en root par kumpra-backup.timer).
#  1. Copie cohérente de la base MySQL (mysqldump --single-transaction, sans bloquer le site).
#  2. Compression puis chiffrement (GPG, mot de passe BACKUP_PASSPHRASE de /root/kumpra-secrets.txt).
#  3. Copie hors du serveur avec rclone si BACKUP_REMOTE est défini (ex. « s3:kumpra-sauvegardes »),
#     ainsi que les photos (backend/storage/app/public) et les pièces d'identité des vendeurs (chiffrées).
#  4. Garde KEEP_DAYS jours en local et KEEP_REMOTE_DAYS jours hors du serveur.
# Réglages facultatifs dans /root/kumpra-backup.env (voir deploy/README.md).
set -euo pipefail
umask 077

SECRETS="${SECRETS:-/root/kumpra-secrets.txt}"
CONFIG="${CONFIG:-/root/kumpra-backup.env}"
BACKUP_DIR="${BACKUP_DIR:-/var/backups/kumpra}"
APP_DIR="${APP_DIR:-/srv/kumpra}"
DB_NAME="${DB_NAME:-kumpra}"
KEEP_DAYS="${KEEP_DAYS:-14}"
KEEP_REMOTE_DAYS="${KEEP_REMOTE_DAYS:-60}"
BACKUP_REMOTE="${BACKUP_REMOTE:-}"

[ -f "$CONFIG" ] && . "$CONFIG"
[ -f "$SECRETS" ] || { echo "Fichier de secrets introuvable : $SECRETS" >&2; exit 1; }
BACKUP_PASSPHRASE="$(sed -n 's/^BACKUP_PASSPHRASE=//p' "$SECRETS" | tail -n1)"
[ -n "$BACKUP_PASSPHRASE" ] || { echo "BACKUP_PASSPHRASE manquant dans $SECRETS" >&2; exit 1; }

mkdir -p "$BACKUP_DIR"
stamp="$(date -u +%Y-%m-%d_%H%M)"
file="$BACKUP_DIR/kumpra-db-$stamp.sql.gz.gpg"
tmp="$file.part"
trap 'rm -f "$tmp"' EXIT

# Le mot de passe passe par un descripteur de fichier, jamais par la ligne de commande.
mysqldump --single-transaction --quick --routines --triggers --hex-blob \
    --default-character-set=utf8mb4 --databases "$DB_NAME" \
  | gzip -6 \
  | gpg --batch --yes --quiet --symmetric --cipher-algo AES256 --pinentry-mode loopback \
        --passphrase-fd 3 --output "$tmp" 3<<<"$BACKUP_PASSPHRASE"

# Une sauvegarde vide ou tronquée ne remplace jamais une bonne.
size="$(stat -c %s "$tmp")"
[ "$size" -gt 1024 ] || { echo "Sauvegarde trop petite ($size octets), abandon" >&2; exit 1; }
mv "$tmp" "$file"
echo "Base sauvegardée : $file ($size octets)"

find "$BACKUP_DIR" -maxdepth 1 -name 'kumpra-db-*.sql.gz.gpg' -mtime +"$KEEP_DAYS" -delete

if [ -n "$BACKUP_REMOTE" ]; then
  command -v rclone >/dev/null || { echo "rclone absent : apt-get install -y rclone" >&2; exit 1; }
  rclone copy --no-traverse "$file" "$BACKUP_REMOTE/db/"
  rclone delete --min-age "${KEEP_REMOTE_DAYS}d" --include 'kumpra-db-*.sql.gz.gpg' "$BACKUP_REMOTE/db/"
  if [ -d "$APP_DIR/backend/storage/app/public" ]; then
    # Les photos sont publiques : copie simple, les fichiers supprimés sont gardés hors du serveur.
    rclone copy "$APP_DIR/backend/storage/app/public" "$BACKUP_REMOTE/photos/"
  fi
  if [ -d "$APP_DIR/backend/storage/app/private/identity" ]; then
    # Pièces d'identité des vendeurs : données sensibles, jamais copiées en clair hors du serveur.
    ids="$BACKUP_DIR/kumpra-identite-$stamp.tar.gpg"
    tar -C "$APP_DIR/backend/storage/app/private" -cf - identity \
      | gpg --batch --yes --quiet --symmetric --cipher-algo AES256 --pinentry-mode loopback \
            --passphrase-fd 3 --output "$ids" 3<<<"$BACKUP_PASSPHRASE"
    rclone copy --no-traverse "$ids" "$BACKUP_REMOTE/identite/"
    rm -f "$ids"
    rclone delete --min-age "${KEEP_REMOTE_DAYS}d" --include 'kumpra-identite-*.tar.gpg' "$BACKUP_REMOTE/identite/"
  fi
  echo "Copie hors du serveur faite : $BACKUP_REMOTE"
else
  echo "ATTENTION : BACKUP_REMOTE non défini, la sauvegarde reste sur ce serveur seulement." >&2
fi
