#!/bin/bash
set -euo pipefail

source /etc/nc-ttp/backup.env

FILE=${1:-$(find "$BACKUP_DIR" -name '*.sql.gz' | sort | tail -n 1)}

if [ ! -f "$FILE" ]; then
  echo "Backup file not found: $FILE"
  exit 1
fi

echo "Restoring database nc_ttp from $FILE"
sudo -u postgres dropdb --if-exists --force nc_ttp
sudo -u postgres createdb -O nc_ttp nc_ttp
gunzip -c "$FILE" | sudo -u postgres psql -q -v ON_ERROR_STOP=1 -d nc_ttp > /dev/null
echo "Restore done"
