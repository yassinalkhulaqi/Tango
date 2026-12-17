# Release checklist

State at handoff: `release/ready-for-deploy` contains every branch below and passes all gates.
`main` is untouched; merges happen through pull requests.

## Branch inventory

### Stacked chain (merge in this exact order)

Each branch contains the previous one, so PRs must be merged top-down.

| # | Branch | Feature |
|---|---|---|
| 1 | `feat/auth-email-verification` | single-use email verification (API, client banner/screen) |
| 2 | `feat/social-moderation` | blocking, reports, MODERATOR queue |
| 3 | `feat/admin-moderation` | ADMIN suspension/unsuspension API |
| 4 | `feat/notifications-preferences` | per-type matrix, quiet hours, central dispatch |
| 5 | `feat/avatar-upload` | multipart avatar upload, storage abstraction, client picker |
| 6 | `perf/backend-query-audit` | benchmark harness, N+1 fix, feed indexes |
| 7 | `feat/client-error-reporting` | opt-in redacted local crash buffer |
| 8 | `feat/client-offline-cache` | persistent cache, stale-while-revalidate |
| 9 | `feat/client-deep-links` | guarded deep links, API-backed course route |
| 10 | `feat/a11y-audit` | contrast fix, scaling tests, accessibility docs |
| 11 | `feat/i18n-completeness` | strict catalogue parity gate, RTL golden |
| 12 | `perf/client-web-budget` | web bundle budget enforced in CI |
| 13 | `release/ready-for-deploy` | integration of everything + this checklist |

### Independent branches (already integrated into `release/ready-for-deploy`)

| Branch | Content | Conflict resolution |
|---|---|---|
| `sec/pin-actions-shas` | GitHub Actions pinned to commit SHAs | merged cleanly |
| `sec/access-token-denylist` | access tokens invalidated on logout (Redis denylist) | import block in `auth.service.ts` |
| `feat/observability-metrics` | Prometheus metrics (`/metrics`, interceptor) | `app.module.ts` imports/providers, `CHANGELOG.md` |

### Intentionally not included

- `audit/repository-baseline` - a planning snapshot superseded by `ROADMAP.md` / `PROGRESS.md`.
  (The `audit/deep-audit-plan` commit arrived as ancestry of `sec/pin-actions-shas`; it only adds
  `docs/PRODUCTION_READINESS_PLAN.md`.)

## Verification (run on `release/ready-for-deploy`)

| Gate | Result |
|---|---|
| `flutter analyze` | clean |
| `dart format --set-exit-if-changed lib test` | clean |
| `flutter test` | **482 passed** |
| `flutter build web` | builds (budget check passes) |
| backend `npm run lint` / `npm run build` | clean |
| backend `npm test` | **283 passed, 42 suites** |
| backend `npm run test:e2e` (real PostgreSQL 16 + Redis 7) | **23 passed** |
| `npm audit --omit=dev` | 0 production vulnerabilities |
| Prisma migration drift | none |

## Deploy steps

1. **Merge the PRs** in the order above. The three independent branches are already part of
   `release/ready-for-deploy`; merge that branch last (or push it directly as the release PR).
2. **Backend**
   - Set the environment from `docs/DEPLOYMENT.md` (JWT secrets, `CORS_ORIGINS`, database, Redis,
     `UPLOAD_DIR` on a persistent volume, `METRICS_TOKEN` if metrics are exposed publicly).
   - Keep `PASSWORD_RESET_RETURN_TOKEN=false` and `EMAIL_VERIFICATION_RETURN_TOKEN=false`.
   - `cd backend && npm ci && npm run prisma:migrate:deploy && npm run build && npm run start:prod`
     (or `docker compose up -d --build`).
3. **Client**
   - `flutter build web --release --dart-define=API_BASE_URL=https://api.codebro.dev/api/v1`
   - `flutter build appbundle --release --flavor prod --dart-define=FLAVOR=prod`
   - `flutter build ipa --release --flavor prod --dart-define=FLAVOR=prod`
4. **Post-deploy smoke test**: `GET /api/v1/health/ready`, register/login, upload an avatar,
   toggle a notification preference, open a deep link while signed out (it must go through
   login and then resume).

## Rollback

- Backend: redeploy the previous image; every migration in this release is additive
  (new tables, nullable columns, indexes) so the previous version keeps working.
- Client: stores keep the previous build until review; web can be redeployed from the previous
  artifact.

## Manual steps and external blockers

- **Push access** - the sandbox has no GitHub credentials; branches are local (see `BLOCKERS.md`).
- **Docker** - not available here; the compose stack was reviewed statically and mirrored by CI.
- **Android/iOS builds** - no SDK/Xcode in the sandbox; CI covers the native builds.
- **Email and push providers** - none are bundled. Verification/reset tokens are returned only in
  development (`*_RETURN_TOKEN=true`); production needs a transactional email provider and a
  push provider wired to `NotificationsService.deliverPush`. Quiet hours currently silence push
  only, since no push channel exists yet.
- **Store submission** - metadata is in `docs/store/`, but signing keys and store accounts are
  outside this repository.

## Known limitations

- The access token is a stateless JWT: suspension blocks login/refresh immediately and existing
  access tokens lapse within their 15-minute lifetime (logout uses the Redis denylist).
- Avatar storage is local disk; a cloud bucket only needs to implement `FileStorage`.
- White-on-brand-gradient labels and hairline card borders do not meet WCAG AA
  (`docs/ACCESSIBILITY.md`).
