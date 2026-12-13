# Architecture

> How the system is put together today. For the product vision and the historical audit see
> [`PROJECT_PLAN.md`](PROJECT_PLAN.md); for endpoints see [`API.md`](API.md); for risks see
> [`THREAT_MODEL.md`](THREAT_MODEL.md).

## 1. System context

```mermaid
flowchart LR
  subgraph Device
    App[Flutter client\nAndroid · iOS · Web · Desktop]
  end
  subgraph Edge
    Proxy[TLS terminator / reverse proxy]
  end
  subgraph Server
    API[NestJS 11 REST API\n/api/v1]
    DB[(PostgreSQL 16\nsource of truth)]
    Cache[(Redis 7\nleaderboard cache + locks)]
  end
  App -->|HTTPS · JSON · Bearer JWT| Proxy --> API
  API --> DB
  API -. optional .-> Cache
```

The API is stateless (JWT); PostgreSQL is authoritative and Redis is an optional accelerator -
the API degrades to Postgres-only when Redis is unavailable.

## 2. Repository layout

```
lib/                     Flutter client
  main.dart              bootstrap only
  app/                   shell, router + auth guard, theme, flavors, config
  core/
    theme/               design tokens (colors, type, spacing, radius, motion)
    ui/                  shared design-system widgets
    localization/        StringKeys, 6 catalogues, RTL widgets, formatting
    network/             Dio client, retry/refresh, API exceptions
    state/               session, locale, theme providers
    forms/ a11y/ data/ extensions/
  features/<area>/       domain/ (entities + contracts), data/ (DTOs + repos),
                         presentation/ (pages, widgets, controllers)
backend/                 NestJS API
  prisma/                schema, migrations, seed
  src/
    main.ts              bootstrap: helmet, CORS, limit, logger, prefix, pipes
    app.module.ts        config, throttler, guards, feature modules
    common/              guards, decorators, filter, interceptors, pagination,
                         xp/streak/quest math, request context, audit helpers
    prisma/ redis/       infrastructure services
    modules/             auth, users, courses, progress, quiz, xp, streaks,
                         achievements, leaderboard, social, notifications,
                         health, audit
  test/                  e2e (mocked auth + full-app against real infra)
archive/legacy_ui/       reference-only snapshots, excluded from analysis
docs/                    plans, API, architecture, threat model, privacy, release
```

## 3. Client architecture

- **Layering** – `domain` holds entities and repository contracts; `data` implements them over
  the API; `presentation` renders with Riverpod providers and never talks HTTP directly.
- **State** – Riverpod providers; `SessionNotifier` owns the auth session and persists tokens
  through the narrow `SessionStore` contract backed by `flutter_secure_storage`.
- **Routing** – `go_router` with a `ShellRoute` for the bottom navigation and a redirect-based
  auth guard driven by the session state (`refreshListenable`).
- **Networking** – one `Dio`-based `ApiClient` with bearer injection, single-flight token
  refresh on 401, bounded retries with exponential backoff for idempotent requests, and typed
  `ApiException` mapping.
- **Design system** – token-first (`core/theme` + `core/ui`); no hard-coded colors/spacing in
  features. Golden tests protect the shared widgets.
- **Localization** – `StringKeys` + per-locale catalogues (en, ar, fr, es, tr, ur), English
  fallback, RTL-aware widgets and locale-aware number/date formatting.

```mermaid
flowchart TB
  Page[Presentation page] --> Provider[Riverpod provider]
  Provider --> Controller[Controller / Notifier]
  Controller --> Repo[Repository contract]
  Repo --> Impl[API repository]
  Impl --> Client[ApiClient / Dio]
  Client --> API[(Backend)]
```

## 4. Backend architecture

NestJS modules with global infrastructure:

- **Global guards**: `ThrottlerGuard` → `JwtAuthGuard` → `RolesGuard` (opt out with `@Public()`,
  restrict with `@Roles(...)`).
- **Global pipe**: `ValidationPipe` (`whitelist`, `forbidNonWhitelisted`, `transform`) - DTOs are
  the API contract.
