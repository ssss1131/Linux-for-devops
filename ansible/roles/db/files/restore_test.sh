#!/bin/bash
set -euo pipefail

source /etc/nc-ttp/backup.env

TEST_DB=nc_ttp_restore_test
LAST=$(find "$BACKUP_DIR" -name '*.sql.gz' | sort | tail -n 1)

if [ -z "$LAST" ]; then
  echo "Restore test FAILED: no backups in $BACKUP_DIR"
  exit 1
fi

sudo -u postgres dropdb --if-exists "$TEST_DB"
sudo -u postgres createdb "$TEST_DB"
gunzip -c "$LAST" | sudo -u postgres psql -q -v ON_ERROR_STOP=1 -d "$TEST_DB" > /dev/null
TABLES=$(sudo -u postgres psql -tAc "SELECT count(*) FROM pg_tables WHERE schemaname = 'public'" -d "$TEST_DB")
sudo -u postgres dropdb "$TEST_DB"

if [ "$TABLES" -lt 3 ]; then
  echo "Restore test FAILED: $LAST has only $TABLES tables"
  exit 1
fi
echo "Restore test OK: $LAST has $TABLES tables"
