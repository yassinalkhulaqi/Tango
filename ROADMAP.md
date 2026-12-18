# ROADMAP — Production Readiness

> **Status: complete.** All 32 branches are DONE (see `PROGRESS.md`); the release branch and
> deploy steps are in `RELEASE_CHECKLIST.md`.

> Generated from a full audit of `main` (`a5105f8`). State file: [`PROGRESS.md`](PROGRESS.md).
> Decisions: [`DECISIONS.md`](DECISIONS.md). External blockers: [`BLOCKERS.md`](BLOCKERS.md).

## 1. Current-state assessment

### Verified working
- **Backend** (NestJS 10 + Prisma 5 + Redis): 19 Jest suites / 123 tests pass, ESLint clean,
  `nest build` clean. Auth (JWT access + rotating refresh tokens hashed at rest, reuse detection,
  password reset with hashed single-use tokens), throttling (global + auth-specific), Helmet, strict
  CORS allow-list, global ValidationPipe (`whitelist`, `forbidNonWhitelisted`), global exception
  filter with request-id correlation, structured request logging, Swagger in non-prod, health
  module, pagination envelope, Redis leaderboard caching.
- **Client** (Flutter 3.50.3 / Dart 3.14.3): `flutter analyze` produces only `info`-level SDK-drift
  lints; `flutter test` → 359 passing, 2 golden failures (goldens were rendered with the older
  pinned SDK). 155 Dart files, 61 test files, 6 locales with RTL support, Riverpod + go_router,
  secure-storage sessions, Dio client with retry policy.
- **Docs/CI**: README, CHANGELOG, UX_BLUEPRINT, project plan, release docs, GitHub Actions for
  Flutter analyze/format/test/coverage-floor/web-build + Android bundle + backend lint/build/test +
  a committed-credential grep.

### Broken / weak / missing (evidence)
| # | Finding | Evidence |
|---|---|---|
| 1 | CI pins Flutter 3.44.4 while the codebase now resolves against 3.50.x; 2 golden tests fail and 128 `info` lints appear on current stable | `flutter test`, `flutter analyze` |
| 2 | 12 npm production-dependency vulnerabilities (7 high), driven by `qs` via express/body-parser | `npm audit --omit=dev` |
| 3 | No graceful shutdown hooks; no HTTP body-size limit; no readiness/liveness split; no metrics | `backend/src/main.ts`, `health/` |
| 4 | No SECURITY.md, threat model, privacy/data-minimization doc, CONTRIBUTING.md, CODE_OF_CONDUCT.md | repo root |
| 5 | MFA is a client-side preview only (`PreviewMfaGateway`), no backend TOTP | `lib/features/authentication/data/mfa_repository.dart` |
| 6 | No email verification, no account deletion/data export, no session listing/revocation, no password change endpoint | `backend/src/modules/users`, `auth` |
| 7 | No audit log of security-relevant events | `backend/prisma/schema.prisma` |
| 8 | No per-account failed-login lockout (only IP throttling) | `auth.service.ts` |
| 9 | Backend e2e coverage is a single auth spec with mocked Prisma; no test against real Postgres/Redis | `backend/test/` |
| 10 | OpenAPI spec exists only at runtime; not committed, not linted, no API reference doc | `backend/src/main.ts` |
| 11 | Dockerfile uses `npm install` (not `npm ci`), runs as root, no healthcheck; compose falls back to placeholder secrets | `backend/Dockerfile`, `docker-compose.yml` |
| 12 | No deployment guide; release checklist is thin | `docs/release/` |
| 13 | No dependency automation (Dependabot/Renovate) or CodeQL | `.github/` |
| 14 | No error/crash reporting hooks or analytics interface in the client | `lib/core` |
| 15 | No offline cache for course catalog/lists in the client | `lib/features/courses` |
| 16 | No deep-link handling beyond go_router paths | `lib/app/router.dart` |
| 17 | i18n catalogues can drift; no enforced key-parity gate in CI for all locales | `test/features/i18n/` |
| 18 | No admin moderation surface (reports, user suspension) despite a `Role` field | `schema.prisma` |
| 19 | No social moderation (block/report) | `backend/src/modules/social` |
| 20 | No backup/restore runbook or scripts for Postgres | `backend/docs/DATABASE.md` |
| 21 | No query-performance audit or benchmark harness | backend |
| 22 | Client session refresh is not provably single-flight across concurrent 401s | `lib/core/network/api_client.dart` |
| 23 | No notification preferences / quiet hours | `notifications` module |
| 24 | Web build not verified locally; no bundle-size budget | CI only |
| 25 | No privacy policy / terms screens or store-readiness metadata in the client | `lib/features/settings` |

