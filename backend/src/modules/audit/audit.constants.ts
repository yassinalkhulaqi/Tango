/**
 * Namespaced audit actions. Stored as plain strings so a new event never needs
 * a database migration; keep the list alphabetical and documented.
 */
export const AuditActions = {
  /** A new account was created. */
  authRegister: 'auth.register',
  /** Successful password authentication. */
  authLogin: 'auth.login',
  /** Failed password authentication (actor known only when the email exists). */
  authLoginFailed: 'auth.login_failed',
  /** Too many consecutive failures: the account is temporarily locked. */
  authAccountLocked: 'auth.account_locked',
  /** Explicit sign-out. */
  authLogout: 'auth.logout',
  /** A rotated refresh token was replayed: every session was revoked. */
  authRefreshReuse: 'auth.refresh_reuse',
  /** An email-verification token was issued. */
  emailVerificationRequested: 'auth.email_verification_requested',
  /** The email address was confirmed with a single-use token. */
  emailVerified: 'auth.email_verified',
  /** A password-reset token was issued. */
  passwordResetRequested: 'auth.password_reset_requested',
  /** The password was changed through the reset flow. */
  passwordResetCompleted: 'auth.password_reset_completed',
  /** A short-lived step-up token was issued after password re-verification. */
  authStepUp: 'auth.step_up',
  /** One remote session (refresh token) was revoked. */
  authSessionRevoked: 'auth.session_revoked',
  /** Every other session was revoked at once. */
  authSessionsRevokedAll: 'auth.sessions_revoked_all',
  /** An administrator suspended an account. */
  adminUserSuspended: 'admin.user_suspended',
  /** An administrator lifted a suspension. */
  adminUserUnsuspended: 'admin.user_unsuspended',
  /** The account password was changed from a signed-in session. */
  authPasswordChanged: 'auth.password_changed',
  /** The account and its personal data were deleted. */
  accountDeleted: 'account.deleted',
  /** A machine-readable export of the account data was produced. */
  accountExported: 'account.exported',
  /** A TOTP enrollment was started (secret generated, not yet confirmed). */
  mfaEnrollmentStarted: 'mfa.enrollment_started',
  /** TOTP was confirmed and enabled for the account. */
  mfaEnabled: 'mfa.enabled',
  /** TOTP was disabled (requires a valid code). */
  mfaDisabled: 'mfa.disabled',
  /** A TOTP or recovery code was rejected. */
  mfaChallengeFailed: 'mfa.challenge_failed',
  /** A single-use recovery code was consumed. */
  mfaRecoveryUsed: 'mfa.recovery_used',
  /** The recovery-code set was rotated. */
  mfaRecoveryCodesRegenerated: 'mfa.recovery_codes_regenerated',
} as const;

export type AuditAction = (typeof AuditActions)[keyof typeof AuditActions];
