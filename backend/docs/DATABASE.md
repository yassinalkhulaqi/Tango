# Database setup and migrations

The API uses PostgreSQL 16 through Prisma 5. Redis is a cache only — the
database is the source of truth. All commands below run from `backend/`.

## Prerequisites

Prisma reads `DATABASE_URL` from `.env` (copy `.env.example` first). Even
offline schema checks need the variable to be present:

```bash
cp .env.example .env
# edit DATABASE_URL, JWT_ACCESS_SECRET, JWT_REFRESH_SECRET
```

## Development

```bash
npm install                 # postinstall runs `prisma generate`
npm run prisma:generate     # regenerate the typed client after schema edits
npm run prisma:migrate      # prisma migrate dev — create/apply a migration
npm run prisma:seed         # idempotent deterministic seed data
npm run prisma:studio       # browse tables
```

`prisma migrate dev` creates a new timestamped migration whenever
`prisma/schema.prisma` changes. Commit both the schema and the generated
`prisma/migrations/<timestamp>_<name>/migration.sql`.

## Production / CI deploy

```bash
npm ci
npm run prisma:generate
npm run prisma:migrate:deploy   # applies only checked-in migrations
npm run prisma:seed             # optional for demo/staging environments
npm run build
npm start
```

Never run `prisma migrate dev` in production: it can reset a dev database.
`migrate deploy` is non-interactive and safe to repeat — already-applied
migrations are skipped.

## Seed behavior

`prisma/seed.ts` is **idempotent**: every record is written with `upsert`
using a stable id or unique slug. Running it twice produces the same state.
Seeded data includes categories, courses, modules, lessons, quizzes, badges,
demo users, friendships and posts. Demo accounts use bcrypt-hashed passwords
from `.env.example` placeholders — replace credentials before exposing an
environment publicly.

## Validation checklist

Additional checks (the BOM one is enforced by a unit test):

- Migration SQL files are UTF-8 **without** a BOM. PostgreSQL rejects a leading
  BOM with `syntax error at or near "\u{feff}"`.
- Migrations and the schema do not drift:

  ```bash
  npx prisma migrate deploy
  npx prisma migrate diff \
    --from-url "$DATABASE_URL" \
    --to-schema-datamodel prisma/schema.prisma \
    --exit-code   # exits 0 with "No difference detected."
  ```
- `DATABASE_URL` is set (otherwise even `npx prisma validate` fails with P1012).
- `npx prisma validate` reports the schema is valid.
- `backend/prisma/migrations/migration_lock.toml` declares `postgresql`.
- The initial migration is checked into Git, not just generated locally.
- The seed script contains no raw `create`/`deleteMany` calls for seeded rows.

## Backups and restore

```bash
# From backend/, with DATABASE_URL exported:
npm run db:backup -- /var/backups/codebro     # pg_dump custom format, 14-day retention
CONFIRM_RESTORE=yes npm run db:restore -- /var/backups/codebro/codebro-20261213T140425Z.dump
```

- `BACKUP_RETENTION` controls how many dumps are kept (default 14, `0` disables pruning).
- Restore is destructive (`--clean --if-exists`) and refuses to run without `CONFIRM_RESTORE=yes`.
- Schedule the backup with cron/systemd-timer, copy dumps off-host, and test a restore quarterly.
- Verified drill: dump the seeded test database, restore into an empty database, row counts match.

## Rollback

Prisma does not auto-rollback deployed migrations. To undo a change, author a
new forward migration that reverses it and deploy that; do not edit an already
applied migration file. For local development only, `prisma migrate reset`
drops the database and re-applies all migrations plus the seed.

## Real-infrastructure tests

`test/api.e2e-spec.ts` boots the full application against a real PostgreSQL and
Redis and is skipped automatically when `DATABASE_URL` is absent:

```bash
export DATABASE_URL="postgresql://codebro:codebro-test@localhost:5432/codebro_test?schema=public"
export SEED_DEMO_PASSWORD="demo-pass-123"
npm run prisma:migrate:deploy
npm run prisma:seed
npm run test:e2e
```

CI runs the same flow with Postgres 16 and Redis 7 service containers.
