#!/bin/bash
# Cron example (daily at 04:00):
#   0 4 * * * DB_PASS=your_password /path/to/backup_db.sh >> /path/to/db_backups/backup.log 2>&1

set -eo pipefail

DB_HOST="${DB_HOST:-127.0.0.1}"
DB_PORT="${DB_PORT:-3306}"
DB_USER="${DB_USER:-gravit}"
DB_PASS="${DB_PASS:-CHANGE_ME_DB_PASSWORD}"
DB_NAME="${DB_NAME:-gravit}"
KEEP_DAYS="${KEEP_DAYS:-14}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="${BACKUP_DIR:-$SCRIPT_DIR/db_backups}"
mkdir -p "$BACKUP_DIR"

TIMESTAMP=$(date +"%Y-%m-%d_%H-%M-%S")
BACKUP_FILE="$BACKUP_DIR/gravit_${TIMESTAMP}.sql.gz"

echo "[$(date)] Starting database backup: $DB_NAME ($DB_HOST:$DB_PORT)"

if command -v mariadb-dump &> /dev/null; then
    DUMP_CMD="mariadb-dump"
elif command -v mysqldump &> /dev/null; then
    DUMP_CMD="mysqldump"
else
    echo "[ERROR] Neither mariadb-dump nor mysqldump found in PATH."
    exit 1
fi

trap 'echo "[ERROR] Dump failed. Removing partial file..."; rm -f "$BACKUP_FILE"' ERR

"$DUMP_CMD" \
    --host="$DB_HOST" \
    --port="$DB_PORT" \
    --user="$DB_USER" \
    --password="$DB_PASS" \
    --single-transaction \
    --quick \
    --routines \
    --triggers \
    "$DB_NAME" | gzip > "$BACKUP_FILE"

trap - ERR

if [ ! -s "$BACKUP_FILE" ]; then
    echo "[ERROR] Created backup file is empty."
    rm -f "$BACKUP_FILE"
    exit 1
fi

FILESIZE=$(du -h "$BACKUP_FILE" | cut -f1)
echo "[OK] Backup created: $(basename "$BACKUP_FILE") ($FILESIZE)"

find "$BACKUP_DIR" -name "gravit_*.sql.gz" -type f -mtime +"$KEEP_DAYS" -exec rm -f {} \;
echo "[$(date)] Backup completed."
