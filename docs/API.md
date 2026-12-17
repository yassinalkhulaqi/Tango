# API Reference

> The machine-readable contract is [`backend/openapi.json`](../backend/openapi.json), generated from
> the running application (`npm run openapi:generate` in `backend/`) and guarded in CI against
> drift. Swagger UI is served at `/api/docs` outside production.
>
> Human-readable overview of the same API: this document.

## Base URL and versioning

| Environment | Base URL |
| --- | --- |
| Local | `http://localhost:3000/api/v1` |
| Staging | `https://api.staging.codebro.dev/api/v1` |
| Production | `https://api.codebro.dev/api/v1` |

The prefix is configurable (`API_PREFIX`, default `api/v1`). Breaking changes ship as a new
major version (`/api/v2`) while the previous version keeps working through a deprecation window.

All payloads are JSON (`Content-Type: application/json`), field names are camelCase.

## Authentication

```mermaid
sequenceDiagram
  participant C as Client
  participant A as API
  C->>A: POST /auth/login { email, password }
  alt MFA disabled
    A-->>C: accessToken (15m) + refreshToken (7d)
  else MFA enabled
    A-->>C: { mfaRequired: true, mfaToken (5m) }
    C->>A: POST /auth/mfa/challenge { mfaToken, code }
    A-->>C: accessToken + refreshToken
  end
  C->>A: GET /me with Authorization: Bearer <accessToken>
  C->>A: POST /auth/refresh { refreshToken }  (rotates both)
```

- Send `Authorization: Bearer <accessToken>` on protected routes.
- Access tokens are short-lived JWTs; refresh tokens rotate on every refresh. Reusing a rotated
  refresh token revokes every session for that user.
- Password reset: `POST /auth/forgot-password` (generic response) then `POST /auth/reset-password`
  with the single-use token; all sessions are revoked.
- Email verification: `GET /auth/email/status`, `POST /auth/email/verification/request`
  (authenticated, single-use hashed token) then `POST /auth/email/verify { token }`. No email
  provider is bundled; in development `EMAIL_VERIFICATION_RETURN_TOKEN=true` returns the token.
- MFA: `POST /auth/mfa/enroll` → `POST /auth/mfa/confirm` (returns recovery codes once). Login then
  returns a challenge, completed with a TOTP or recovery code via `POST /auth/mfa/challenge`.
  `POST /auth/mfa/verify` checks a code for step-up, `POST /auth/step-up` re-verifies the password.

- Moderation: `POST /social/blocks`, `GET /social/blocks`, `DELETE /social/blocks/:id` and
  `POST /social/reports`. Reports queue for MODERATOR/ADMIN: `GET /social/admin/reports`,
  `POST /social/admin/reports/:id/resolve`.
- Administration: `GET /admin/users`, `POST /admin/users/:id/suspend`,
  `POST /admin/users/:id/unsuspend` (ADMIN only). Suspension revokes refresh tokens immediately
  and blocks login/refresh with `403 ACCOUNT_SUSPENDED`; existing access tokens lapse within
  their 15-minute lifetime.

- Notification preferences: `GET /notifications/preferences`,
  `PATCH /notifications/preferences/:type { inApp?, push? }` and
  `PUT /notifications/quiet-hours { enabled, startHour?, endHour?, timezone? }`. Quiet hours
  suppress push only; the in-app inbox follows the per-type matrix. SYSTEM notifications always
  deliver.

- Media: `POST /users/me/avatar` (multipart `file`: PNG, JPEG or WebP, 2 MB max; validated by
  magic bytes, never by the declared MIME type) returns the updated profile. Uploaded avatars are
  served from `GET /media/avatars/:key` (public, immutable cache headers).

## Response envelopes

```jsonc
// single resource
{ "data": { "id": "clx…" } }

// list
{ "data": [ … ], "meta": { "nextCursor": "clx…", "hasMore": true, "total": 42 } }

// error
{ "error": { "code": "VALIDATION_ERROR", "message": "email must be an email", "details": […], "requestId": "…" } }
```

