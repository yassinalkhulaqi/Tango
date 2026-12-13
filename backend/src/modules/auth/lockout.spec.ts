import { isLocked, lockoutDurationMs, MAX_FAILED_ATTEMPTS } from './lockout';

describe('login lockout policy', () => {
  it('does not lock below the threshold', () => {
    expect(lockoutDurationMs(0)).toBe(0);
    expect(lockoutDurationMs(MAX_FAILED_ATTEMPTS - 1)).toBe(0);
  });

  it('backs off exponentially and caps at one hour', () => {
    expect(lockoutDurationMs(5)).toBe(60_000);
    expect(lockoutDurationMs(6)).toBe(5 * 60_000);
    expect(lockoutDurationMs(7)).toBe(15 * 60_000);
    expect(lockoutDurationMs(8)).toBe(60 * 60_000);
    expect(lockoutDurationMs(50)).toBe(60 * 60_000);
  });

  it('treats only future lock timestamps as locked', () => {
    const now = new Date('2026-12-13T12:00:00.000Z');
    expect(isLocked(new Date('2026-12-13T12:01:00.000Z'), now)).toBe(true);
    expect(isLocked(new Date('2026-12-13T11:59:00.000Z'), now)).toBe(false);
    expect(isLocked(null, now)).toBe(false);
    expect(isLocked(undefined, now)).toBe(false);
  });
});
