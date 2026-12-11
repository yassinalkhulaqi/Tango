export type LeaderboardPeriod = 'weekly' | 'monthly' | 'allTime' | 'friends';

export const LEADERBOARD_PERIODS: LeaderboardPeriod[] = [
  'weekly',
  'monthly',
  'allTime',
  'friends',
];

export function isoWeekKey(date: Date = new Date()): string {
  const day = new Date(
    Date.UTC(date.getUTCFullYear(), date.getUTCMonth(), date.getUTCDate()),
  );
  const weekDay = day.getUTCDay() || 7;
  day.setUTCDate(day.getUTCDate() + 4 - weekDay);
  const yearStart = new Date(Date.UTC(day.getUTCFullYear(), 0, 1));
  const week = Math.ceil(
    ((day.getTime() - yearStart.getTime()) / 86_400_000 + 1) / 7,
  );
  return `${day.getUTCFullYear()}-W${String(week).padStart(2, '0')}`;
}

export function monthKey(date: Date = new Date()): string {
  return `${date.getUTCFullYear()}-${String(date.getUTCMonth() + 1).padStart(2, '0')}`;
}

/** Cached leaderboards are derived data: a short TTL bounds staleness even if
 * an XP mutation is missed, and keeps memory bounded as window keys roll over. */
export const LEADERBOARD_TTL_SECONDS = 300;

/** Seeding lock: brief arguments bounding the wait when another request is
 * already rebuilding the same board (cache-stampede protection). */
export const LEADERBOARD_SEED_LOCK_TTL_SECONDS = 10;
export const LEADERBOARD_SEED_POLL_ATTEMPTS = 20;
export const LEADERBOARD_SEED_POLL_DELAY_MS = 25;

/** Start (UTC) of the window whose XP counts toward a period. */
export function periodWindowStart(
  period: LeaderboardPeriod,
  now: Date = new Date(),
): Date {
  if (period === 'weekly') {
    const day = new Date(
      Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate()),
    );
    const weekDay = day.getUTCDay() || 7;
    day.setUTCDate(day.getUTCDate() - weekDay + 1);
    return day;
  }
  if (period === 'monthly') {
    return new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), 1));
  }
  return new Date(0);
}

export function leaderboardKey(
  period: LeaderboardPeriod,
  userId?: string,
  now: Date = new Date(),
): string {
  switch (period) {
    case 'weekly':
      return `lb:weekly:${isoWeekKey(now)}`;
    case 'monthly':
      return `lb:monthly:${monthKey(now)}`;
    case 'friends':
      return `lb:friends:${userId ?? 'global'}`;
    default:
      return 'lb:allTime';
  }
}
