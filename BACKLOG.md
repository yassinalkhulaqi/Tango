# BACKLOG

Ordered by value to the learner. Each item: evidence and acceptance criteria.

## B-01 Web: secure-storage web plugin not registered; app stuck on splash (blocked screenshots, blank web app)

- **Status: partially resolved (2026-12-27).** The first web build was stale: after a clean
  rebuild (`rm -rf build/web && flutter build web --dart-define=API_BASE_URL=http://localhost:3000/api/v1`),
  the build now generates `.dart_tool/flutter_build/<hash>/web_plugin_registrant.dart`
  containing `FlutterSecureStorageWeb.registerWith(registrar)`. The app then gets past the
  splash (URL settles on `/`, onboarding renders; screenshots show real UI content).
- **2026-12-27 update:** after the clean rebuild the app gets past the splash (URL settles
  on `/`, onboarding renders; screenshots show real UI content). However
  `window.flutterSecureStorage` is still `undefined` in the page, and no API calls to
  the backend were observed from data screens (e.g. `/courses`) in headless Chrome.
  Verify session restore and data loading on web; if the web platform interface still
  does not register, fall back to `SharedPreferences` for session storage on web.

## B-02 README test-count claims are stale

- **Evidence:** README badge and "Current state" say "482 client · 283 backend · 23 e2e";
  measured on this machine: 500 client tests, 283 backend unit tests, 23 e2e tests.
- **Acceptance:** update README numbers to the measured values after the final gate run.
  Done on 2026-12-27: README badge and 'Current state' updated from 482 to 500 client tests (measured: 500 client / 283 backend unit / 23 e2e).

## B-03 Wave 1 known gap: lesson content is placeholder

- **Evidence:** `backend/prisma/seed.ts` gives every lesson a heading plus one
  placeholder sentence ("Learn X in this ... lesson") and each course one 3-question quiz.
- **Acceptance:** move content to versioned, schema-validated files (e.g. `content/<course>/<lesson>`)
  with a CI check; first make TWO courses excellent (Flutter, Cybersecurity); each lesson:
  objective, explanation, runnable/checkable example, common mistake, exercise, summary,
  and a lesson quiz with explanations for wrong answers. Verify code examples by executing
  them; check facts against official docs.

## B-04 Playground isolation (ADR required before any sandbox work)

- **Evidence:** README "Scope honesty" says the real code-execution sandbox is planned,
  not shipped; the playground is an honest preview.
- **Acceptance:** write an ADR (client-side sandbox vs isolated runner with no network,
  CPU/memory/time limits) before shipping anything.

## B-05 README/docs consolidation (Wave 4)

- **Evidence:** `docs/` contains many overlapping planning docs (ACCESSIBILITY, API,
  ARCHITECTURE, BEST_PLAN_V2, EXECUTION_DASHBOARD, GOLDEN_TESTS, PERFORMANCE,
  PRIVACY, PRODUCTION_READINESS_PLAN, PROJECT_PLAN, TEN_BRANCH_PLAN, THREAT_MODEL,
  TWENTY_BRANCH_PLAN, release, store) plus root planning docs (ROADMAP, PROGRESS,
  DECISIONS, BLOCKERS, UX_BLUEPRINT).
- **Acceptance:** consolidate overlapping planning docs into `docs/`; keep the root clean.

## B-06 CI pins Flutter 3.44.4 while codebase resolves against 3.50.x (from ROADMAP audit)

- **Evidence:** ROADMAP "Verified working" notes CI pins Flutter 3.44.4; local run with
  Flutter 3.50.3 passes all gates (analyze clean, format clean, 500 tests pass, web build
  pass, backend gates pass, audit 0 vulnerabilities).
- **Acceptance:** align CI on the current stable line (3.50.3) and regenerate goldens if
  any golden was rendered with the older SDK.

## B-07 Push access for `v2/integration` and task branches

- **Evidence:** `origin` is HTTPS without credentials; push works only via SSH
  (`git push git@github.com:yassinalkhulaqi/Tango.git <branch>`). `v2/integration`
  was created locally from `origin/main`.
- **Acceptance:** push `v2/integration` and task branches via SSH; open/merge the PR
  chain per `RELEASE_CHECKLIST.md`.
