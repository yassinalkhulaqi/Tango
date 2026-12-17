# Privacy & Data Handling

> This document describes what the CodeBro (Tango) platform stores, why, for how long, and what
> users can expect. It is the engineering source of truth for the privacy policy; the user-facing
> policy screens are delivered separately.

## 1. Principles

1. **Data minimization** – only what a feature needs is collected. No phone number, address,
   payment data, contacts, location, or device identifiers.
2. **No tracking** – no advertising SDKs, no third-party analytics, no cross-site cookies, no
   fingerprinting.
3. **Local by default** – theme/locale preferences live on the device
   (`shared_preferences`); tokens live in the platform secure store.
4. **Server-side authority** – XP, streaks, grades and leaderboards are computed by the API,
   never trusted from the client.
5. **User control** – export and deletion are user-initiated (see §6).

## 2. Data inventory

| Data | Where | Purpose | Retention |
| --- | --- | --- | --- |
| Email address | `User.email` (unique) | Login, account recovery, uniqueness | Until account deletion |
| Password hash (bcrypt, cost 12) | `User.passwordHash` | Authentication | Until changed/deleted |
| Display name, bio, avatar URL, locale | `User` | Public profile and localization | Until changed/deleted |
| XP, level, streak counters | `User` | Gamification | Until account deletion |
| Learning progress, quiz attempts | `Enrollment`, `LessonProgress`, `QuizAttempt` | Resume learning, show results | Until account deletion |
| XP ledger, streak events, badges, daily quests | `XPTransaction`, `StreakEvent`, `UserBadge`, `DailyQuest` | Explainable history | Until account deletion |
| Social graph and content | `Friendship`, `FriendRequest`, `SocialPost`, `PostLike`, `PostComment` | Social features | Until deleted by the user/author or account deletion |
| Notifications | `Notification` | In-app inbox | Until read/deleted or account deletion |
| Refresh tokens (bcrypt hashes, `jti`, expiry) | `RefreshToken` | Session continuity + reuse detection | Expire in 7 d; revoked rows pruned by the operator |
| Password-reset tokens (SHA-256 lookup + bcrypt hash) | `PasswordResetToken` | Recovery | 30 min TTL, single use |
| Request logs (correlation id, method, path, status, duration, user id) | Server logs | Security and operations | Operator-defined (recommend ≤ 30 d) |
| Leaderboard caches and locks | Redis | Performance only | Short TTL |

Not collected: IP addresses are processed transiently for rate limiting but are not persisted by
the application; request logs do not store them.

## 3. Purposes and legal basis (GDPR framing)

| Purpose | Basis |
| --- | --- |
| Providing the learning account and progress | Contract performance |
| Authentication, fraud/abuse prevention, rate limiting | Legitimate interest / security |
| Social features the user chooses to use | Contract performance |
| Product improvement (aggregate counts only) | Legitimate interest, no profiling |

## 4. Sharing and processors

- **No data is sold or shared with third parties for advertising.**
- Hosting/DB/Redis are operator-controlled infrastructure.
- Email delivery for password reset is operator-provided and not bundled.
- GitHub hosts the source code; production user data is not stored there.

## 5. Security measures

See [`SECURITY.md`](../SECURITY.md) and [`docs/THREAT_MODEL.md`](THREAT_MODEL.md): TLS in transit,
bcrypt-hashed credentials and refresh tokens, short-lived JWTs, strict input validation,
authorization on every object access, rate limiting, least-privilege CI, and no secrets in the repo.

## 6. User rights and how they are served

| Right | Implementation |
| --- | --- |
| Access | `GET /api/v1/users/me` returns the profile |
| Rectification | `PATCH /api/v1/users/me` |
| Portability/export | Planned machine-readable export endpoint (roadmap) |
| Erasure | Planned account-deletion endpoint with cascade (roadmap) |
| Restriction/objection | Contact the operator; no profiling to object to |
| Consent withdrawal | Locale/theme are local; no consent-dependent processing |

Until the export/delete endpoints ship, a user can request them from the operator, who can act
directly on the database with the audit trail required by §2.

## 7. Children

The service is a general developer-learning product and is not directed at children under 13 (or
the local digital-consent age). Do not knowingly collect their data.

## 8. Cookies and local storage

The API is token-based and sets **no cookies**. The client stores on-device: secure-store tokens,
and non-sensitive preferences (locale, theme) in shared preferences.

## 9. Analytics and crash reporting

None by default. The client has an opt-in, local-only crash log: when the user enables
"Share crash reports", redacted error reports (no tokens, emails or credentials) are kept in a
bounded in-memory buffer on the device. Nothing is uploaded anywhere; a remote uploader would
require a separate privacy review. Any future analytics must be opt-in, aggregate, and documented
here and in the threat model before shipping.

## 10. Changes

Material changes to this document require review in the same pull request as the code change that
introduces them.
