# Deployment Guide

> How to put CodeBro (Tango) into production: the API, the database, the cache and the client.
> Companion documents: [`ARCHITECTURE.md`](ARCHITECTURE.md), [`API.md`](API.md),
> [`PRIVACY.md`](PRIVACY.md), [`../SECURITY.md`](../SECURITY.md),
> [`../backend/docs/DATABASE.md`](../backend/docs/DATABASE.md).

## 1. Topology

```
Internet ── TLS ──> reverse proxy ──> API container(s) ──> PostgreSQL 16
                                              └──────────> Redis 7 (optional accelerator)
Static web client ──> CDN / static host ──HTTPS──> API
Mobile clients ──> stores ──HTTPS──> API
```

Minimum production footprint: one API instance, PostgreSQL with backups, a TLS terminator.
Redis is recommended (leaderboard performance) but not required - the API falls back to
PostgreSQL.

## 2. Prerequisites

| Item | Notes |
| --- | --- |
| Linux host (2 vCPU / 2 GB RAM minimum) | Docker 24+ and Compose v2 for the container path |
| Domain + TLS certificate | Terminate TLS at a proxy (Caddy, nginx, cloud LB) |
| PostgreSQL 16 | Managed service or container with persistent volume |
| Redis 7 | Optional but recommended |
| GitHub access | To fetch the branch you deploy |

## 3. Configuration

Generate high-entropy secrets (never reuse, never commit):

```bash
openssl rand -base64 48   # JWT_ACCESS_SECRET
openssl rand -base64 48   # JWT_REFRESH_SECRET
openssl rand -base64 32   # MFA_ENCRYPTION_KEY (exactly 32 bytes)
openssl rand -base64 24   # POSTGRES_PASSWORD / REDIS_PASSWORD
```

| Variable | Required | Production guidance |
| --- | --- | --- |
| `NODE_ENV` | yes | `production` |
| `PORT` | no | `3000` |
| `API_PREFIX` | no | `api/v1` |
| `CORS_ORIGINS` | **yes** | exact client origins, comma-separated, never `*` |
| `DATABASE_URL` | **yes** | `postgresql://user:pass@host:5432/db?schema=public` |
| `JWT_ACCESS_SECRET` / `JWT_REFRESH_SECRET` | **yes** | different, ≥ 32 random bytes |
| `JWT_ACCESS_TTL` / `JWT_REFRESH_TTL` | no | `15m` / `7d` |
| `MFA_ENCRYPTION_KEY` | recommended | base64 32 bytes; required to decrypt TOTP secrets across restarts |
| `BCRYPT_ROUNDS` | no | `12` |
| `REDIS_ENABLED` / `REDIS_HOST` / `REDIS_PORT` / `REDIS_PASSWORD` | no | enable in production |
| `THROTTLE_TTL` / `THROTTLE_LIMIT` | no | `60000` / `100` |
| `BODY_LIMIT` | no | `1mb` (raise only if a feature needs it) |
| `TRUST_PROXY` | recommended | hop count behind your proxy (e.g. `1`) |
| `LOG_LEVEL` | no | `info` |
| `PASSWORD_RESET_RETURN_TOKEN` | no | **must be false** in production |
| `EMAIL_VERIFICATION_TTL` | no | `24h` |
| `UPLOAD_DIR` | recommended | writable persistent volume for uploaded media (default `uploads`) |
| `PUBLIC_MEDIA_BASE_URL` | recommended | public base for media URLs (default `/api/v1/media`) |
| `EMAIL_VERIFICATION_RETURN_TOKEN` | no | **must be false** in production |
| `SEED_DEMO_PASSWORD` | seed only | never set in production |

The API refuses to start without the JWT secrets and `CORS_ORIGINS`.

## 4. Database

```bash
cd backend
npm ci
npm run prisma:generate
DATABASE_URL=... npm run prisma:migrate:deploy   # applies checked-in migrations only
```

- Verify zero drift: `npx prisma migrate diff --from-url "$DATABASE_URL" --to-schema-datamodel prisma/schema.prisma --exit-code`.
- Do **not** run `prisma migrate dev` or `prisma db seed` in production (the seed creates demo
  users with a known password).
- Backups: `pg_dump` nightly + WAL archiving if your provider offers it; test a restore quarterly.

## 5. Deploy with Docker Compose (recommended)

On the server, from a checkout of the branch to deploy:

```bash
cd backend
cp .env.example .env    # fill in the required values from §3
docker compose up -d --build
docker compose ps      # backend should become healthy
```

Compose starts PostgreSQL, Redis, a one-shot `migrate` service (`prisma migrate deploy`) and the
API, which waits for the migration to complete. The API container runs as a non-root user,
handles `SIGTERM` gracefully (`dumb-init`), and exposes a healthcheck. Uploaded media (avatars)
is persisted on the `uploads-data` named volume - include that volume in backups alongside
PostgreSQL if avatars matter.

Reverse proxy (nginx example):

