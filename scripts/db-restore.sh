#!/usr/bin/env bash
# B2.8: restore the MySQL database from a dump into the running compose stack.
#   ./scripts/db-restore.sh backups/parking_db-YYYYMMDD-HHMMSS.sql
set -euo pipefail

[ "$#" -eq 1 ] || { echo "usage: $0 <backup.sql>" >&2; exit 1; }
[ -f "$1" ] || { echo "no such file: $1" >&2; exit 1; }

docker exec -i parking-mysql sh -c \
  'exec mysql -uroot -p"$MYSQL_ROOT_PASSWORD" parking_db' < "$1"

echo "Restored parking_db from $1"
