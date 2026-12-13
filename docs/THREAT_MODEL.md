# Threat Model

> Method: STRIDE over the actual architecture of CodeBro (Tango), reviewed against the code in
> `backend/src`, `lib/` and the deployment files. Owner: engineering. Re-review when a trust
> boundary changes (new provider, new storage, new auth factor).

## 1. System model

```mermaid
flowchart LR
  subgraph User device
    C[Flutter client\nAndroid · iOS · Web]
  end
  subgraph Edge
    P[TLS terminator / reverse proxy]
  end
  subgraph Server
    A[NestJS API]
    D[(PostgreSQL 16)]
    R[(Redis 7)]
  end
  subgraph Supply chain
    G[GitHub repo + Actions]
    N[npm / pub registries]
    I[Container registry]
  end
  C -->|HTTPS JSON + Bearer JWT| P --> A
  A --> D
  A --> R
  G -->|build, test, scan| I --> A
  N -->|dependencies| A
  N -->|dependencies| C
```

### Components and trust level

| Component | Trust | Notes |
| --- | --- | --- |
| Flutter client | **Untrusted** | Runs on user devices; can be modified or proxied |
| API | Trusted code, **untrusted input** | Enforces authz; every request is hostile until validated |
| PostgreSQL | Trusted | Private network only; parameterized access via Prisma |
| Redis | Trusted, optional | Caches/locks only; API degrades to Postgres when absent |
| Reverse proxy | Trusted for TLS/rate limiting | `TRUST_PROXY` must match the real topology |
| CI/CD + registries | Trusted with least privilege | `contents: read`, no long-lived deploy secrets yet |
| Admin user | Privileged insider | Can see platform aggregates; every action audited (in progress) |

## 2. Assets

| Asset | Impact if compromised |
| --- | --- |
| User credentials (bcrypt hashes) | Account takeover, credential stuffing |
| Refresh tokens (bcrypt hashes at rest) | Persistent session takeover |
| Access tokens (JWTs) | Short-lived impersonation |
| Password-reset tokens | Account takeover if leaked before use |
| Personal data (email, display name, bio, avatar, locale) | Privacy harm, phishing |
| Learning data (progress, XP, streaks, quiz attempts) | Integrity loss, unfair leaderboard |
| Social content (posts, comments, friendships) | Harassment, data exposure |
| Admin role | Platform-wide integrity and data exposure |
| Secrets (JWT, DB, Redis) | Total compromise of the backend |
| Release artifacts / CI | Supply-chain compromise |

## 3. Actors

- **Anonymous internet user** – unauthenticated attacker or scanner.
- **Authenticated malicious user** – has an account; tries horizontal/vertical escalation.
- **Compromised account owner** – attacker who stole credentials or a token.
- **Malicious insider / compromised admin** – has legitimate elevated access.
- **Supply-chain attacker** – malicious dependency, action, or image.
- **Network attacker** – on-path between client and API.
- **Curious/abusive user** – scrapes, spams, harasses, or overloads resources.

## 4. Trust boundaries

1. **Client ↔ API**: everything from the client is attacker-controlled (headers, tokens, bodies,
   ids). Authentication and every authorization decision happen server-side.
2. **API ↔ database/cache**: credentials are secret env vars; the DB is never exposed publicly.
3. **API ↔ proxy**: client IP is only trustworthy when `TRUST_PROXY` matches the hop count.
4. **CI ↔ production**: build artifacts cross from CI to servers; secrets must not enter the repo.
5. **User ↔ user**: any object referenced by id must be re-authorized against the caller.

## 5. STRIDE analysis by component

### 5.1 Authentication (`backend/src/modules/auth`)

| Threat | Scenario | Mitigation | Status |
| --- | --- | --- | --- |
| **S**poofing | Credential stuffing / guessed passwords | bcrypt cost 12, generic errors, auth throttling 5/min per IP | Mitigated |
| Spoofing | Stolen refresh token replayed after rotation | Rotation on every use; reuse revokes the whole family; bcrypt hash at rest | Mitigated |
| Spoofing | Forged JWT | HMAC secret from env, validated at startup, short TTL | Mitigated |
| **T**ampering | Password-reset token guessed or reused | 256-bit random, SHA-256 lookup + bcrypt verify, single use, 30 min TTL | Mitigated |
| Tampering | Access token replayed after logout | Logout revokes refresh tokens only; access JWT lives until expiry (≤15 min) | **Accepted risk** (see §7) |
| **R**epudiation | User denies a login/password change | Structured request logs; no security audit ledger yet | **Partial** (audit log planned) |
| **I**nfo disclosure | Reset endpoint reveals whether an email exists | Always returns the same generic response | Mitigated |
| Info disclosure | Token leaked via logs | Bodies/tokens are never logged; only method/path/status/userId | Mitigated |
| **D**oS | Password-spray across many accounts | Per-IP throttle plus per-account exponential lockout (5 failures → 1 min → 5 min → 15 min → 1 h) | Mitigated |
| **E**levation | JWT role claim tampered to admin | RolesGuard reads the stored user role, not the JWT claim | Mitigated |
| Elevation | Second factor bypass | Server-side TOTP MFA with encrypted secrets, single-use recovery codes, MFA challenge JWTs | Mitigated |

### 5.2 API surface (all modules)

