# CodeBro Backend

Production-grade NestJS 11 / TypeScript / Prisma 5 API for the CodeBro Flutter app.

- Node 20, PostgreSQL 16, Redis 7
- JWT access tokens + rotating refresh tokens (bcrypt hashes at rest)
- Per-account login lockout (5 failures, then 1 min / 5 min / 15 min / 1 h backoff) + audit trail
- Global `/api/v1` prefix, Swagger at `/api/docs`
- Envelopes: lists `{ data, meta: { nextCursor, hasMore, total? } }`, errors `{ error: { code, message, details? } }`, camelCase JSON
- Global `ValidationPipe` (whitelist + transform), helmet, throttling, guards, exception filter

## Setup

```bash
cd backend
npm install                 # postinstall runs `prisma generate`
cp .env.example .env        # fill in real secrets; never commit .env
npm run prisma:migrate      # dev: apply checked-in migrations / create new ones
npm run prisma:seed         # deterministic demo data
npm run dev                 # http://localhost:3000/api/v1
```

If `prisma generate` did not run, run `npm run prisma:generate` manually before build/test.

## Environment variables

| Variable | Example | Purpose |
| --- | --- | --- |
| `NODE_ENV` | `development` | Runtime mode |
| `PORT` | `3000` | HTTP port |
| `API_PREFIX` | `api/v1` | Global route prefix |
| `SWAGGER_PATH` | `api/docs` | Swagger UI path |
| `CORS_ORIGINS` | `http://localhost:3000,http://10.0.2.2:3000` | Comma-separated CORS allowlist |
| `DATABASE_URL` | `postgresql://user:pass@localhost:5432/codebro?schema=public` | Prisma connection string |
| `REDIS_ENABLED` | `true` | Set `false` to force Postgres-only leaderboards |
| `REDIS_HOST` / `REDIS_PORT` / `REDIS_DB` / `REDIS_PASSWORD` | `localhost` / `6379` / `0` / `` | ioredis connection |
| `JWT_ACCESS_SECRET` / `JWT_REFRESH_SECRET` | long random strings | Separate signing secrets |
| `MFA_ENCRYPTION_KEY` | base64 32 bytes | Encrypts TOTP secrets at rest (falls back to HKDF from the access secret) |
| `JWT_ACCESS_TTL` / `JWT_REFRESH_TTL` | `15m` / `7d` | Token lifetimes |
| `BCRYPT_ROUNDS` | `12` | Password/token hash cost |
| `THROTTLE_TTL` / `THROTTLE_LIMIT` | `60000` / `100` | Rate limiting window (ms) / max requests |
| `BODY_LIMIT` | `1mb` | Max JSON/urlencoded request body size |
| `TRUST_PROXY` | `false` | Express `trust proxy` value (`true`, hop count, or subnet) |
| `LOG_LEVEL` | `info` | `error` \| `warn` \| `info` \| `debug` \| `verbose` |
| `METRICS_TOKEN` | unset | When set, `/metrics` requires `Authorization: Bearer <token>` |
| `PRISMA_LOG` | `false` | Enable Prisma query logging |
| `PRISMA_SKIP_CONNECT` | `false` | Skip `$connect()` (unit tests only) |
| `SEED_DEMO_PASSWORD` | choose one (required to seed) | Password for the 12 seeded demo users |
| `AUTH_THROTTLE_TTL` / `AUTH_THROTTLE_LIMIT` | `60000` / `10` | Stricter throttle for `/auth/*` endpoints |

## Endpoint table

All paths are relative to `/api/v1`. `🔒` requires `Authorization: Bearer <accessToken>`.