```nginx
server {
  listen 443 ssl http2;
  server_name api.example.com;
  ssl_certificate     /etc/letsencrypt/live/api.example.com/fullchain.pem;
  ssl_certificate_key /etc/letsencrypt/live/api.example.com/privkey.pem;

  client_max_body_size 1m;

  location / {
    proxy_pass http://127.0.0.1:3000;
    proxy_set_header Host $host;
    proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    proxy_set_header X-Forwarded-Proto $scheme;
  }
}
```

Set `TRUST_PROXY=1` when exactly one proxy sits in front of the API.

## 6. Deploy without Docker

```bash
cd backend
npm ci
npm run prisma:generate
npm run build
DATABASE_URL=... npm run prisma:migrate:deploy
# environment from §3 exported or in a systemd EnvironmentFile
node dist/main.js
```

Run it under systemd (or another supervisor) with `Restart=always`, a dedicated unprivileged
user, and `KillSignal=SIGTERM` so the shutdown hooks drain requests and close Prisma/Redis.

## 7. Client releases

### Web
```bash
flutter build web --release \
  --dart-define=FLAVOR=prod \
  --dart-define=API_BASE_URL=https://api.example.com/api/v1
```
Upload `build/web/` to any static host/CDN. Configure the host to serve `index.html` for
unknown routes (SPA fallback) and to cache hashed assets aggressively.

### Android
```bash
flutter build appbundle --release --flavor prod --dart-define=FLAVOR=prod
```
Requires your release keystore (`android/key.properties`, git-ignored). Upload the `.aab` to
Play Console. Review permissions and the data-safety form against
[`PRIVACY.md`](PRIVACY.md).

### iOS
```bash
flutter build ipa --release --flavor prod --dart-define=FLAVOR=prod
```
Requires Xcode, signing certificates and an App Store Connect record. Provide the privacy
policy URL and App Privacy answers consistent with `docs/PRIVACY.md`.

### API base URL
The client reads `API_BASE_URL` (and `FLAVOR`) from `--dart-define`; see `lib/app/config.dart`.
Release builds must point at an `https://` origin.

## 8. Operations

| Task | Command |
| --- | --- |
| Logs | `docker compose logs -f backend` |
| Health | `curl -fsS https://api.example.com/api/v1/health/ready` |
| Restart | `docker compose restart backend` |
| Upgrade | `git pull` → `docker compose up -d --build` (migrations run first) |
| Rollback | redeploy the previous image/tag, then restore the DB from the pre-upgrade backup if a migration was destructive |
| Scale | run more API replicas behind the proxy; keep one migrator |

Monitoring checklist:

- Scrape `GET /api/v1/metrics` (Prometheus format) and alert on 5xx rate, p95 latency and
  `auth_failures_total`; set `METRICS_TOKEN` if the endpoint is reachable outside a private network.
- Alert on `/health/ready` failing for > 2 min.
- Alert on 5xx rate and p95 latency at the proxy.
- Watch PostgreSQL connections/disk and Redis memory.
- Ship logs to a durable sink; keep `X-Request-Id` searchable for support.

## 9. Post-deploy verification

```bash
curl -fsS https://api.example.com/api/v1/health/live
curl -fsS https://api.example.com/api/v1/health/ready
curl -fsS -X POST https://api.example.com/api/v1/auth/login \
  -H 'Content-Type: application/json' \
  -d '{"email":"you@example.com","password":"..."}'
```

Then: register a throwaway account, complete a lesson, check the leaderboard, enable MFA, log
out and back in.

## 10. Troubleshooting

| Symptom | Likely cause |
| --- | --- |
| API exits on boot with "JWT_ACCESS_SECRET must be configured" | Missing secret in the environment |
| API exits with "CORS_ORIGINS must contain at least one allowed origin" | Empty CORS list |
| `prisma migrate deploy` fails with `syntax error at or near` | Migration file corrupted (a BOM is rejected by Postgres) |
| 401 loops after login | Client clock skew or wrong `JWT_*` secret between instances |
| Leaderboard slow / stale | Redis unreachable - it falls back to PostgreSQL |
| `P1001` from Prisma | `DATABASE_URL` host/port wrong or DB not ready |
| All requests 429 | `THROTTLE_LIMIT` too low or a proxy not setting `X-Forwarded-For` correctly |

## 11. Security checklist before going live

- [ ] Secrets are unique, random and stored in a secret manager (not in git, not in compose)
- [ ] TLS everywhere; HTTP redirects to HTTPS; HSTS at the proxy
- [ ] `CORS_ORIGINS` restricted to real client origins
- [ ] `PASSWORD_RESET_RETURN_TOKEN=false`, no demo seed in production
- [ ] Database and Redis not publicly exposed; strong passwords; firewall rules
- [ ] Backups scheduled and a restore has been tested
- [ ] Probes and alerts wired; logs retained with a defined period
- [ ] `npm audit --omit=dev` clean; container image built from the reviewed Dockerfile
- [ ] Privacy policy published and consistent with [`PRIVACY.md`](PRIVACY.md)