- **Global filter**: `AllExceptionsFilter` maps `ApiError`, `HttpException`, Prisma errors and
  unknown failures to the `{ error: { code, message, details?, requestId? } }` envelope; stacks
  never leave the server.
- **Global interceptor**: camelCase JSON output.
- **Request context**: `RequestContextMiddleware` assigns a correlation id and runs the request
  inside an `AsyncLocalStorage`, so services (audit trail) can attach the request id without
  threading it through call signatures.

### Request lifecycle

```mermaid
sequenceDiagram
  participant C as Client
  participant M as Middleware
  participant T as Throttler
  participant J as JWT guard
  participant R as Roles guard
  participant V as Validation
  participant S as Service
  participant P as Prisma
  C->>M: HTTP request
  M->>M: assign X-Request-Id, open context
  M->>T: rate limit check
  T->>J: verify bearer token
  J->>R: attach user
  R->>V: role check
  V->>S: validated DTO
  S->>P: parameterized query
  P-->>C: { data } or { error }
```

### Domain modules

| Module | Responsibility |
| --- | --- |
| `auth` | Register/login, refresh rotation + reuse detection, logout, password reset, MFA (TOTP), step-up |
| `users` | Profile, settings, search, admin overview |
| `courses` | Catalogue, categories, course/module/lesson reads |
| `progress` | Enrollment, lesson completion, dashboards, daily quests |
| `quiz` | Quiz delivery and server-side grading |
| `xp` | Ledger, summary, level math |
| `streaks` | Check-in, freezes, stats |
| `achievements` | Badge catalogue and evaluation |
| `leaderboard` | Weekly/monthly/all-time/friends rankings, Redis-cached |
| `social` | Friends, posts, likes, comments |
| `notifications` | Inbox and read state |
| `audit` | Append-only security event trail + admin query |
| `health` | Liveness, readiness, dependency snapshot |

### Data and consistency

- XP is a lifetime counter on `User` **and** an append-only `XPTransaction` ledger with a unique
  `(user, reason, reference)` key - awards are idempotent and transactional.
- Streaks are derived from `StreakEvent` rows with a per-day unique key.
- Leaderboards read Redis sorted sets; a PostgreSQL query rebuilds them on a miss under a Redis
  lock, and the cache is invalidated/incremented on XP changes.
- Refresh tokens and reset tokens are stored hashed (bcrypt / SHA-256 lookup), single use.
- TOTP secrets are encrypted with AES-256-GCM; recovery codes are SHA-256 hashed and single use.

## 5. Cross-cutting concerns

| Concern | Client | Backend |
| --- | --- | --- |
| Errors | `ApiException` → localized messages | `AllExceptionsFilter` envelope + request id |
| Observability | error states, skeletons | structured request logs, `/health/*`, audit trail |
| Security | secure storage, HTTPS, guarded routes | validation, guards, throttling, lockout, MFA, hashed tokens |
| i18n | 6 locales, RTL | locale field on the profile only (API is language-neutral) |
| Testing | widget/unit/golden/integration | Jest unit per module + mocked auth e2e + real-infra e2e |

## 6. Deployment topology

```mermaid
flowchart LR
  User --> CDN[Static web build / stores] --> API
  API --> PG[(PostgreSQL 16)]
  API --> RD[(Redis 7)]
  Migrate[one-shot migrate] --> PG
  API --> Logs[Logs / monitoring]
```

- API container: multi-stage, non-root, `dumb-init`, healthcheck on `/health/live`.
- Compose: Postgres + Redis + one-shot `migrate` + API (waits for the migration).
- Required secrets: database and Redis passwords, JWT access/refresh secrets, CORS origins.
- Release flow and manual steps: [`deployment guide`](DEPLOYMENT.md) and the release checklist.

## 7. Extension points

- Email delivery: implement a provider behind the password-reset service method (a dev mode
  already returns the token).
- New auth factors: `MfaService` and `AuditActions` are the seams.
- New client features: add `lib/features/<area>` with domain/data/presentation and register the
  route in `lib/app/router.dart`.
- New API resources: add a Nest module, Prisma model + migration, DTOs, service tests, and
  regenerate `openapi.json`.