## 2. Branch backlog (prioritized)

Legend: **S** ≈ small (<400 lines), **M** ≈ medium (400–1000), **L** ≈ large (1000+).

### P0 — Critical bugs, toolchain and security

| # | Branch | Goal | Deliverables | Acceptance criteria | Size |
|---|---|---|---|---|---|
| 1 | `chore/sdk-toolchain-alignment` | Make the suite green on the SDK the codebase resolves against | Pin CI to Flutter 3.50.3, refresh `pubspec.lock`, regenerate goldens, silence only the SDK-drift deprecation class with justification, document SDK policy | `flutter analyze` exits 0, `flutter test` all green, CI uses the same version | M |
| 2 | `chore/backend-dependency-audit` | Eliminate known vulnerable production deps | `npm audit fix`/overrides for `qs`, bump NestJS patch line, lockfile refresh, tests still green | `npm audit --omit=dev` reports 0 (or justified in writing), 123+ tests pass | S |
| 3 | `chore/ci-pipeline-hardening` | CI that actually gates quality | Backend e2e job with Postgres+Redis services, concurrency groups, least-privilege `permissions`, Dependabot, CodeQL, coverage upload, pinned tool versions | Workflows valid (actionlint-equivalent review), all jobs defined and documented | M |
| 4 | `sec/backend-production-hardening` | Harden the running service | Graceful shutdown (Prisma/Redis), body limit, trust-proxy config, helmet config review, `/health/live` + `/health/ready`, Docker non-root + `npm ci` + healthcheck, compose without secret fallbacks, `.dockerignore` | Backend tests + build pass, health specs cover both probes, docs updated | M |
| 5 | `sec/security-docs-threat-model` | Security documentation | `SECURITY.md`, `docs/THREAT_MODEL.md` (STRIDE + trust boundaries), `docs/PRIVACY.md` (data inventory, minimization, retention), disclosure policy | Documents accurate vs code, reviewed links in README | M |
| 6 | `feat/backend-audit-log` | Security-relevant event trail | `AuditLog` model + migration, `AuditService`, hooks for login/logout/refresh-reuse/password-reset/MFA/account-deletion/role-change, admin query endpoint, tests | Migration applies, unit tests for every event, no PII beyond ids | L |
| 7 | `sec/auth-account-lockout` | Brute-force protection per account | Failed-attempt counters in Redis with exponential lockout, generic error responses, tests, audit events | Lockout + unlock tests, existing auth suite green | M |
| 8 | `sec/secret-hygiene` | No leaked secrets now or later | gitleaks config + full-history scan report, `.env.example` completeness check, pre-commit hook docs, CI job | History scan documented, config committed | S |

### P1 — Backend architecture & features

