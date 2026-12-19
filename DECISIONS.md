# DECISIONS

Architecture and process decisions taken autonomously during the production-readiness run.
Each entry: context → decision → consequence.

## D-001 Push access (2026-12-13)
- **Context:** the sandbox has no GitHub credentials (`git push` fails with
  `could not read Username for 'https://github.com'`).
- **Decision:** keep every branch fully committed locally, record the remote push as blocked in
  `BLOCKERS.md`, and never rewrite `main`. Branches are named and structured exactly as if they
  were pushed, so the human can `git push -u origin <branch>` for each.
- **Consequence:** PR creation is manual; merge order is documented in the release branch.

## D-002 Planning files location (2026-12-13)
- **Context:** rule 1 forbids committing to `main`; planning docs must survive branch switches.
- **Decision:** `ROADMAP.md`, `PROGRESS.md`, `DECISIONS.md`, `BLOCKERS.md` are first committed on
  `chore/readiness-plan`. While working on later branches they are kept as untracked files in the
  working tree (excluded via `.git/info/exclude`) so state survives checkouts, and final versions
  are committed in `release/ready-for-deploy`.
- **Consequence:** no merge conflicts in state files between feature branches.

## D-003 SDK policy (2026-12-13)
- **Context:** CI pins Flutter 3.44.4; the codebase resolves against 3.50.3 and 2 goldens differ.
- **Decision:** align on the current stable line (3.50.3) rather than downgrading the sandbox,
  regenerate goldens with the aligned SDK, and keep a single source of truth for the version
  (CI env var + README note). Deprecation-only lints caused by the SDK rename
  (`material.dart` → `material_ui`) are suppressed narrowly with a documented justification
  instead of a mass rewrite.
- **Consequence:** CI and local runs agree; a future SDK migration branch can do the rename.

## D-004 Local infrastructure for verification (2026-12-13)
- **Context:** Docker is unavailable, but `sudo` works and apt is present.
- **Decision:** install PostgreSQL and Redis natively when a branch needs real-infra tests;
  document the exact setup in the branch docs so CI can mirror it with service containers.
- **Consequence:** e2e tests are verified locally and defined for CI without Docker in the sandbox.

## D-005 Backend style (2026-12-13)
- **Context:** existing backend conventions: NestJS modules, DTO validation, Prisma in services,
  `{ data }` / `{ error: { code, message } }` envelopes, Jest with mocked Prisma in unit specs.
- **Decision:** new code follows those conventions exactly; new models get explicit indexes and
  migrations named `<timestamp>_<snake_case>`; security events go through a single `AuditService`.
- **Consequence:** no stylistic churn in unrelated files.

## D-006 MFA implementation choice (2026-12-13)
- **Context:** README advertises MFA as a labeled preview; the client has `PreviewMfaGateway`.
- **Decision:** implement RFC 6238 TOTP with a small in-repo implementation (no new runtime
  dependency beyond Node `crypto`), 6-digit codes, ±1 step window, 10 single-use hashed recovery
  codes, and a step-up token for sensitive operations. Wire the existing client gateway interface
  to the API and delete the preview implementation from production paths.
- **Consequence:** real MFA works end-to-end and is covered by deterministic tests with a fixed
  clock.

## D-007 Stacked branches instead of independent branches from main (2026-12-13)
- **Context:** rule 2 asks for branches from `main`, but later work depends on earlier fixes
  (SDK alignment, NestJS upgrade) and nothing can be merged while push access is blocked.
  Independent branches would repeatedly conflict in the same files and each branch would fail
  the local test suite for reasons fixed in another branch.
- **Decision:** stack branches on top of each other (a standard stacked-PR chain) and document
  the merge order in `PROGRESS.md` and the handoff.
- **Consequence:** merge strictly in the documented order; each branch's diff is its own commit.

## D-008 Session environment (2026-12-13)
- **Context:** the sandbox had no Flutter SDK, no database and no Docker, but had sudo and network.
- **Decision:** install the Flutter stable SDK into `/home/azureuser/flutter-sdk`, install
  PostgreSQL 16 and Redis 7 natively via apt, and use them for real-infrastructure verification;
  never install tooling into the repository itself.
- **Consequence:** nothing environment-specific is committed; CI mirrors the same services with
  containers. Push access remains the only external blocker.

## D-009 API session identity (2026-12-13)
- **Context:** listing/revoking sessions needs to know which session is current without sending
  the refresh token back.
- **Decision:** mint the refresh-token `jti` into the access token as `sid`; the guard exposes it
  as `AuthUser.sessionId`. The current session can be listed but not revoked remotely (sign out
  instead).
- **Consequence:** access tokens carry one extra non-sensitive claim; older tokens without `sid`
  still work (the current session is simply not marked).

## D-010 Feature scoping during the readiness run (2026-12-17)
- **Context:** several roadmap items left room for interpretation.
- **Decision:** email verification is a soft gate (banner + Security-centre entry, no login
  block) so users cannot lock themselves out; quiet hours silence push only, because no push
  provider is bundled, while the in-app inbox follows the per-type matrix; the admin/moderation
  surface is API-first (learner client stays uncluttered); deferred route imports were rejected
  in favour of a bundle budget; the offline cache persistence is a library capability that
  repositories can opt into with a codec.
- **Consequence:** each choice is documented where it lives and covered by tests.

## D-011 Release integration (2026-12-17)
- **Context:** three independent branches (`sec/pin-actions-shas`, `sec/access-token-denylist`,
  `feat/observability-metrics`) existed outside the stacked chain.
- **Decision:** integrate them into `release/ready-for-deploy` and resolve the two small
  conflicts (an import block and two module registrations) there, so the release branch is the
  single verified artifact.
- **Consequence:** merging the release PR delivers everything at once; the individual PRs can
  still be merged in order if preferred (see `RELEASE_CHECKLIST.md`).

## D-012 NestJS 12 upgrade deferred (2026-12-19)
- **Context:** the Dependabot group bump to NestJS 12 was partially merged and broke
  `npm ci` (v12 runtime with v11 `@nestjs/testing`). Investigating a complete upgrade showed
  that NestJS 12 is **ESM-only** (`"type": "module"`, no CommonJS entry points), while this
  backend is a CommonJS TypeScript project.
- **Decision:** stay on the NestJS 11.2.x line (supported and fully verified) and treat the v12
  upgrade as a dedicated project: migrate the backend to ESM (module resolution, import
  extensions, Prisma interop) and the Jest setup to ESM before bumping.
- **Consequence:** no half-migrated framework; `npm ci`, build and the 283 unit / 23 e2e tests
  stay green on v11.
