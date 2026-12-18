<div align="center">

# CodeBro · Tango

### Learn to code by building real things.

A gamified, developer-first learning platform: interactive lessons, quizzes, XP, streaks,
badges, leaderboards and a social feed - delivered by a Flutter client and a NestJS API.

[![Flutter](https://img.shields.io/badge/Flutter-3.50-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.14-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![NestJS](https://img.shields.io/badge/NestJS-11-E0234E?logo=nestjs&logoColor=white)](https://nestjs.com)
[![PostgreSQL](https://img.shields.io/badge/PostgreSQL-16-4169E1?logo=postgresql&logoColor=white)](https://postgresql.org)
[![Redis](https://img.shields.io/badge/Redis-7-DC382D?logo=redis&logoColor=white)](https://redis.io)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Tests](https://img.shields.io/badge/tests-482%20client%20%C2%B7%20283%20backend%20%C2%B7%2023%20e2e-brightgreen)](#testing)

[Features](#features) · [Architecture](#architecture) · [Quick start](#quick-start) ·
[Testing](#testing) · [Security](#security) · [Docs](#documentation) · [Contributing](#contributing)

</div>

---

## Why CodeBro?

Most learning apps stop at videos and multiple-choice. CodeBro treats learning like real
software work: read a concept, write code, see a diff, pass the quiz, earn XP, keep a streak,
compare with friends - in **six languages** (English, Arabic, French, Spanish, Turkish, Urdu)
with full **RTL** support and an **accessible**, IDE-inspired UI.

The repository is named `Tango`; the product is **CodeBro**.

## Features

| | |
|---|---|
| **Learn by building** | Course catalog → modules → lessons with theory, code blocks, exercises, an interactive editor and a playground |
| **Gamification that is earned** | Transactional XP ledger with levels, daily streaks with freezes, badges, daily quests, weekly/monthly/all-time/friends leaderboards |
| **Social** | Friend requests, friends, posts, likes and comments |
| **Developer-native UI** | Tokenized design system, dark IDE theme, glassmorphism, purposeful motion, Inter + Fira Code typography |
| **Global by default** | 6 locales, complete RTL mirroring, locale-aware numbers and dates |
| **Accessible** | Semantic labels, focus order, 48 dp targets, reduced-motion and font-scaling support |
| **Secure accounts** | JWT access + rotating refresh tokens, TOTP two-factor auth with recovery codes, login lockout, password reset, session management, data export and account deletion |
| **Production-shaped API** | Versioned REST API, validation everywhere, rate limiting, audit trail, health probes, OpenAPI contract, Redis-backed leaderboards with PostgreSQL fallback |

> **Scope honesty:** the AI assistant chat and a real code-execution sandbox are planned, not
> shipped - the playground is an honest preview. Everything else in the table works end to end.

## Tech stack

| Layer | Technology |
|---|---|
| Client | Flutter 3.50 · Dart 3.14 · Material 3 |
| State / routing | Riverpod · go_router |
| HTTP / models | Dio · Freezed · json_serializable |
| Local storage | shared_preferences · flutter_secure_storage |
| Backend | Node.js 20 · TypeScript · NestJS 11 |
| Database / cache | PostgreSQL 16 · Prisma 5 · Redis 7 |
| Auth | JWT access tokens · rotating refresh tokens (hashed at rest) · TOTP MFA |
| Quality | flutter_test · Jest · ESLint · GitHub Actions · CodeQL · gitleaks |
| Docs | Swagger/OpenAPI (committed spec) · Markdown |

## Architecture

```mermaid
flowchart LR
  subgraph Device
    App[Flutter client<br/>Android · iOS · Web]
  end
  App -->|HTTPS · JSON · Bearer JWT| API[NestJS API<br/>/api/v1]
  API --> DB[(PostgreSQL 16<br/>source of truth)]
  API -. optional accelerator .-> Cache[(Redis 7<br/>leaderboards · locks)]
```

- **Client** - feature-first: `lib/features/<area>/{domain,data,presentation}`, with shared
  design tokens, localization, networking and state in `lib/core` and the shell/router in
  `lib/app`.
- **API** - NestJS modules (`auth`, `users`, `courses`, `progress`, `quiz`, `xp`, `streaks`,
  `achievements`, `leaderboard`, `social`, `notifications`, `audit`, `health`) over Prisma.
  Global guards, validation pipe and exception envelope; Redis is an accelerator only.

Deep dive: [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md).

### Repository layout

```
lib/                 Flutter client (app shell, core, features)
backend/             NestJS API (src, prisma, test, docs, Dockerfile)
docs/                architecture, API, deployment, threat model, privacy, plans
test/                client unit / widget / golden / integration tests
assets/fonts/        bundled Inter + Fira Code (offline typography)
archive/legacy_ui/   reference-only snapshots, excluded from analysis
```

## Quick start

### Prerequisites

- Flutter **3.50.x** (stable) and Dart 3.14
- Node.js **20+** and npm
- PostgreSQL 16 and Redis 7 (Docker Compose provided) - only for the API

### Client

```bash
git clone https://github.com/yassinalkhulaqi/Tango.git
cd Tango
flutter pub get
flutter run                       # Android / iOS / Web / desktop
```

Point it at your API with `--dart-define=API_BASE_URL=http://10.0.2.2:3000/api/v1`
(Android emulator) or `http://localhost:3000/api/v1` (web/desktop).

### API

```bash
cd backend
cp .env.example .env              # fill in real secrets - never commit .env
docker compose up -d              # PostgreSQL + Redis + migrations + API
# or, against an existing database:
npm ci && npm run prisma:migrate:deploy && npm run prisma:seed
npm run dev                       # http://localhost:3000/api/v1
```

- Swagger UI (non-production): `http://localhost:3000/api/docs`
- Committed OpenAPI contract: [`backend/openapi.json`](backend/openapi.json)
- Human API reference: [`docs/API.md`](docs/API.md)

### Configuration

| Variable | Purpose | Default (dev) |
|---|---|---|
| `DATABASE_URL` | PostgreSQL connection string | `postgresql://codebro:codebro@localhost:5432/codebro` |
| `REDIS_HOST` / `REDIS_PORT` / `REDIS_PASSWORD` | Redis connection (optional accelerator) | `localhost:6379` |
| `JWT_ACCESS_SECRET` | Access token signing key | *required* |
| `JWT_REFRESH_SECRET` | Refresh token signing key | *required* |
| `MFA_ENCRYPTION_KEY` | Encrypts TOTP secrets at rest | derived from the JWT secret |
| `CORS_ORIGINS` | Comma-separated allowed origins | *required* |
| `JWT_ACCESS_TTL` | Access token lifetime | `15m` |
| `JWT_REFRESH_TTL` | Refresh token lifetime | `7d` |
| `PORT` / `API_PREFIX` | HTTP port / route prefix | `3000` / `api/v1` |
| `BODY_LIMIT` / `TRUST_PROXY` / `LOG_LEVEL` | Runtime hardening | `1mb` / `false` / `info` |

The full matrix with production guidance is in [`docs/DEPLOYMENT.md`](docs/DEPLOYMENT.md) and
[`backend/.env.example`](backend/.env.example).

## Testing

```bash
# Client
flutter analyze
dart format --output=none --set-exit-if-changed lib test
flutter test                      # unit · widget · golden · integration

# Backend
cd backend
npm run lint && npm run build
npm test                          # unit specs (no services needed)
npm run test:e2e                  # + full-app e2e when DATABASE_URL is set
npm audit --omit=dev              # must be clean
```

Current state, verified in this repository: **482 client tests**, **283 backend unit tests**,
**23 e2e tests** against real PostgreSQL + Redis, `flutter analyze` and ESLint clean, production
dependency audit clean, and a **55% line-coverage floor** enforced in CI.

E2E setup (migrations, seed, service containers) is documented in
[`backend/docs/DATABASE.md`](backend/docs/DATABASE.md).

## Security

Security is a first-class part of the product, not a checkbox:

- Short-lived JWT access tokens + rotating refresh tokens stored as bcrypt hashes, with reuse
  detection that revokes a whole token family.
- TOTP MFA (RFC 6238) with AES-256-GCM encrypted secrets and single-use hashed recovery codes.
- Per-account exponential login lockout, strict rate limiting, generic auth errors.
- Strict DTO validation, Prisma parameterized queries, ownership checks per resource.
- Helmet, exact CORS allow-list, request body limits, non-root containers, graceful shutdown.
- Secrets only in the environment; gitleaks scans the full git history in CI.
- Append-only audit trail for security-relevant events.

Report vulnerabilities privately - see [`SECURITY.md`](SECURITY.md). The design analysis lives
in [`docs/THREAT_MODEL.md`](docs/THREAT_MODEL.md); data handling in [`docs/PRIVACY.md`](docs/PRIVACY.md).

## Documentation

| Document | What it covers |
|---|---|
| [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) | System design, layering, request lifecycle, data consistency |
| [`docs/API.md`](docs/API.md) | Auth flows, envelopes, error codes, rate limits, versioning |
| [`docs/DEPLOYMENT.md`](docs/DEPLOYMENT.md) | Production topology, secrets, migrations, backups, rollback |
| [`docs/THREAT_MODEL.md`](docs/THREAT_MODEL.md) | STRIDE analysis, attack scenarios, residual risks |
| [`docs/PRIVACY.md`](docs/PRIVACY.md) | Data inventory, retention, user rights |
| [`SECURITY.md`](SECURITY.md) | Disclosure policy and deployment checklist |
| [`CONTRIBUTING.md`](CONTRIBUTING.md) | Setup, gates, style, PR workflow |
| [`docs/PROJECT_PLAN.md`](docs/PROJECT_PLAN.md) · [`UX_BLUEPRINT.md`](UX_BLUEPRINT.md) | Product plan and UX specification |
| [`CHANGELOG.md`](CHANGELOG.md) | Notable changes |

## Roadmap

Phases 0-4 of the [project plan](docs/PROJECT_PLAN.md) are delivered (documentation → client
foundation → backend → UI/UX completion → quality, CI and release). Remaining ideas:

- AI assistant chat and a real code-execution sandbox
- Email verification and notification preferences
- Web bundle-size budget and expanded accessibility/golden coverage

## Contributing

Contributions are welcome. Read [`CONTRIBUTING.md`](CONTRIBUTING.md) and
[`CODE_OF_CONDUCT.md`](CODE_OF_CONDUCT.md), branch from `main` (`feat/…`, `fix/…`, `sec/…`),
keep the test/lint gates green, and open a pull request.

```bash
git checkout -b feat/my-change
# ... make the change with tests ...
flutter analyze && flutter test
cd backend && npm run lint && npm test
```

## License

MIT - see [`LICENSE`](LICENSE).

## Author

**yassinalkhulaqi** - [GitHub](https://github.com/yassinalkhulaqi)

<div align="center">
<sub>Built with Flutter, NestJS, PostgreSQL and Redis · Made for developers who learn by building.</sub>
</div>
