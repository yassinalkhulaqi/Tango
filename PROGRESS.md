# PROGRESS

> Resume protocol: read this file, `BLOCKERS.md`, `DECISIONS.md`, `ROADMAP.md`,
> `RELEASE_CHECKLIST.md`, then `git branch -a`, `git log --oneline -30`, `git status`.
> State file for the autonomous readiness run. `main` is never modified directly;
> every theme ships on its own branch for the human to review.

## Run state

- **Current line:** the `auto/NN-topic` stacked branch program (see `~/tango-state.md`).
  Base is `feat/search` @ `4effedb`; `auto/01-xp-idempotency` is pushed and
  `auto/02-integrate-review` integrates `feat/adaptive-review` + `feat/review-screen`.
- **Prior parallel run branches (all pushed):** `feat/search`, `feat/admin-console`,
  `feat/notification-preferences-ui`, `fix/dead-route-fallbacks`, `feat/adaptive-review`,
  `feat/review-screen`.

## Master backlog (this run)

Status: todo | in-progress | pushed | blocked

| # | Branch | Theme | Status |
|---|---|---|---|
| 1 | `feat/search` | Unified search API + client search screen (debounce, history, sections) | pushed |
| 2 | `feat/admin-console` | Client admin surface for reports/suspension APIs | pushed (integration pending) |
| 3 | `feat/notification-preferences-ui` | Client UI for the preferences matrix + quiet hours | pushed (integration pending) |
| 4 | `feat/adaptive-review` | Spaced-repetition review queue for missed quiz questions | merged into `auto/02` |
| 5 | `feat/certificates` | Course-completion certificate with verifiable page | todo |
| 6 | `feat/ai-assistant` | AI learning assistant (provider abstraction, mock in tests, chat UI) | todo |
| 7 | `feat/code-sandbox` | Feature-flagged code execution behind a runner abstraction | todo |
| 8 | `feat/leaderboard-v2` | Per-course boards, privacy opt-out, tie-breaking | todo |
| 9 | `feat/public-profile` | Public profile page + client wiring | todo |
| 10 | `sec/auth-hardening-round` | IDOR sweep, MFA edge cases, CORS/headers review, threat model update | todo |
| 11 | `sec/abuse-protection` | Per-endpoint tuning, registration proof-of-work hook, suspicious-login alerts | todo |
| 12 | `sec/supply-chain` | SBOM, license check script, dependency review |
| 13 | `feat/data-retention` | Retention jobs, export completeness, consent records, PRIVACY sync | todo |
| 14 | `test/backend-coverage` | Property tests for XP/streak math, concurrency test for XP, module coverage | todo |
| 15 | `test/client-coverage` | Widget/golden/integration for remaining primary flows | todo |
| 16 | `perf/redis-caching` | Cache with invalidation tests, API p95 budget script | todo |
| 17 | `perf/client-runtime` | Startup/jank probes, frame budget notes | todo |
| 18 | `docs/adr-consolidation` | Merge overlapping plan docs into ADR/architecture set | todo |
| 19 | `docs/onboarding-troubleshooting` | Onboarding + troubleshooting guides |
| 20 | `chore/code-health` | Dead code, oversized files, duplication, stricter lints | todo |
| 21 | `chore/devops-polish` | Compose profiles, CI caching, release workflow, backup drill |
| 22 | `feat/content-expansion` | More seeded courses/lessons/quizzes + content linter |
| 23 | `feat/quests-v2` | Quest engine refinements, streak-freeze economy | todo |
| 24 | `feat/social-v2` | Friend activity, challenges between friends | todo |
| 25 | `feat/offline-sync` | Lesson caching + progress sync queue with conflict rules | todo |
| 26 | `feat/push-notifications` | Opt-in local notifications (streak/quest reminders) | todo |
| 27 | `feat/profile-v2` | Stats, achievements showcase, export/delete UX polish | todo |
| 28 | `feat/onboarding-v2` | First-run flow polish, permissions rationale |
| 29 | `feat/course-map-v2` | Course map / lesson path polish |
| 30 | `feat/design-system-gallery` | Component gallery + token audit + motion guidelines |
| 31 | `feat/responsive-desktop` | Tablet/desktop breakpoints, keyboard shortcuts |
| 32 | `feat/a11y-wcag22` | WCAG 2.2 AA pass: semantics, focus, 200% scaling, screen-reader flows |
| 33 | `feat/i18n-plurals` | Pluralization, locale formats, Arabic typography QA |
| 34 | `fix/known-ux-issues` | Hardcoded route ids, remaining dead controls |
| 35 | `release/final-checklist-v2` | Final release checklist, version bump, "what changed" summary |

## Branch log

- `feat/search` - `GET /search` (courses/lessons/people, published-only, public user fields,
  capped limit), OpenAPI regenerated, e2e coverage; Flutter search screen `/search` with
  300 ms debounce, stale-response cancellation, persisted history chips, sectioned results and
  idle/loading/empty/error states; 7 localized strings × 6 locales; 20 new tests
  (6 backend unit + 1 e2e + 11 client unit + 3 widget).

- `feat/admin-console` - Flutter admin console at `/admin` (role-gated from the profile page):
  reports queue with resolve/dismiss, account list with suspension filter + suspend/reinstate
  dialog, audit-trail tab. Client models/repository over the existing admin APIs, `UserProfile`
  now carries `role`, 18 strings × 6 locales, 9 new tests (5 repository + 4 widget).

- `feat/notification-preferences-ui` - client models/repository/controller over the
  notification-preference API (optimistic toggles that revert on failure), a screen at
  `/notification-preferences` with the per-type in-app/push matrix, quiet-hours window and
  timezone, 13 strings × 6 locales, 8 tests (repository, controller, widget).

- `fix/dead-route-fallbacks` - removed the silent 'flutter-basics'/'dart-basics' route fallbacks;
  missing ids render a friendly MissingRouteView, `/quiz/:id` added (query form kept), 2 widget
  tests.

- `feat/adaptive-review` - pure SM-2-style scheduler (6 tests), `ReviewItem` model + migration,
  `GET /review`, `GET /review/stats`, `POST /review/:id/answer`, quiz submissions feed the queue
  best-effort (8 service tests + 2 quiz integration tests), OpenAPI regenerated. Client UI is the
  follow-up `feat/review-screen`.

- `feat/review-screen` (depends on `feat/adaptive-review`) - Flutter review session at `/review`:
  typed models/repository, session controller (reveal, grade, advance, summary, restart, failure
  handling), progress + option feedback + explanation, profile entry, 11 strings x 6 locales,
  11 tests.

## Earlier work (already on `main`)

The 32-branch production-readiness roadmap is complete (see `ROADMAP.md`,
`RELEASE_CHECKLIST.md`, and the git history): auth/MFA/sessions/lockout, audit trail,
moderation and admin API, notifications preferences, avatar upload, observability,
OpenAPI contract, e2e infra, backups, client hardening, a11y/i18n audits, web budget,
and the Riverpod 3 migration. Verification at `main`: 500 client tests, 283 backend unit,
23 e2e, analyze/lint/format clean, 0 production dependency advisories.
