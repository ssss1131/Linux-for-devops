#!/bin/bash
set -euo pipefail

source /etc/nc-ttp/backup.env

TS=$(date +%Y%m%d_%H%M%S)
FILE="$BACKUP_DIR/nc_ttp_${TS}.sql.gz"

sudo -u postgres pg_dump nc_ttp | gzip > "$FILE"
echo "Backup saved: $FILE"

find "$BACKUP_DIR" -name '*.sql.gz' -mtime +"$KEEP_DAYS" -delete

rsync -a -e "ssh -i $SSH_KEY -o BatchMode=yes -o StrictHostKeyChecking=accept-new" "$BACKUP_DIR"/ "$OFFSITE"
echo "Copied to $OFFSITE"
