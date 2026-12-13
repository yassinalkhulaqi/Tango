/**
 * Per-account login lockout. Kept as pure functions so the policy is
 * unit-tested independently of the service.
 */
export const MAX_FAILED_ATTEMPTS = 5;

const BACKOFF_MS = [60_000, 5 * 60_000, 15 * 60_000, 60 * 60_000];

/**
 * Lock duration after `failedAttempts` consecutive failures:
 * 0 below the threshold, then 1 min, 5 min, 15 min and 1 h (capped).
 */
export function lockoutDurationMs(failedAttempts: number): number {
  if (failedAttempts < MAX_FAILED_ATTEMPTS) return 0;
  const step = Math.min(failedAttempts - MAX_FAILED_ATTEMPTS, BACKOFF_MS.length - 1);
  return BACKOFF_MS[step];
}

export function isLocked(lockedUntil: Date | null | undefined, now: Date = new Date()): boolean {
  return Boolean(lockedUntil && lockedUntil.getTime() > now.getTime());
}
