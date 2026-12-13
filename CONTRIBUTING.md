# Contributing to CodeBro (Tango)

Thanks for helping out. This guide covers the workflow; the product and API context live in
[`README.md`](README.md), [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) and
[`docs/API.md`](docs/API.md).

## 1. Setup

Prerequisites: Flutter (stable, same version as CI), Node.js 20+, and for the database-backed
work PostgreSQL 16 and Redis 7 (Docker Compose or native).

```bash
git clone https://github.com/yassinalkhulaqi/Tango.git
cd Tango

# Client
flutter pub get

# API
cd backend
npm ci
cp .env.example .env     # fill in JWT secrets, CORS origins, DB/Redis passwords
npm run prisma:migrate   # or prisma:migrate:deploy against an existing database
npm run prisma:seed
npm run dev
```

## 2. Branches and commits

- Branch from `main`: `feat/<theme>`, `fix/<theme>`, `sec/<theme>`, `chore/<theme>`,
  `docs/<theme>`, `test/<theme>`, `refactor/<theme>`.
- Never commit directly to `main`, never force-push, never rewrite shared history.
- One branch = one coherent unit of work with tests and docs.
- Commits follow [Conventional Commits](https://www.conventionalcommits.org/):
  `feat(scope): …`, `fix(scope): …`, `sec(scope): …`, `test(scope): …`, `docs(scope): …`,
  `chore(scope): …`. The subject is imperative, the body explains the *why* and the verification.

## 3. Quality gates

Run before every push (CI enforces the same):

```bash
# Client
flutter analyze
dart format --output=none --set-exit-if-changed lib test
flutter test

# Backend
cd backend
npm run lint
npm run build
npm test
npm run test:e2e          # full-app suite requires DATABASE_URL + seeded DB
npm audit --omit=dev     # must stay clean
```

Rules:

- New behaviour needs tests. Bug fixes start with a failing test.
- Keep the coverage floor (55% lines overall; critical paths higher).
- `flutter analyze` and `npm run lint` must be clean (no warnings).
- Do not commit generated build output, `.env` files, keys or keystores.

## 4. Code style

- **Dart**: follow `analysis_options.yaml` (flutter_lints) and the existing feature-first layout
  `lib/features/<area>/{domain,data,presentation}`. Reuse `core/ui` and design tokens instead of
  hard-coded colors, spacing or text styles. Every user-facing string goes through
  `AppLocalizations`; every layout must survive RTL and 360 dp width.
- **TypeScript**: follow the NestJS module layout and the ESLint config. Controllers validate DTOs;
  services own business logic; Prisma is only used in services. Use the `{ data }` /
  `{ error: { code, message } }` envelopes. Never interpolate user input into raw SQL.
- Prefer small composable functions, explicit error paths, and no dead or commented-out code.

## 5. Security-sensitive changes

If you touch authentication, authorization, crypto, storage, file handling or dependencies:

1. Re-read [`SECURITY.md`](SECURITY.md) and [`docs/THREAT_MODEL.md`](docs/THREAT_MODEL.md).
2. Add authorization tests for anonymous and cross-user access.
3. Never log tokens, passwords, request bodies or reset links.
4. Report vulnerabilities privately (see `SECURITY.md`), not in a public PR.

## 6. Pull requests

- Keep the PR focused; describe the behaviour change and the verification commands you ran.
- Link the issue/roadmap item.
- Update docs (`README`, `CHANGELOG.md` under `Unreleased`, API spec via
  `npm run openapi:generate`) when behaviour changes.
- A maintainer reviews, CI must be green, then the maintainer merges.

## 7. Localization

Six locales are shipped: English (source), Arabic, French, Spanish, Turkish and Urdu. English is
the fallback. When adding strings: add the key to `StringKeys`, the English value in the English
catalogue, then translate where possible; a parity test guards drift. RTL is mandatory for
`ar`/`ur` - test with `Directionality(textDirection: TextDirection.rtl)`.