| # | Branch | Goal | Deliverables | Acceptance criteria | Size |
|---|---|---|---|---|---|
| 9 | `feat/auth-mfa-totp` | Real MFA end-to-end | Schema (`mfaSecret`, `mfaEnabled`, recovery codes), TOTP enroll/confirm/challenge/disable/step-up endpoints, recovery-code rotation, client repository replacing `PreviewMfaGateway`, tests both sides | Enroll → challenge → login flow works in tests; previews removed | L |
| 10 | `feat/auth-email-verification` | Verified accounts | Verification token model, send/confirm endpoints (dev return-token mode), client banner + gate, tests | Token single-use/expiry tests | M |
| 11 | `feat/account-security-center` | User-owned security | Change password, list/revoke sessions, revoke-all, delete account (soft/anonymize + purge job), data export JSON, client screens wired, tests | Each endpoint tested incl. authorization | L |
| 12 | `feat/social-moderation` | Safer social graph | Block/unblock, report content/user, hidden-content filtering, admin review endpoints, tests | Blocked users cannot interact; report lifecycle tested | L |
| 13 | `feat/admin-moderation` | Operate the platform | Admin guard + endpoints (reports queue, suspend/unsuspend, audit trail), tests | Role guard enforced, audit events emitted | M |
| 14 | `feat/notifications-preferences` | Respect user attention | Per-type preferences, quiet hours, dispatch respects them, tests | Preference matrix tested | M |
| 15 | `feat/avatar-upload` | Real profile media | Multipart upload, MIME/size validation, storage abstraction (local disk in dev), client picker, tests | Rejects spoofed MIME, path traversal, oversize | L |
| 16 | `feat/observability-metrics` | Operable in prod | Prometheus metrics (request histogram, auth failures, cache hit/miss), `/metrics` guarded, docs | Metrics endpoint tested, no PII labels | M |
| 17 | `docs/openapi-static` | Contract consumers can trust | Committed `openapi.json`, generation script, spectral lint in CI, `docs/API.md` | Spec regenerates deterministically and lints clean | M |
| 18 | `test/backend-e2e-real-infra` | Prove it works with real infra | Postgres+Redis test harness (local install + CI services), e2e for auth, courses, quiz, xp, leaderboard, social | Suite passes locally and in CI definition | L |
| 19 | `chore/db-backups-migrations` | Recoverable data | Backup/restore scripts, retention runbook, migration safety checklist, seed idempotency test | Restore drill documented and scripted | M |
| 20 | `perf/backend-query-audit` | No pathological queries | `EXPLAIN` review of hot endpoints, missing indexes, N+1 fixes, benchmark script with results in docs | Benchmarks recorded before/after | M |

### P2 — Client, UX, accessibility

| # | Branch | Goal | Deliverables | Acceptance criteria | Size |
|---|---|---|---|---|---|
| 21 | `feat/client-session-hardening` | Bullet-proof session lifecycle | Single-flight refresh, logout revokes refresh token, 401 clears session, web storage caveat documented, tests | Concurrency test proves one refresh for N parallel 401s | M |
| 22 | `feat/client-error-reporting` | Visibility without surveillance | Crash/error hook abstraction, opt-in, redaction of tokens/PII, local ring buffer, tests | No sensitive data serialized | M |
| 23 | `feat/client-offline-cache` | Useful on flaky networks | TTL cache for catalog/lists, stale-while-revalidate, tests | Cache hit/miss/expiry tests | M |
| 24 | `feat/client-deep-links` | Shareable navigation | Route links for course/lesson/profile, guard-aware redirects, tests | Cold-start deep link respects auth guard | M |
| 25 | `feat/a11y-audit` | Inclusive by default | Expanded semantics/focus/contrast/font-scaling tests, fixes found, `docs/ACCESSIBILITY.md` | Widget tests for scaling + semantics in every feature | L |
| 26 | `feat/i18n-completeness` | No half-translated screens | Key-parity test across 6 catalogues, missing translations filled or explicitly fallback-listed, RTL golden coverage | Parity test fails on drift, passes now | M |
| 27 | `feat/privacy-terms-screens` | Store readiness | Privacy policy + terms screens (content from docs), settings links, tests | Both screens reachable and localized | S |
| 28 | `perf/client-web-budget` | Fast first paint | Web build measured, bundle budget check script, lazy route imports where applicable | Budget documented and enforced in CI | M |

### P3 — Docs, release, DevOps

| # | Branch | Goal | Deliverables | Acceptance criteria | Size |
|---|---|---|---|---|---|
| 29 | `docs/readme-contributing` | Honest, complete docs | README truth pass, `CONTRIBUTING.md`, `CODE_OF_CONDUCT.md`, `docs/ARCHITECTURE.md` | Every command in README verified | M |
| 30 | `docs/deployment-guide` | Deployable by someone else | `docs/DEPLOYMENT.md` (env matrix, TLS, migrations, backups, rollback, monitoring), updated release checklist | Steps verified against compose/Dockerfile | M |
| 31 | `chore/release-metadata` | Release hygiene | Version bump, CHANGELOG, `docs/store/` metadata + permission review, LICENSE check | `flutter build web` passes, docs consistent | S |
| 32 | `release/ready-for-deploy` | Final gate | `RELEASE_CHECKLIST.md` with every branch, merge order, deploy steps, manual steps | All P0/P1 done or blocked-with-reason | S |

## 3. Ordering rule
Critical bugs/security → architecture/backend → features → UI/UX → performance → tests/docs/release.
The backlog grows during the run: every gap analysis after a branch appends new entries here.
