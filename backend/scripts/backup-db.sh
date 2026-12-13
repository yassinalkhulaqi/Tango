#!/usr/bin/env bash
# Creates a compressed PostgreSQL backup from DATABASE_URL.
#
#   ./scripts/backup-db.sh [output-directory]
#
# Environment:
#   DATABASE_URL        required, postgresql://user:pass@host:5432/db
#   BACKUP_RETENTION    number of daily files to keep (default 14, 0 disables pruning)
#
# Output: <dir>/codebro-YYYYmmddTHHMMSSZ.dump (pg_dump custom format).
set -euo pipefail

# Prisma URLs carry ?schema=public, which libpq rejects; drop only that param.
db_url() {
  local url="$1"
  if [[ "$url" == *"schema="* ]]; then
    url="$(printf '%s' "$url" | sed -E 's/[?&]schema=[^&]*//')"
  fi
  printf '%s' "$url"
}

if [ -z "${DATABASE_URL:-}" ]; then
  echo "DATABASE_URL is required" >&2
  exit 1
fi
if ! command -v pg_dump >/dev/null 2>&1; then
  echo "pg_dump not found (install postgresql-client)" >&2
  exit 1
fi

OUT_DIR="${1:-backups}"
RETENTION="${BACKUP_RETENTION:-14}"
STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
mkdir -p "$OUT_DIR"
TARGET="$OUT_DIR/codebro-$STAMP.dump"

trap 'rm -f -- "$TARGET"' ERR
pg_dump --format=custom --no-owner --no-acl --file="$TARGET" "$(db_url "$DATABASE_URL")"
trap - ERR
chmod 600 "$TARGET"
echo "backup written: $TARGET ($(du -h "$TARGET" | cut -f1))"

if [ "$RETENTION" -gt 0 ] 2>/dev/null; then
  # shellcheck disable=SC2012
  ls -1t "$OUT_DIR"/codebro-*.dump 2>/dev/null | tail -n +"$((RETENTION + 1))" | while read -r old; do
    rm -f -- "$old"
    echo "pruned: $old"
  done
fi
