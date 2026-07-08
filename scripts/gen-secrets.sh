#!/usr/bin/env bash
# Generates the runtime secrets for a local/demo deployment and writes a .env.
# Nothing here is committed — .env is git-ignored (A4: no secrets in source).
set -euo pipefail

cd "$(dirname "$0")/.."

if [[ -f .env ]]; then
  echo ".env already exists — refusing to overwrite. Delete it first if you mean to regenerate." >&2
  exit 1
fi

cat > .env <<EOF
DB_PASSWORD=$(openssl rand -hex 16)
JWT_SECRET=$(openssl rand -hex 32)
JWT_EXPIRATION=86400000
DDL_AUTO=update
PII_ENCRYPTION_KEY=$(openssl rand -base64 32)
CORS_ALLOWED_ORIGINS=https://localhost
EOF

chmod 600 .env
echo "Wrote .env with freshly generated secrets. Bring the stack up with: docker compose up -d --build"
