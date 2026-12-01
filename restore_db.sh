#!/bin/bash
# Usage: ./restore_db.sh [path_to_backup.sql.gz]

set -eo pipefail

DB_HOST="${DB_HOST:-127.0.0.1}"
DB_PORT="${DB_PORT:-3306}"
DB_USER="${DB_USER:-gravit}"
DB_PASS="${DB_PASS:-CHANGE_ME_DB_PASSWORD}"
DB_NAME="${DB_NAME:-gravit}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="${BACKUP_DIR:-$SCRIPT_DIR/db_backups}"

if command -v mariadb &> /dev/null; then
    CLIENT_CMD="mariadb"
elif command -v mysql &> /dev/null; then
    CLIENT_CMD="mysql"
else
    echo "[ERROR] Neither mariadb nor mysql found in PATH."
    exit 1
fi

if [ -n "$1" ]; then
    BACKUP_FILE="$1"
else
    BACKUP_FILE=$(ls -t "$BACKUP_DIR"/gravit_*.sql.gz 2>/dev/null | head -n 1)
fi

if [ -z "$BACKUP_FILE" ] || [ ! -f "$BACKUP_FILE" ]; then
    echo "[ERROR] No valid backup file found in $BACKUP_DIR."
    exit 1
fi

echo "Database: $DB_NAME ($DB_HOST:$DB_PORT)"
echo "File:     $(basename "$BACKUP_FILE")"
read -p "Overwrite database '$DB_NAME' with this backup? (y/N): " CONFIRM

if [[ "$CONFIRM" != [yY] && "$CONFIRM" != [yY][eE][sS] ]]; then
    echo "Aborted."
    exit 0
fi

gunzip -c "$BACKUP_FILE" | "$CLIENT_CMD" \
    --host="$DB_HOST" \
    --port="$DB_PORT" \
    --user="$DB_USER" \
    --password="$DB_PASS" \
    "$DB_NAME"

echo "[OK] Database '$DB_NAME' restored from $(basename "$BACKUP_FILE")."