Paginated lists accept `limit` (1–100, default 20) and `cursor` (the previous `meta.nextCursor`).
Treat `nextCursor` as opaque.

## Common status codes and error codes

| HTTP | `error.code` | Meaning |
| --- | --- | --- |
| 400 | `VALIDATION_ERROR` | Body/query failed validation |
| 400 | `INVALID_MFA_CODE` | Wrong TOTP/recovery code |
| 400 | `INVALID_RESET_TOKEN` | Reset token invalid, used or expired |
| 401 | `UNAUTHENTICATED` | Missing/expired access token |
| 401 | `INVALID_CREDENTIALS` | Wrong email/password (also used for locked accounts) |
| 401 | `INVALID_REFRESH_TOKEN` | Refresh token invalid, rotated or reused |
| 401 | `INVALID_MFA_TOKEN` | MFA challenge token invalid or expired |
| 403 | `FORBIDDEN` | Authenticated but not allowed (role/ownership) |
| 404 | `NOT_FOUND` | Resource does not exist or is not visible to you |
| 409 | `CONFLICT` / `EMAIL_IN_USE` | Unique constraint or duplicate resource |
| 429 | `HTTP_429` | Rate limited (see below) |
| 500 | `INTERNAL_ERROR` | Unexpected failure; `requestId` is in the body and logs |

Every response carries an `X-Request-Id` header; send your own `X-Request-Id` to have it preserved
in logs (useful for support).

## Rate limits

Defaults (per IP, configurable): 100 requests/min globally, stricter buckets on authentication:

| Endpoints | Limit |
| --- | --- |
| `POST /auth/register`, `/auth/login` | 5/min |
| `POST /auth/mfa/challenge` | 10/min |
| `POST /auth/refresh` | 20/min |
| `POST /auth/forgot-password`, `/auth/reset-password` | 3/min |
| MFA management, step-up | 5–10/min |

Accounts also lock temporarily after 5 consecutive failed logins (1 min → 5 min → 15 min → 1 h).

## Endpoint groups

| Group | Path | Notes |
| --- | --- | --- |
| Auth | `/auth/*` | Register, login, MFA, refresh, logout, password reset, step-up |
| Users | `/users/*` | Profile, settings, search, public profile, admin overview |
| Courses | `/courses/*` | Catalogue, categories, course/module/lesson reads |
| Progress | `/progress/*` | Enroll, complete lessons, overall/course stats, daily quests |
| Quizzes | `/quizzes/*` | Quiz read, submit attempts, my attempts |
| XP | `/xp/*` | Summary and ledger |
| Streaks | `/streaks/*` | Check-in, freeze, stats |
| Achievements | `/achievements/*` | Badge catalogue, mine, evaluate |
| Leaderboard | `/leaderboard`, `/leaderboard/me` | weekly, monthly, allTime, friends |
| Social | `/social/*` | Friend requests, friends, posts, likes, comments |
| Notifications | `/notifications/*` | Inbox, unread count, mark read |
| Admin | `/admin/audit-logs`, `/users/admin/overview` | Role-gated (ADMIN) |
| Health | `/health`, `/health/live`, `/health/ready` | Public probes |

The full per-endpoint table lives in [`backend/README.md`](../backend/README.md#endpoint-table).

## Health probes

| Path | Purpose | Failure semantics |
| --- | --- | --- |
| `/health/live` | Process is up | Always 200 while the event loop runs |
| `/health/ready` | Can serve traffic | 503 when PostgreSQL is unreachable (Redis is optional) |
| `/health` | Full snapshot | 200 with `status: "ok" \| "degraded"`, `database`, `redis` |

## Versioning and deprecation

1. Additive fields and new endpoints ship in the current version.
2. Removing or changing fields requires a new major version.
3. Deprecated fields stay functional for at least one release and appear in the changelog.
