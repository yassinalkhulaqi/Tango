import { deliveryDecision, inQuietHours } from './notification-delivery';
import { NotificationType } from '@prisma/client';

describe('notification delivery', () => {
  const at = (iso: string) => new Date(iso);

  describe('inQuietHours', () => {
    it('is false without a configured window', () => {
      expect(inQuietHours(null, at('2026-12-17T22:00:00Z'))).toBe(false);
      expect(
        inQuietHours({ start: null, end: 7, timezone: 'UTC' }, at('2026-12-17T22:00:00Z')),
      ).toBe(false);
    });

    it('matches a same-day window', () => {
      const quiet = { start: 9, end: 17, timezone: 'UTC' };
      expect(inQuietHours(quiet, at('2026-12-17T08:59:00Z'))).toBe(false);
      expect(inQuietHours(quiet, at('2026-12-17T09:00:00Z'))).toBe(true);
      expect(inQuietHours(quiet, at('2026-12-17T16:59:00Z'))).toBe(true);
      expect(inQuietHours(quiet, at('2026-12-17T17:00:00Z'))).toBe(false);
    });

    it('matches a window that wraps midnight', () => {
      const quiet = { start: 22, end: 7, timezone: 'UTC' };
      expect(inQuietHours(quiet, at('2026-12-17T23:30:00Z'))).toBe(true);
      expect(inQuietHours(quiet, at('2026-12-17T03:00:00Z'))).toBe(true);
      expect(inQuietHours(quiet, at('2026-12-17T12:00:00Z'))).toBe(false);
    });

    it('respects the user timezone', () => {
      const quiet = { start: 22, end: 7, timezone: 'Asia/Tokyo' };
      // 14:00 UTC = 23:00 in Tokyo.
      expect(inQuietHours(quiet, at('2026-12-17T14:00:00Z'))).toBe(true);
      // 02:00 UTC = 11:00 in Tokyo.
      expect(inQuietHours(quiet, at('2026-12-17T02:00:00Z'))).toBe(false);
    });

    it('falls back to UTC for an invalid timezone', () => {
      const quiet = { start: 22, end: 7, timezone: 'Not/AZone' };
      expect(inQuietHours(quiet, at('2026-12-17T23:00:00Z'))).toBe(true);
    });

    it('treats an equal start and end as disabled', () => {
      expect(
        inQuietHours({ start: 8, end: 8, timezone: 'UTC' }, at('2026-12-17T08:00:00Z')),
      ).toBe(false);
    });
  });

  describe('deliveryDecision', () => {
    const matrix = [
      { inApp: true, push: true, quiet: false, expectInApp: true, expectPush: true },
      { inApp: true, push: true, quiet: true, expectInApp: true, expectPush: false },
      { inApp: false, push: true, quiet: false, expectInApp: false, expectPush: true },
      { inApp: false, push: false, quiet: true, expectInApp: false, expectPush: false },
    ];

    for (const row of matrix) {
      it(`inApp=${row.inApp} push=${row.push} quiet=${row.quiet}`, () => {
        const decision = deliveryDecision({
          type: NotificationType.POST_LIKE,
          inApp: row.inApp,
          push: row.push,
          quietHours: row.quiet ? { start: 0, end: 24, timezone: 'UTC' } : null,
          now: at('2026-12-17T12:00:00Z'),
        });
        expect(decision.inApp).toBe(row.expectInApp);
        expect(decision.push).toBe(row.expectPush);
      });
    }

    it('always delivers critical notifications', () => {
      const decision = deliveryDecision({
        type: NotificationType.SYSTEM,
        inApp: false,
        push: false,
        quietHours: { start: 0, end: 24, timezone: 'UTC' },
        now: at('2026-12-17T12:00:00Z'),
      });
      expect(decision).toMatchObject({ inApp: true, push: true, quiet: true });
    });
  });
});
