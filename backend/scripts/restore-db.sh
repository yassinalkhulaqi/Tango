#!/usr/bin/env bash
# Restores a pg_dump custom-format backup into a database.
#
#   CONFIRM_RESTORE=yes DATABASE_URL=... ./scripts/restore-db.sh backups/codebro-....dump
#
# The target database must already exist. Restoration replaces conflicting
# objects (--clean --if-exists), so double-check DATABASE_URL first: this is
# destructive.
set -euo pipefail

# Prisma URLs carry ?schema=public, which libpq rejects; drop only that param.
db_url() {
  local url="$1"
  if [[ "$url" == *"schema="* ]]; then
    url="$(printf '%s' "$url" | sed -E 's/[?&]schema=[^&]*//')"
  fi
  printf '%s' "$url"
}

BACKUP_FILE="${1:-}"
if [ -z "$BACKUP_FILE" ] || [ ! -f "$BACKUP_FILE" ]; then
  echo "usage: $0 <backup.dump>" >&2
  exit 1
fi
if [ -z "${DATABASE_URL:-}" ]; then
  echo "DATABASE_URL is required" >&2
  exit 1
fi
if [ "${CONFIRM_RESTORE:-}" != "yes" ]; then
  echo "Refusing to restore without CONFIRM_RESTORE=yes (this is destructive)" >&2
  exit 1
fi
if ! command -v pg_restore >/dev/null 2>&1; then
  echo "pg_restore not found (install postgresql-client)" >&2
  exit 1
fi

TARGET_URL="$(db_url "$DATABASE_URL")"
echo "restoring $BACKUP_FILE into ${TARGET_URL%%\?*}"
pg_restore --clean --if-exists --no-owner --no-acl --dbname="$TARGET_URL" "$BACKUP_FILE"
echo "restore complete"