| Method | Path | Auth | Description |
| --- | --- | --- | --- |
| POST | `/auth/register` | – | Register, returns access + refresh tokens |
| POST | `/auth/login` | – | Log in |
| POST | `/auth/refresh` | – | Rotate refresh token, issue new pair |
| POST | `/auth/logout` | 🔒 | Revoke refresh token(s) |
| POST | `/auth/forgot-password` | – | Issue a single-use reset token (generic response) |
| POST | `/auth/reset-password` | – | Set a new password with that token, revoking sessions |
| GET | `/auth/me` | 🔒 | Current user |
| POST | `/auth/mfa/challenge` | – | Exchange an MFA challenge token + TOTP/recovery code for tokens |
| GET | `/auth/mfa` | 🔒 | MFA status (enabled / pending) |
| POST | `/auth/mfa/enroll` | 🔒 | Start TOTP enrollment (secret returned once) |
| POST | `/auth/mfa/confirm` | 🔒 | Confirm TOTP; returns recovery codes once |
| POST | `/auth/mfa/verify` | 🔒 | Verify a TOTP/recovery code for step-up |
| POST | `/auth/mfa/disable` | 🔒 | Disable MFA (requires a valid code) |
| POST | `/auth/mfa/recovery-codes` | 🔒 | Rotate recovery codes (requires a valid code) |
| POST | `/auth/step-up` | 🔒 | Re-verify the password, returns a short-lived step-up token |
| GET | `/auth/sessions` | 🔒 | Active sessions (device, last use, current) |
| DELETE | `/auth/sessions/:id` | 🔒 | Revoke one remote session |
| POST | `/auth/sessions/revoke-others` | 🔒 | Revoke every other session |
| POST | `/auth/change-password` | 🔒 | Change the password, keep the current session |
| GET | `/users/me/export` | 🔒 | Machine-readable export of all personal data |
| DELETE | `/users/me` | 🔒 | Permanently delete the account (password required) |
| GET | `/users/me`, `PATCH /users/me` | 🔒 | Profile read/update |
| GET/PATCH | `/users/settings` | 🔒 | User settings |
| GET | `/users/search?q=&limit=&cursor=` | 🔒 | Search users |
| GET | `/users/admin/overview` | 🔒 admin | Platform counts (role-gated) |
| GET | `/admin/audit-logs?actorId=&action=&from=&to=&limit=&cursor=` | 🔒 admin | Security audit trail (paginated) |
| GET | `/users/:id` | 🔒 | Public profile |
| GET | `/courses`, `/courses/categories` | 🔒 | Filtered/paginated courses and categories |
| GET | `/courses/:slug`, `/courses/:slug/modules`, `/courses/:slug/lessons` | 🔒 | Course detail, modules, lessons |
| GET | `/lessons/:id` | 🔒 | One lesson by id |
| POST | `/progress/enroll` | 🔒 | Enroll by `courseId` or `slug` |
| POST | `/progress/lessons/:lessonId/complete` | 🔒 | Complete lesson, award XP, advance quests |
| GET | `/progress/overall`, `/progress/courses/:slug`, `/progress/daily-quests` | 🔒 | Progress dashboard |
| GET | `/quizzes/:id` | 🔒 | Quiz without correct options |
| POST | `/quizzes/:id/attempts` | 🔒 | Submit answers, score, award XP |
| GET | `/quizzes/:id/attempts` | 🔒 | My attempts |
| GET | `/xp/summary`, `/xp/ledger` | 🔒 | XP totals and ledger |
| POST | `/streaks/check-in`, `/streaks/freeze` | 🔒 | Check in / use a freeze |
| GET | `/streaks/stats` | 🔒 | Streak summary + events |
| GET | `/achievements/badges`, `/achievements/me` | 🔒 | Badge catalogue / unlocked badges |
| POST | `/achievements/evaluate` | 🔒 | Evaluate and unlock badges |
| GET | `/leaderboard?period=weekly|monthly|allTime|friends`, `/leaderboard/me` | 🔒 | Rankings |
| POST/GET | `/social/friend-requests` | 🔒 | Send / list requests |
| POST | `/social/friend-requests/:id/accept|reject` | 🔒 | Handle requests |
| GET/DELETE | `/social/friends`, `/social/friends/:id` | 🔒 | Friends |
| POST/GET/DELETE | `/social/posts`, `/social/posts/:id` | 🔒 | Posts |
| POST/DELETE | `/social/posts/:id/like` | 🔒 | Likes |
| POST/GET | `/social/posts/:id/comments` | 🔒 | Comments |
| DELETE | `/social/comments/:id` | 🔒 | Delete own comment |
| GET | `/notifications`, `/notifications/unread-count` | 🔒 | Notifications |
| PATCH | `/notifications/:id/read`, `/notifications/read-all` | 🔒 | Mark read |
| GET | `/health` | – | Full dependency health snapshot |
| GET | `/metrics` | – | Prometheus metrics (optional `METRICS_TOKEN` bearer) |
| GET | `/health/live` | – | Liveness probe (process only) |
| GET | `/health/ready` | – | Readiness probe (503 when the database is unreachable) |

