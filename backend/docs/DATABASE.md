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

- `DATABASE_URL` is set (otherwise even `npx prisma validate` fails with P1012).
- `npx prisma validate` reports the schema is valid.
- `backend/prisma/migrations/migration_lock.toml` declares `postgresql`.
- The initial migration is checked into Git, not just generated locally.
- The seed script contains no raw `create`/`deleteMany` calls for seeded rows.

## Rollback

Prisma does not auto-rollback deployed migrations. To undo a change, author a
new forward migration that reverses it and deploy that; do not edit an already
applied migration file. For local development only, `prisma migrate reset`
drops the database and re-applies all migrations plus the seed.
