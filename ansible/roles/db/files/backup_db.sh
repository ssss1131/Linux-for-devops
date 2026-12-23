#!/bin/bash
set -euo pipefail

source /etc/nc-ttp/backup.env

TS=$(date +%Y%m%d_%H%M%S)
FILE="$BACKUP_DIR/nc_ttp_${TS}.sql.gz"

sudo -u postgres pg_dump nc_ttp | gzip > "$FILE"
echo "Backup saved: $FILE"

find "$BACKUP_DIR" -name '*.sql.gz' -mtime +"$KEEP_DAYS" -delete

SSH="ssh -i $SSH_KEY -o BatchMode=yes -o ConnectTimeout=10 -o StrictHostKeyChecking=accept-new"

rsync -a -e "$SSH" "$BACKUP_DIR"/ "$OFFSITE"
echo "Copied to $OFFSITE"

if [ -n "$CLOUD" ]; then
  if rsync -a -e "$SSH" "$BACKUP_DIR"/ "$CLOUD"; then
    echo "Copied to cloud $CLOUD"
  else
    echo "Cloud copy FAILED, local copies are fine"
  fi
fi
