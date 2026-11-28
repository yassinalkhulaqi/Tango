# Changelog

All notable changes to CodeBro (Tango) are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses
[Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Fixed
- Restored a compilable client baseline: repaired broken relative imports in the connected
  pages, missing Riverpod/router/Material imports, the lesson controller/provider mismatch,
  and the shared UI component library.
- Weekly and monthly leaderboards now rank by XP earned inside the UTC window instead of
  lifetime XP; cached rankings expire after five minutes and are updated on XP award.
- CI now builds the staging flavor with the staging API URL rather than the dev URL.
- Corrected three pre-existing failing tests (XP level boundary, RTL navigation row,
  test matcher helper) and the deprecation/lint warnings that made `flutter analyze` fail.

### Added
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
- Flutter client: Riverpod + go_router shell, typed routes and auth redirect, Dio client
  with token refresh/retry, six-locale i18n with RTL support, tokenized design system.
- NestJS REST API with Prisma/PostgreSQL/Redis, twelve feature modules, deterministic seed,
  Swagger documentation and Docker Compose stack.
- GitHub Actions workflow for client flavors and backend checks.
