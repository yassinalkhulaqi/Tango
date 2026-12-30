# Changelog

All notable changes to CodeBro (Tango) are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses
[Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- Versioned lesson content pipeline: `backend/content/lessons/<lessonId>.json` files validated
  against an explicit block schema (`src/content/content-schema.ts`), a `content:validate` CLI,
  Jest schema/file tests and a CI step. The seed loads authored content and falls back to the
  generated placeholder for unauthored lessons. The full Flutter Fundamentals course (7 lessons:
  variables/types, functions, control flow, stateless/stateful widgets, layouts and navigation)
  is authored with verified Dart/Flutter examples, common mistakes, exercises and summaries.
  See `backend/content/README.md`.
- Quiz feedback contract: `POST /quizzes/:id/attempts` returns per-question grading
  (`selectedOptionId`, `correctOptionId`, `isCorrect`, `explanation`, options); the Flutter quiz
  screen now submits the real `{questionId, optionId}` contract, shows server score/XP and a
  mistake review with explanations, and retries instead of showing fake success.
- Spaced-repetition review queue and screen (SM-2 scheduler, `/review` API, `/review` route),
  admin console, notification-preferences UI and dead-route fallbacks integrated onto the
  `auto/*` stack.

### Fixed
- XP/streak/quiz reward idempotency under concurrency: daily-quest rewards were keyed only by
  quest kind (so they stopped paying after the first day) and check-in XP had no idempotency key;
  both are now UTC-day scoped. A partial unique index on `XPTransaction(userId, reason,
  referenceId)` plus serialization-retry/unique-violation handling makes double credits
  impossible; lesson completion is serialized with an advisory lock. Adds 5 real-infrastructure
  concurrency tests.
- `GET /quizzes/:id` no longer leaks question explanations before submission.

### Added (earlier unreleased)
- Unified search: `GET /search?q=&types=&limit=` returns courses, lessons and people in one
  request (published content only, public user fields only, limit capped at 20). The Flutter
  client gains a `/search` screen with 300 ms debounce, stale-response cancellation, persisted
  recent searches, sectioned results and honest idle/loading/empty/error states, reachable from
  the dashboard and deep-linkable.
- Web bundle budget: `scripts/web_budget.sh` measures the release build (`main.dart.js`
  raw/gzip, bundled fonts, assets - CanvasKit excluded as a CDN engine artifact) against
  documented budgets, and CI enforces it. Deferred route imports were evaluated and rejected;
  the reasoning is recorded in `docs/PERFORMANCE.md`.
- i18n completeness gate: a strict catalogue parity test (missing, empty and unknown keys per
  locale), placeholder-preservation and raw-key checks, plus an RTL-mirroring golden. All six
  catalogues are currently complete; `docs/GOLDEN_TESTS.md` updated (and its stale SDK pin).
- Accessibility audit (`docs/ACCESSIBILITY.md`): WCAG contrast tests for every design token,
  text-scaling widget tests at 1.0/1.5/2.0 for core components, and a documented map of the
  existing semantics/focus/RTL/reduced-motion coverage with known limitations.

### Fixed
- `textMuted` (`#64748B` → `#7C8BA1`) failed WCAG AA on the dark surfaces (4.17:1 / 3.88:1);
  it now measures 5.42:1 on the background and 5.05:1 on the default surface. Affected goldens
  regenerated.
- Deep links: `DeepLinkParser` maps `tangocodebro://` and `https://codebro.app` links (and plain
  paths) onto guarded in-app routes, rejecting unknown hosts and sections. The router normalizes
  external URIs before the auth guard, so a cold-start link to a protected page goes through
  login and returns to the intended location. `/courses/:id` now loads the course by id when the
  link carries no in-memory object (loading, error, retry and not-found states). Android intent
  filter and iOS URL scheme registered.
- Offline cache upgrade: `OfflineListStore` can now persist list payloads through a
  `CachePersistence` interface (shared-preferences implementation included), hydrate them on
  startup with their original fetch timestamps (TTL keeps counting), and revalidate stale data
  in the background (`fetchRevalidating`, stale-while-revalidate). `TtlCache.restore` re-inserts
  persisted entries. Corrupt or unreadable cache data is ignored, never fatal.
- Client error reporting foundation: opt-in (off by default) error capture wired to
  `FlutterError.onError` and `PlatformDispatcher.onError`, a bounded local ring buffer, and
  aggressive redaction of bearer tokens, JWTs, sensitive key/value pairs and email addresses
  before anything is stored. The toggle lives in the Security centre; no data leaves the device.
- Performance audit (`docs/PERFORMANCE.md`): a repeatable query benchmark (`npm run bench:queries`),
  EXPLAIN-driven index review, and fixes - the badge evaluation N+1 became a fixed set of five
  parallel counters, and `SocialPost[createdAt]` / `Course[published, createdAt]` indexes now
  serve the feed and catalogue orderings without a sort.

### Changed
- Avatar upload: `POST /users/me/avatar` (multipart, 2 MB cap) with magic-byte image sniffing
  (PNG/JPEG/WebP - a spoofed MIME type is rejected), a `FileStorage` abstraction with a
  traversal-safe local-disk implementation and public serving via `GET /media/avatars/:key`.
  The Flutter profile header lets the user pick a photo (`image_picker`, abstracted for tests),
  uploads it and refreshes the profile.
- Notification preferences: per-type in-app/push matrix (`NotificationPreference`), quiet hours
  with an IANA timezone, `GET /notifications/preferences`, `PATCH /notifications/preferences/:type`
  and `PUT /notifications/quiet-hours`. Every notification producer (achievements, streaks,
  progress, social) now dispatches through `NotificationsService`, which applies the matrix and
  silences push during quiet hours (SYSTEM notifications always deliver). The delivery decision
  is a pure, matrix-tested function.
- Admin moderation API: `GET /admin/users` (filter by suspension state),
  `POST /admin/users/:id/suspend` (reason, optional duration, session revocation) and
  `POST /admin/users/:id/unsuspend`, restricted to ADMIN. Suspended accounts cannot log in or
  rotate tokens (`ACCOUNT_SUSPENDED`); self-suspension and suspending administrators are refused,
  and every action is audited.
- Social moderation: user blocking (ends friendships, cancels pending requests, hides posts and
  comments in both directions, blocks likes/comments/friend requests across the block) and
  content reports with deduplication, a MODERATOR/ADMIN queue and a resolve/dismiss lifecycle.
  The client gets block/report actions on the social feed and friends list.
- Email verification: `EmailVerificationToken` model (single-use, SHA-256 lookup + bcrypt
  verify), `emailVerifiedAt` on the user, `GET /auth/email/status`,
  `POST /auth/email/verification/request` and public `POST /auth/email/verify`. The client shows a
  dashboard banner, a Security-centre entry and a `/verify-email` screen; `emailVerified` is part
  of the public user payload. Audited and covered by unit and real-infrastructure e2e tests.

## [1.1.0] - 2026-12-13

### Added
- In-app privacy policy and terms of service screens (routes `/privacy`, `/terms`), reachable
  from the Security centre with localized titles in all six locales. Legal copy is English.
- Prometheus metrics: bounded-cardinality HTTP request counters and duration histograms by
  matched route, authentication failure counters, Redis cache hit/miss/unavailable counters, and
  process/runtime gauges, exposed at `GET /metrics` (optionally protected by `METRICS_TOKEN`).
  Covered by unit tests and the real-infrastructure e2e suite.
- Database backup/restore tooling: `scripts/backup-db.sh` (pg_dump custom format, retention
  pruning, Prisma URL normalization) and `scripts/restore-db.sh` (destructive restore guarded by
  `CONFIRM_RESTORE=yes`), exposed as `npm run db:backup` / `db:restore` and documented with a
  verified restore drill.
- Account security centre: session inventory (device user-agent, last use, current session),
  single and bulk session revocation, in-app password change that keeps the current session,
  full personal-data export and password-confirmed account deletion. Access tokens now carry a
  session id (`sid`), and the client's security repository talks to the real API instead of
  preview data. Covered by unit tests and a real-infrastructure e2e flow.
- `docs/DEPLOYMENT.md`: topology, secret generation, full environment matrix, database
  migration/backup procedure, Docker Compose and native deployment, reverse-proxy example,
  client release steps (web/Android/iOS), operations runbook, verification, troubleshooting and a
  go-live security checklist.
- Contributor documentation: `CONTRIBUTING.md` (setup, gates, style, security-sensitive
  changes, PR checklist), `CODE_OF_CONDUCT.md` (Contributor Covenant 2.1) and
  `docs/ARCHITECTURE.md` (system context, layering, request lifecycle, data consistency,
  deployment topology, extension points). README links the full document set.
- Client session hardening: a narrow `SessionStore` contract (testable without
  platform channels), single-flight refresh covered by a concurrency test, automatic local
  session expiry when a refresh is rejected, and sign-out that never fails because server
  revocation failed.
- Committed OpenAPI contract (`backend/openapi.json`) with a deterministic generator, a CI
  drift gate, invariant tests, and a human-readable `docs/API.md` reference.
- Real-infrastructure backend e2e suite (`test/api.e2e-spec.ts`) that boots the full app against
  PostgreSQL 16 and Redis 7: health probes, registration/login, course catalogue, enrollment and
  lesson XP, leaderboards, refresh-token rotation with reuse detection, password reset and the
  complete MFA challenge flow. CI runs it with service containers.
- Database validation tooling: migration/schema drift check, BOM-free migration guard and a
  documented local e2e setup in `backend/docs/DATABASE.md`.

### Fixed
- The initial Prisma migration started with a UTF-8 BOM, which PostgreSQL rejects, so
  `prisma migrate deploy` could never apply on a fresh database. The BOM is removed and guarded
  by a unit test.
- Real TOTP two-factor authentication end to end: RFC 6238 TOTP (±1 step window), AES-256-GCM
  encrypted secrets at rest, 10 single-use SHA-256 recovery codes, enroll/confirm/challenge/
  verify/disable/rotate endpoints, a short-lived MFA challenge token on login and a step-up
  password re-verification endpoint. The client gateway now talks to the API (preview gateway
  removed), login handles the MFA challenge, and every MFA operation is audited.
- Secret hygiene: `.gitleaks.toml` (default rules + JWT-secret rule), `scripts/scan-secrets.sh`
  for staged/history scans, full-history gitleaks scan in CI, and hardened `.gitignore` for
  env files, keys and keystores. The full history scan is clean.
- Per-account login lockout: five consecutive failures lock the account with exponential
  backoff (1 min → 5 min → 15 min → 1 h), correct passwords are rejected while locked, a
  successful login or password reset clears the counters, and locks are audited.
- Security audit trail: append-only `AuditLog` model with a migration, a globally available
  `AuditService` (best-effort writes that never break a request), request-id correlation via
  AsyncLocalStorage, events for register/login/login-failed/logout/refresh-reuse/password-reset,
  and an admin-only paginated `GET /admin/audit-logs`.
- Security documentation: `SECURITY.md` (disclosure policy, architecture summary, deployment
  checklist), `docs/THREAT_MODEL.md` (STRIDE, attack scenarios, residual-risk register) and
  `docs/PRIVACY.md` (data inventory, retention, user rights, minimization review).
- Backend production hardening: graceful shutdown hooks, configurable request body limit,
  `trust proxy` support, `LOG_LEVEL` wiring, split `/health/live` and `/health/ready` probes,
  a non-root Docker runtime with healthcheck and `dumb-init`, and a compose stack that runs
  `prisma migrate deploy` before the API and refuses to start without real secrets.
- CI hardening: least-privilege permissions, run concurrency, job timeouts, a real-infra
  backend e2e job (Postgres 16 + Redis 7 services, migrations and seed), a production
  dependency-audit gate, workflow linting, CodeQL for the backend and Dependabot for npm,
  pub and GitHub Actions.
- `GET /lessons/:id` backend endpoint for single-lesson fetches.
- `SkeletonBlock` loading placeholders in the canonical async-state views.
- Flutter API-contract and shell-navigation tests.
- Bundled Inter/Fira Code font assets (offline typography, no runtime fetch).
- `CourseCatalogNotifier` owning the Courses query/page/loading state.
- Live profile data (`/users/me`) with initials/avatar, progress stats, rank and
  XP-level math; Home streak/stats and course categories now come from the API.
- Widget tests for the Profile screen (data, Arabic RTL, 360dp overflow) and the
  course catalogue notifier.

### Changed
- Client repositories now call the real backend routes (achievements prefix,
  `/progress/overall`, `/streaks/stats`, `/progress/daily-quests`,
  `/social/friend-requests`, PATCH notification read, lesson completion via
  `/progress/lessons/:id/complete`) and stop falling back to demo data.
- Lesson player no longer seeds hardcoded lesson content: it shows real
  loading/error states and only renders API data.
- Bottom navigation moved into a `ShellRoute`; the router is stable across
  auth changes (`refreshListenable`) and the splash awaits session restore.
- The chosen locale now persists across restarts (`shared_preferences`).
- Playground run is an honest preview message instead of a simulated result;
  lesson completion and profile settings rows perform real actions.
- MFA, security center, trusted devices and change-password remain previews and
  now carry a Preview badge wherever their data is shown.
- Backend: JWT secrets are validated at startup, `CORS_ORIGINS` is required,
  Swagger is disabled in production, auth endpoints get a stricter throttle,
  unknown seed defaults are refused, XP awards are idempotent per
  `(user, reason, reference)`, and cursor lists sort with an `id` tie-breaker.
- Backend: a quiz awards XP only on its first passing attempt, and role checks
  read the stored user role instead of trusting a possibly stale JWT claim.

### Fixed
- Backend dependency audit: upgraded NestJS 10 → 11.2 (Express 5 line) and refreshed the
  lockfile; `npm audit --omit=dev` now reports zero vulnerabilities. Remaining advisories are
  confined to the dev-only build/lint toolchain and never ship in the production image.
- `ListTile` ink splashes were hidden inside a decorated container on Profile;
  the row now uses a `Material` surface.
- The Profile statistics cards overflowed by 1.2px at 360dp width.
- Restored a compilable client baseline: repaired broken relative imports in the connected
  pages, missing Riverpod/router/Material imports, the lesson controller/provider mismatch,
  and the shared UI component library.
- Weekly and monthly leaderboards now rank by XP earned inside the UTC window instead of
  lifetime XP; cached rankings expire after five minutes and are updated on XP award.
- CI now builds the staging flavor with the staging API URL rather than the dev URL.
- Corrected three pre-existing failing tests (XP level boundary, RTL navigation row,
  test matcher helper) and the deprecation/lint warnings that made `flutter analyze` fail.

### Added
- CI hardening: least-privilege permissions, run concurrency, job timeouts, a real-infra
  backend e2e job (Postgres 16 + Redis 7 services, migrations and seed), a production
  dependency-audit gate, workflow linting, CodeQL for the backend and Dependabot for npm,
  pub and GitHub Actions.
- Quiz, playground and lesson screens fully localized in all six locales (17 more keys).
- Accessible semantic labels/tooltips on navigation and icon-only actions; RTL tab and nav order fixed.
- Premium splash is now the app's first route; connected screens import one canonical UI barrel.
- Offline-first list repositories for leaderboard, badges, social and notifications: TTL cache,
  stale-on-error fallback, real error states instead of silent empty lists, and invalidation on mutation.
- Initial checked-in Prisma migration and `prisma:migrate:deploy` script for reproducible deploys.
- Shared daily-quest progression: streak check-ins now advance the STREAK quest, and finishing a
  course emits `COURSE_COMPLETE` XP plus a notification.
- Real password reset: single-use SHA-256 lookup + bcrypt-verified tokens, session revocation,
  `POST /auth/reset-password`, and role-gated `GET /users/admin/overview`.
- Localized every wired screen through `AppLocalizations`: 47 new keys across all six
  locales (en, ar, fr, es, tr, ur) with RTL-safe layouts.
- `analysis_options.yaml` excludes the reference-only `archive/**` tree from analysis.
- Leaderboard window/key and service unit tests (10 new backend tests).

## [1.0.0] - 2026-11-25

### Added
- CI hardening: least-privilege permissions, run concurrency, job timeouts, a real-infra
  backend e2e job (Postgres 16 + Redis 7 services, migrations and seed), a production
  dependency-audit gate, workflow linting, CodeQL for the backend and Dependabot for npm,
  pub and GitHub Actions.
- Flutter client: Riverpod + go_router shell, typed routes and auth redirect, Dio client
  with token refresh/retry, six-locale i18n with RTL support, tokenized design system.
- NestJS REST API with Prisma/PostgreSQL/Redis, twelve feature modules, deterministic seed,
  Swagger documentation and Docker Compose stack.
- GitHub Actions workflow for client flavors and backend checks.
