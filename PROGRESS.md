# PROGRESS

> Resume protocol: read `ROADMAP.md`, this file, `DECISIONS.md`, `BLOCKERS.md`, then
> `git branch -vv` and continue with **Current branch / next action** below.

## Status board

| # | Branch | Status |
|---|---|---|
| 1 | `chore/sdk-toolchain-alignment` | DONE |
| 2 | `chore/backend-dependency-audit` | DONE |
| 3 | `chore/ci-pipeline-hardening` | DONE |
| 4 | `sec/backend-production-hardening` | DONE |
| 5 | `sec/security-docs-threat-model` | DONE |
| 6 | `feat/backend-audit-log` | DONE |
| 7 | `sec/auth-account-lockout` | DONE |
| 8 | `sec/secret-hygiene` | DONE |
| 9 | `feat/auth-mfa-totp` | DONE |
| 10 | `feat/auth-email-verification` | DONE |
| 11 | `feat/account-security-center` | DONE |
| 12 | `feat/social-moderation` | DONE |
| 13 | `feat/admin-moderation` | DONE |
| 14 | `feat/notifications-preferences` | DONE |
| 15 | `feat/avatar-upload` | DONE |
| 16 | `feat/observability-metrics` | DONE |
| 17 | `docs/openapi-static` | DONE |
| 18 | `test/backend-e2e-real-infra` | DONE |
| 19 | `chore/db-backups-migrations` | DONE |
| 20 | `perf/backend-query-audit` | DONE |
| 21 | `feat/client-session-hardening` | DONE |
| 22 | `feat/client-error-reporting` | DONE |
| 23 | `feat/client-offline-cache` | DONE |
| 24 | `feat/client-deep-links` | DONE |
| 25 | `feat/a11y-audit` | DONE |
| 26 | `feat/i18n-completeness` | DONE |
| 27 | `feat/privacy-terms-screens` | DONE |
| 28 | `perf/client-web-budget` | DONE |
| 29 | `docs/readme-contributing` | DONE |
| 30 | `docs/deployment-guide` | DONE |
| 31 | `chore/release-metadata` | DONE |
| 32 | `release/ready-for-deploy` | DONE |

## Current branch
`release/ready-for-deploy` - all 32 roadmap branches are DONE, plus the post-audit polish
(`chore/ship-ready-polish`: CodeBro branding, persisted uploads volume, env-example completeness,
stale preview badges removed).

## Next action
Branches are pushed (over SSH - see `BLOCKERS.md` B-001). Open/merge the PRs in the order of
`RELEASE_CHECKLIST.md`, then deploy (§Deploy steps there).

## Session handoff (2026-12-13)

Environment facts for the next session on this machine:

- Flutter SDK: `/home/azureuser/flutter-sdk/bin` (3.50.3). Export it on `PATH` first.
- Node 22 / npm 10 are installed; `backend/node_modules` is installed.
- PostgreSQL 16 and Redis 7 are installed natively and were left running:
  `DATABASE_URL=postgresql://codebro:codebro-test@localhost:5432/codebro_test?schema=public`,
  `SEED_DEMO_PASSWORD=demo-pass-123` (the database is migrated and seeded).
- Docker is unavailable; pushing to origin is blocked (see `BLOCKERS.md`).

Branch chain: work is **stacked** (each branch contains the previous one) so changes merge in
order without conflicts:

1. `chore/readiness-plan` (planning docs only)
2. `chore/sdk-toolchain-alignment`
3. `chore/backend-dependency-audit`
4. `chore/ci-pipeline-hardening`
5. `sec/backend-production-hardening`
6. `sec/security-docs-threat-model`
7. `feat/backend-audit-log`
8. `sec/auth-account-lockout`
9. `sec/secret-hygiene`
10. `feat/auth-mfa-totp`
11. `test/backend-e2e-real-infra`
12. `docs/openapi-static`
13. `feat/client-session-hardening`
14. `docs/readme-contributing`
15. `docs/deployment-guide`
16. `feat/account-security-center`
17. `chore/db-backups-migrations`

Verification at the stack head: `flutter analyze` clean, 390 client tests, backend 215 unit
tests, 18 real-infra e2e tests, `npm audit --omit=dev` clean, migration drift zero.

## Health checks (every 5 branches)
- **After branch 8** (2026-12-13): Flutter analyze clean, 361 client tests pass, format clean;
  backend build/lint clean, 154 unit + 6 e2e tests pass, `npm audit --omit=dev` = 0
  vulnerabilities. No regressions.
