# Security Policy

## Supported versions

The project is pre-1.x on the client and 1.x on the API. Security fixes land on `main`; only the
latest release line is supported.

| Component | Supported |
| --- | --- |
| API (`backend/`) | latest release on `main` |
| Client (`lib/`) | latest release on `main` |

## Reporting a vulnerability

**Please do not open a public issue for a suspected vulnerability.**

Use GitHub's private vulnerability reporting: open the repository's **Security** tab →
**Report a vulnerability** (a private advisory visible only to the maintainers). If that is
unavailable, contact the maintainer listed in `README.md` through a private channel of their
GitHub profile and say you have a security report.

Please include:

- affected component (API, client, CI, docs) and version/commit,
- a minimal reproduction (request/response, payload, steps),
- impact you believe is achievable (e.g. account takeover, data exposure),
- any logs or screenshots with secrets and personal data redacted.

## What to expect

| Stage | Target |
| --- | --- |
| Acknowledgement | 3 business days |
| Initial assessment (severity + plan) | 7 business days |
| Fix or mitigation for high/critical | 30 days |
| Fix for medium/low | next scheduled release |
| Public disclosure | coordinated, default 90 days after report |

We credit reporters in the advisory unless you ask to stay anonymous. Please give us the
agreed window before publishing details.

## In scope

- the REST API and its authentication/authorization logic,
- the Flutter client (storage of tokens, deep links, WebView-free UI),
- committed configuration, CI pipelines and container images,
- data isolation between users.

## Out of scope

- findings that require an already-compromised device or root/admin access to the server,
- brute force / rate-limit reports without a bypass of the implemented throttling,
- missing security headers on non-HTML API responses where they have no effect,
- self-XSS that requires pasting a payload into the victim's own developer console,
- dependency advisories that are dev-only and never shipped (documented in `CHANGELOG.md`),
- social engineering of maintainers or users.

## Security architecture (summary)

- **Authentication** – short-lived JWT access tokens (default 15 min) plus rotating refresh
  tokens (default 7 d). Refresh tokens are stored as bcrypt hashes in PostgreSQL, rotated on every
  use, and a reused token revokes the whole family. Passwords use bcrypt with a configurable cost
  (default 12). TOTP MFA (RFC 6238, encrypted secrets at rest, single-use hashed recovery codes)
  and per-account exponential login lockout are enforced server-side.
- **Password reset** – 256-bit random tokens, indexed SHA-256 lookup hash + bcrypt verification,
  single use, 30 min TTL, generic responses (no account enumeration), sessions revoked on reset.
- **Authorization** – global JWT guard with `@Public()` opt-outs, role guard for admin routes,
  per-resource ownership checks in services.
- **Input handling** – global `ValidationPipe` with `whitelist` and `forbidNonWhitelisted`,
  Prisma parameterized queries, no raw SQL string interpolation.
- **Abuse prevention** – per-IP throttling (global + stricter auth buckets), 1 MB body limit,
  strict CORS allow-list, Helmet headers.
- **Secrets** – environment variables only; `.env` is git-ignored; `.env.example` holds
  placeholders; the API refuses to start without JWT secrets and CORS origins.
- **Logging** – structured request logs with a correlation id, method, path, status, duration and
  user id. No request bodies, passwords or tokens are logged.
- **Client storage** – tokens live in `flutter_secure_storage` (Keychain/Keystore/encrypted
  shared preferences), never in shared preferences or logs.

## Deployment hardening checklist

- [ ] Unique, high-entropy `JWT_ACCESS_SECRET`, `JWT_REFRESH_SECRET`, database and Redis passwords
- [ ] TLS terminated in front of the API; `TRUST_PROXY` set to the proxy hop count
- [ ] `CORS_ORIGINS` restricted to the real client origins
- [ ] Database and Redis not exposed to the public internet
- [ ] `prisma migrate deploy` executed as part of the release (compose does this)
- [ ] Backups configured and restore tested (see `backend/docs/DATABASE.md`)
- [ ] Readiness/liveness probes wired to `/api/v1/health/ready` and `/api/v1/health/live`
- [ ] Logs shipped somewhere durable, with `LOG_LEVEL=info` in production
- [ ] Dependency audit gate green (`npm audit --omit=dev`)

## Secret handling

- No secret is committed: `.env*` files, keys, keystores and certificates are git-ignored,
  and `.env.example` contains placeholders only.
- `.gitleaks.toml` extends the default gitleaks rules plus a project-specific JWT-secret rule.
- CI scans the full git history on every change; the current history (155 commits) is clean.
- Local check before committing: `./scripts/scan-secrets.sh --staged` (falls back to a
  pattern grep when gitleaks is not installed).
- If a secret ever lands in a commit, treat it as compromised: rotate it first, then purge the
  history and notify the maintainer.

## Dependencies

Production dependency advisories are gated in CI. Development-only advisories in the build/lint
toolchain are reviewed but do not block releases because they never ship in the production image.

## Known limitations

Tracked in `docs/THREAT_MODEL.md` §7 and `BLOCKERS.md`: email verification is not yet enforced,
and access tokens remain valid until expiry after a logout (refresh tokens are revoked
immediately). Per-account login lockout and TOTP MFA (with hashed single-use recovery codes)
are implemented.
