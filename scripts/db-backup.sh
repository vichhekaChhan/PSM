#!/usr/bin/env bash
# B2.8: back up the MySQL database from the running docker-compose stack.
# In k8s the same dump runs on a schedule via k8s/backup-cronjob.yaml.
set -euo pipefail
cd "$(dirname "$0")/.."

mkdir -p backups
ts=$(date +%Y%m%d-%H%M%S)
out="backups/parking_db-${ts}.sql"

docker exec parking-mysql sh -c \
  'exec mysqldump -uroot -p"$MYSQL_ROOT_PASSWORD" --single-transaction --routines parking_db' > "$out"

echo "Backup written: ${out} ($(wc -c < "$out") bytes)"
