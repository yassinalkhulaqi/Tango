# Deep Audit & Production Readiness Plan

> Audited: `main` @ `1f1f40d` plus the open work branches. Evidence: commands actually run in this
> repository (test suites, CI runs, migration deploy, Android build, secret scan, audit tools).
> This plan complements `ROADMAP.md` (branch-level backlog) and `docs/EXECUTION_DASHBOARD.md`
> (live status). Nothing here is claimed as done unless the dashboard marks it verified.

## 1. Scorecard

| Area | Grade | Basis |
| --- | --- | --- |
| Client architecture | B+ | Feature-first layering, Riverpod + go_router, typed repositories |
| UI/UX | B | Tokenized design system, 6 locales, RTL, 390 widget/unit tests; remaining polish |
| Backend architecture | A- | 13 modules, validation, guards, envelopes, Prisma-only data access |
| Security | B+ | MFA, rotation + reuse detection, lockout, audit log, threat model; residual risks |
| Database | A- | Zero migration drift, idempotent seed, indexed schema, verified restore drill |
| Testing | B | 482 client + 283 backend unit + 23 real-infra e2e; coverage 58% (snapshot updated at release) |
| Performance | C+ | No measured baselines for web bundle, startup or hot queries |
| DevOps | B+ | 9 CI jobs + CodeQL green; CD is documented, not automated |
| Documentation | A- | README, architecture, API, deployment, threat model, privacy, contributing |
| Release readiness | B- | No store submission, no screenshots, no admin UI, two major deps pending |

## 2. Findings (most to least severe)

### Critical - release blockers (fix before shipping)
1. **Fixed:** the main Android manifest lacked `INTERNET`, so release builds could not reach
   the API (only debug/profile declared it). Branch `chore/release-metadata`.
2. **Fixed:** the initial Prisma migration began with a UTF-8 BOM; PostgreSQL rejected it, so
   `migrate deploy` could never apply on a fresh database. Guarded by a test.
3. **Fixed:** Gradle 9.1.0 / AGP 9.0.1 were below Flutter 3.50.3 minimums; the Android release
   job could never pass. Verified with a local `app-prod-release.aab` build.
4. **Fixed:** stale `openapi.json` failed the contract drift gate.

### High
5. **Access tokens stay valid after logout** until expiry (≤15 min). Refresh tokens are revoked
   immediately. Options: shorter TTL, or a jti denylist in Redis on logout.
6. **No email verification** - an address is accepted without proving ownership.
7. **Advertised-but-absent features** - AI assistant chat and a code-execution sandbox. The
   sandbox needs isolated execution infrastructure that this environment cannot provide safely;
   it must never run untrusted code in the API process.
8. **Moderation is absent** - no block/report, no admin review queue, no user suspension.
9. **Coverage on critical logic is below target** - 57% overall vs. an 80% goal for critical paths.
10. **Two major dependency migrations pending** - Riverpod 3 (143 analyzer errors) and NestJS 12
    (ESM-only; breaks the CommonJS/Jest setup).

### Medium
11. No notification preferences or quiet hours.
12. No avatar upload (avatars are URLs only).
13. No admin interface (only API endpoints).
14. No push notifications / email delivery provider.
15. Client web builds store tokens in browser storage (platform limitation).
16. No certificate pinning (accepted; platform trust store only).
17. GitHub Actions pinned to tags, not SHAs.
18. No query-performance baselines or load tests.
19. Dev-toolchain npm advisories (never shipped in the production image).
20. No automated CD or environment promotion.

### Low
21. Two goldens are SDK-sensitive (regenerated on SDK alignment).
22. No store screenshots or listing assets.
23. Playground execution is an honest preview message.

## 3. What is already strong (do not redo)

- Auth stack: short-lived JWT, rotating hashed refresh tokens with family revocation on reuse,
  TOTP MFA with encrypted secrets and hashed single-use recovery codes, exponential lockout,
  password reset with hashed single-use tokens, session inventory, step-up, audit trail.
