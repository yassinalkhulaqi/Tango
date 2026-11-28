import {
  LEADERBOARD_TTL_SECONDS,
  isoWeekKey,
  leaderboardKey,
  monthKey,
  periodWindowStart,
} from './leaderboard.keys';

describe('leaderboard keys and windows', () => {
  const saturday = new Date('2026-11-28T15:42:00.000Z');

  it('starts a weekly window on Monday UTC', () => {
    expect(periodWindowStart('weekly', saturday).toISOString()).toBe(
      '2026-11-23T00:00:00.000Z',
    );
  });

  it('starts a monthly window on the first of the month UTC', () => {
    expect(periodWindowStart('monthly', saturday).toISOString()).toBe(
      '2026-11-01T00:00:00.000Z',
    );
  });

  it('uses the epoch for lifetime windows', () => {
    expect(periodWindowStart('allTime', saturday).getTime()).toBe(0);
    expect(periodWindowStart('friends', saturday).getTime()).toBe(0);
  });

  it('builds stable, window-scoped Redis keys', () => {
    expect(leaderboardKey('weekly', undefined, saturday)).toBe(
      `lb:weekly:${isoWeekKey(saturday)}`,
    );
    expect(leaderboardKey('monthly', undefined, saturday)).toBe(
      `lb:monthly:${monthKey(saturday)}`,
    );
    expect(leaderboardKey('allTime')).toBe('lb:allTime');
    expect(leaderboardKey('friends', 'user-1')).toBe('lb:friends:user-1');
  });

  it('expires cached rankings so stale scores cannot persist', () => {
    expect(LEADERBOARD_TTL_SECONDS).toBeGreaterThan(0);
    expect(LEADERBOARD_TTL_SECONDS).toBeLessThanOrEqual(3600);
  });
});