| Threat | Scenario | Mitigation | Status |
| --- | --- | --- | --- |
| Spoofing | Accessing another user's objects by id (IDOR/BOLA) | Service-level ownership checks; e2e/unit tests per module | Mitigated (continue testing) |
| Tampering | Mass assignment of `role`, `xp`, `level` | `whitelist` + `forbidNonWhitelisted`; DTOs exclude privileged fields; server computes XP | Mitigated |
| Tampering | SQL injection | Prisma parameterized queries; no interpolated raw SQL | Mitigated |
| Repudiation | No trace of destructive actions | Request logs; admin audit trail planned | Partial |
| Info disclosure | Verbose stack traces to clients | Global exception filter returns a generic envelope; stack only in server logs | Mitigated |
| DoS | Huge bodies / expensive queries | 1 MB body limit, throttle, cursor pagination with bounded limits | Mitigated |
| DoS | Redis unavailable | API falls back to PostgreSQL; readiness only requires the DB | Mitigated |
| Elevation | Admin endpoints reachable by users | `@Roles(ADMIN)` + RolesGuard | Mitigated |
| Elevation | Replay of idempotent XP awards | XP ledger unique per `(user, reason, reference)` | Mitigated |

### 5.3 Client (`lib/`)

| Threat | Scenario | Mitigation | Status |
| --- | --- | --- | --- |
| Spoofing | Tokens stolen from device storage | `flutter_secure_storage` (Keychain/Keystore/encrypted prefs) | Mitigated |
| Info disclosure | Tokens/PII in logs | No token logging in the client | Mitigated |
| Tampering | Man-in-the-middle on plain HTTP | Release builds point at HTTPS API origins; no user-CA trust bypass | Mitigated (no pinning) |
| Info disclosure | Screenshot/recents preview of sensitive data | Not addressed | Accepted (no secrets on screen) |
| Elevation | Deep link reaches an authenticated screen unauthenticated | go_router auth guard redirects to login | Mitigated |
| Info disclosure | Web target stores tokens in browser storage | `flutter_secure_storage` web limitations documented | Accepted risk |

### 5.4 Infrastructure and supply chain

| Threat | Scenario | Mitigation | Status |
| --- | --- | --- | --- |
| Tampering | Malicious npm/pub dependency | Lockfiles, Dependabot, `npm audit --omit=dev` gate, CodeQL | Mitigated (residual) |
| Tampering | Malicious GitHub Action | Actions pinned to major tags; least-privilege `permissions` | Partial (pin SHAs possible) |
| Info disclosure | Secrets committed | `.env` ignored, `.env.example` placeholders, secret-scan job | Mitigated |
| Info disclosure | Container runs as root | Non-root `node` user in the production image | Mitigated |
| DoS | Container killed without draining | `dumb-init`, SIGTERM handling, graceful shutdown hooks | Mitigated |
| Elevation | Compose defaults used in production | Required env vars; no silent placeholder secrets | Mitigated |

## 6. Attack scenarios (end to end)

1. **Account takeover via reset token leak** – attacker needs the raw token; it exists only in the
   response when `PASSWORD_RESET_RETURN_TOKEN=true` (dev) or in the email the operator sends. It is
   stored bcrypt-hashed, is single use, expires in 30 min, and revokes sessions on use. Residual:
   email delivery is operator-provided.
2. **Refresh-token theft** – stolen refresh token works once; the legitimate client's next refresh
   triggers reuse detection and revokes all of that user's sessions.
3. **Privilege escalation via mass assignment** – blocked by DTO whitelisting and by reading the
   role from the database.
4. **IDOR on social/progress ids** – every service re-checks ownership; tests cover cross-user
   access. Continuous e2e coverage is a roadmap item.
5. **Leaderboard manipulation** – XP is only awarded server-side inside transactions with a
   unique ledger reference; quiz grading is server-side.
6. **Resource exhaustion** – throttling + body limit + DB indexes; no per-account lockout yet.
7. **Supply-chain compromise** – audit gate, CodeQL, Dependabot, lockfiles; image built from the
   reviewed Dockerfile.

## 7. Residual risk register

| Id | Risk | Likelihood | Impact | Treatment |
| --- | --- | --- | --- | --- |
| R1 | ~~No server-side MFA enforcement~~ | Medium | High | **Resolved**: TOTP MFA enforced server-side |
| R2 | ~~No per-account lockout~~ | Medium | Medium | **Resolved**: exponential lockout with audit events |
| R3 | No security audit ledger | Medium | Medium | Deliver `AuditLog` (`feat/backend-audit-log`) |
| R4 | Access token valid after logout | Low | Medium | Short TTL; optional denylist in a later branch |
| R5 | Email ownership unverified | Medium | Medium | Deliver email verification (`feat/auth-email-verification`) |
| R6 | No certificate pinning | Low | Medium | Accepted: web + mobile rely on platform trust store |
| R7 | Web builds store tokens in browser storage | Medium | Medium | Documented; CSP and short TTL limit impact |
| R8 | GitHub Actions pinned to tags | Low | High | Pin to commit SHAs in a hardening pass |
| R9 | No WAF/DDoS protection at the app edge | Medium | Medium | Deploy behind a managed proxy/CDN |

## 8. Review checklist for changes

- Does the change add a new trust boundary, data store, or third party? Update this document.
- Does it add an endpoint? Add authorization tests for another user and for anonymous access.
- Does it log? Never log tokens, passwords, bodies, or reset links.
- Does it accept a URL/file? Validate scheme/host/MIME/size and fail closed.
- Does it touch auth? Re-run the auth e2e suite and update §5.1.
