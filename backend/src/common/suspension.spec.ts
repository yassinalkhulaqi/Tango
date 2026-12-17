import { isSuspended } from '../../common/suspension';

describe('isSuspended', () => {
  const now = new Date('2026-12-17T12:00:00.000Z');

  it('treats a never-suspended account as active', () => {
    expect(isSuspended({}, now)).toBe(false);
    expect(isSuspended({ suspendedAt: null, suspendedUntil: null }, now)).toBe(false);
  });

  it('keeps an indefinite suspension active', () => {
    expect(isSuspended({ suspendedAt: new Date('2026-12-01T00:00:00Z') }, now)).toBe(true);
  });

  it('honours the end date of a temporary suspension', () => {
    expect(
      isSuspended(
        {
          suspendedAt: new Date('2026-12-16T00:00:00Z'),
          suspendedUntil: new Date('2026-12-18T00:00:00Z'),
        },
        now,
      ),
    ).toBe(true);
    expect(
      isSuspended(
        {
          suspendedAt: new Date('2026-12-10T00:00:00Z'),
          suspendedUntil: new Date('2026-12-11T00:00:00Z'),
        },
        now,
      ),
    ).toBe(false);
  });
});
