#!/usr/bin/env bash
# Restaure une sauvegarde de la base Kumpra (en root).
#   bash restore.sh /var/backups/kumpra/kumpra-db-2026-12-06_0300.sql.gz.gpg            → vérifie seulement
#   bash restore.sh /var/backups/kumpra/kumpra-db-2026-12-06_0300.sql.gz.gpg --apply    → remplace la base
# Avec --apply, le site passe en maintenance pendant la restauration.
set -euo pipefail
umask 077

SECRETS="${SECRETS:-/root/kumpra-secrets.txt}"
APP_DIR="${APP_DIR:-/srv/kumpra}"
file="${1:?Chemin de la sauvegarde manquant}"
mode="${2:-}"

[ -f "$file" ] || { echo "Fichier introuvable : $file" >&2; exit 1; }
BACKUP_PASSPHRASE="$(sed -n 's/^BACKUP_PASSPHRASE=//p' "$SECRETS" | tail -n1)"
[ -n "$BACKUP_PASSPHRASE" ] || { echo "BACKUP_PASSPHRASE manquant dans $SECRETS" >&2; exit 1; }

decrypt() {
  gpg --batch --quiet --decrypt --pinentry-mode loopback --passphrase-fd 3 "$file" 3<<<"$BACKUP_PASSPHRASE" | gunzip
}

# Vérification : déchiffrement complet et fin de dump présente.
tail_line="$(decrypt | tail -n1)"
case "$tail_line" in
  *"Dump completed"*) echo "Sauvegarde lisible et complète : $file" ;;
  *) echo "Sauvegarde illisible ou tronquée : $file" >&2; exit 1 ;;
esac

[ "$mode" = "--apply" ] || { echo "Rien n'a été modifié. Ajouter --apply pour restaurer."; exit 0; }

cd "$APP_DIR/backend"
sudo -u kumpra php artisan down || true
trap 'cd "$APP_DIR/backend" && sudo -u kumpra php artisan up' EXIT
decrypt | mysql
sudo -u kumpra php artisan cache:clear
echo "Base restaurée depuis $file"