- API discipline: global validation (`whitelist`, `forbidNonWhitelisted`), role guard,
  ownership checks, error envelope, request-id correlation, throttling, Helmet, strict CORS.
- Data: Prisma schema with indexes, zero drift, idempotent seed, backup/restore verified.
- Client: design tokens, localization with parity tests, RTL, a11y widgets, secure storage
  behind a testable `SessionStore`, single-flight refresh, error/empty/loading states.
- Delivery: CI matrix (Flutter flavors, Android, backend, e2e with services, audit, secret scan,
  actionlint), CodeQL, Dependabot, Docker/compose, deployment and security docs.

## 4. The plan

### Phase 0 - Stabilize (1-2 days)
- Regenerate and verify everything after each merge; keep `main` green.
- Close the four remaining PRs only after re-running their suites on the merged result.
- Pin Actions to commit SHAs.
- Add an access-token denylist (Redis jti) on logout, or cut the access TTL to 5 min.

### Phase 1 - Product completeness (1 week)
- `feat/auth-email-verification` (#10): token model, request/confirm endpoints, dev
  return-token mode like reset, `emailVerified` in the public user, client banner.
- `feat/social-moderation` (#12): block/unblock, report user/content, hidden-content filtering,
  admin review endpoints.
- `feat/admin-moderation` (#13): MODERATOR/ADMIN queue, suspend/unsuspend, audit events.
- `feat/notifications-preferences` (#14): per-type preferences and quiet hours.
- `feat/avatar-upload` (#15): validated multipart upload (MIME sniffing, size, path safety) with
  a storage abstraction, or keep URL-only and document it as a deliberate scope choice.

### Phase 2 - UI/UX excellence (5 days)
- Screen-by-screen polish pass with a checklist per screen: loading skeleton, empty, error,
  success, RTL, 360 dp, font scale 1.3, keyboard focus, semantics labels.
- Complete the learner dashboard with real data only (progress, streak, XP, next lesson,
  achievements, recent activity).
- Admin dashboard (web-first) for moderation and platform health.
- Motion review: purposeful transitions that respect reduced motion.
- Golden coverage for the main screens in light/dark and en/ar.

### Phase 3 - Quality and performance (5 days)
- Raise meaningful coverage of services/controllers and critical client flows toward 80%.
- Critical-journey e2e: register → login → MFA → course → lesson → quiz → XP → leaderboard →
  social → export/delete.
- Measure and budget: web bundle size, cold start, list scrolling, API p95 latency.
- Query audit with `EXPLAIN ANALYZE` on hot endpoints; fix N+1s and add missing indexes.
- Load test auth and leaderboard with a simple k6/autocannon script.

### Phase 4 - Release engineering (2-3 days)
- Automated CD: build images, run migrations, deploy a staging environment on tag, gated.
- Store assets: real screenshots, listing copy, privacy policy URL, data-safety forms
  (`docs/store/STORE_READINESS.md`).
- Final `release/ready-for-deploy` branch with the merge order and manual steps.

### Phase 5 - Strategic upgrades (optional)
- Riverpod 3 migration (planned code changes, not a blind bump).
- NestJS 12 ESM migration only with a dedicated spike branch.
- AI assistant behind a server-side provider abstraction with usage limits and privacy controls.
- Code-execution sandbox only with real isolation (microVM/container with no network, limits);
  otherwise keep the honest preview.

## 5. Definition of done

- Every open finding above resolved or explicitly accepted with a written rationale.
- `flutter analyze`, format, client tests, backend lint/build/unit/e2e, audit, secret scan,
  OpenAPI drift and actionlint all green in CI.
- Real-infra e2e covers the critical journeys end to end.
- Store readiness complete; no advertised feature is a fake.
- `main` remains protected in this mission: everything ships through reviewed branches.