## OpenAPI

`openapi.json` is committed and generated from the application:

```bash
npm run openapi:generate   # writes openapi.json (no DB needed)
```

CI regenerates it and fails on drift; a unit spec checks the contract invariants.
The human-readable reference is [`docs/API.md`](../docs/API.md).

## Architecture

```
src/
  main.ts                 bootstrap: helmet, CORS, prefix, pipes, filters, Swagger
  app.module.ts           global config/throttler/guards + feature modules
  prisma/                 PrismaService (global), PrismaModule
  redis/                  RedisService (global, lazy ioredis), RedisModule
  common/                 guards, decorators, filter, pagination, xp/streak math, mappers
  modules/                auth, users, courses, progress, quiz, xp, streaks,
                          achievements, leaderboard, social, notifications, health
prisma/                   schema.prisma, seed.ts
test/                     auth.e2e-spec.ts
```

- `JwtAuthGuard` verifies the access token and populates `req.user`; `RolesGuard` enforces `@Roles(...)`; `@Public()` opts out.
- `AllExceptionsFilter` maps Prisma/HTTP/validation errors to the error envelope.
- XP mutations are transactional (`user.xp` + `XPTransaction`) and update Redis leaderboard z-sets best-effort; leaderboard reads fall back to PostgreSQL.
- All list endpoints use cursor pagination with `limit + 1` lookahead.

## Tests

```bash
npm run test       # unit specs (no database, no Redis)
npm run test:e2e   # mocked auth e2e + full-app e2e when DATABASE_URL is set
npm run test:cov   # coverage
npm run lint
npm run build
```

`test/auth.e2e-spec.ts` runs around `AuthController` with mocked providers and
needs no services. `test/api.e2e-spec.ts` boots the real `AppModule` against
PostgreSQL and Redis (migrations + seed required) and is skipped when
`DATABASE_URL` is unset. Demo login password comes from `SEED_DEMO_PASSWORD`
(required; the seed refuses to run without it).

## Docker

```bash
cp .env.example .env   # fill in POSTGRES_PASSWORD, REDIS_PASSWORD, JWT secrets, CORS_ORIGINS
docker compose up -d --build
docker compose exec backend node dist/main.js   # already running; seed only if you need demo data
```

`docker-compose.yml` starts PostgreSQL 16, Redis 7, a one-shot `migrate` service
(`prisma migrate deploy`) and the backend, which waits for the migration to finish. The Dockerfile
uses a builder stage and a production-only, non-root runtime image with a healthcheck.
`POSTGRES_PASSWORD`, `REDIS_PASSWORD`, `JWT_ACCESS_SECRET`, `JWT_REFRESH_SECRET` and `CORS_ORIGINS`
are required; compose refuses to start with placeholders missing instead of silently falling back.

## Limitations

- No email provider is bundled. `forgot-password` creates a hashed, single-use token and returns a generic response; set `PASSWORD_RESET_RETURN_TOKEN=true` in dev to return the raw token for client testing. Email delivery can be added behind the same service method.
- Weekly/monthly leaderboards rank by XP earned in the UTC window from the `XPTransaction` ledger. Redis caches are keyed by window, expire after five minutes, and are incremented on XP award; friend boards are invalidated on mutation.
- XP is a single lifetime counter on `User` (no decay); time-window totals always come from the ledger.
