#!/bin/bash
set -eo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SQL_FILE="$SCRIPT_DIR/add_donate_tables.sql"

DB_HOST="${DB_HOST:-127.0.0.1}"
DB_PORT="${DB_PORT:-3306}"
DB_USER="${DB_USER:-gravit}"
DB_PASS="${DB_PASS:-CHANGE_ME_DB_PASSWORD}"
DB_NAME="${DB_NAME:-gravit}"

echo "Target: $DB_NAME on $DB_HOST:$DB_PORT (User: $DB_USER)"

if [ ! -f "$SQL_FILE" ]; then
    echo "[ERROR] SQL migration file not found: $SQL_FILE"
    exit 1
fi

echo "[1/3] Creating safety backup before migration..."
if [ -f "$SCRIPT_DIR/backup_db.sh" ]; then
    bash "$SCRIPT_DIR/backup_db.sh"
else
    echo "[WARN] backup_db.sh not found, skipping safety backup."
fi

echo "[2/3] Applying $SQL_FILE..."
if command -v mariadb &> /dev/null; then
    CLI_CMD="mariadb"
elif command -v mysql &> /dev/null; then
    CLI_CMD="mysql"
else
    echo "[ERROR] Neither mariadb nor mysql client found in PATH."
    exit 1
fi

"$CLI_CMD" \
    --host="$DB_HOST" \
    --port="$DB_PORT" \
    --user="$DB_USER" \
    --password="$DB_PASS" \
    "$DB_NAME" < "$SQL_FILE"

echo "[3/3] Verifying database structure..."
VERIFY_SQL="SELECT 'users.balance' AS item, COUNT(*) AS status FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA='$DB_NAME' AND TABLE_NAME='users' AND COLUMN_NAME='balance' UNION ALL SELECT 'users.telegram_id', COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA='$DB_NAME' AND TABLE_NAME='users' AND COLUMN_NAME='telegram_id' UNION ALL SELECT 'donate_transactions table', COUNT(*) FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA='$DB_NAME' AND TABLE_NAME='donate_transactions';"

"$CLI_CMD" \
    --host="$DB_HOST" \
    --port="$DB_PORT" \
    --user="$DB_USER" \
    --password="$DB_PASS" \
    -e "$VERIFY_SQL"

echo "[OK] Migration completed."
