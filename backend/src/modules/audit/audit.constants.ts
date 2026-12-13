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
  /** A password-reset token was issued. */
  passwordResetRequested: 'auth.password_reset_requested',
  /** The password was changed through the reset flow. */
  passwordResetCompleted: 'auth.password_reset_completed',
} as const;

export type AuditAction = (typeof AuditActions)[keyof typeof AuditActions];
