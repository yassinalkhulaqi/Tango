import { Injectable } from '@nestjs/common';
import { paginateOffset, Paginated } from '../../common/pagination';
import { PrismaService } from '../../prisma/prisma.service';
import { RedisService } from '../../redis/redis.service';
import { LeaderboardQueryDto } from './dto/leaderboard.dto';
import {
  LeaderboardPeriod,
  LEADERBOARD_SEED_LOCK_TTL_SECONDS,
  LEADERBOARD_SEED_POLL_ATTEMPTS,
  LEADERBOARD_SEED_POLL_DELAY_MS,
  LEADERBOARD_TTL_SECONDS,
  leaderboardKey,
  periodWindowStart,
} from './leaderboard.keys';

export interface LeaderboardEntry {
  id: string;
  displayName: string;
  avatarUrl: string | null;
  xp: number;
  level: number;
  streakCount: number;
  rank: number;
}

const USER_SELECT = {
  id: true,
  displayName: true,
  avatarUrl: true,
  xp: true,
  level: true,
  streakCount: true,
} as const;

type PeriodKey = Exclude<LeaderboardPeriod, 'friends'>;

@Injectable()
export class LeaderboardService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly redis: RedisService,
  ) {}

  async list(
    userId: string,
    query: LeaderboardQueryDto,
  ): Promise<Paginated<LeaderboardEntry>> {
    const limit = query.limit ?? 20;
    const period = query.period ?? 'allTime';
    const offset = this.offset(query.cursor);
    const scope = await this.scopeIds(userId, period);
    const key = leaderboardKey(period, userId);

    const seededTotal = await this.seedIfMissing(key, period, scope);
    const ids = await this.safeIds(key, offset, limit);

    if (ids.length > 0) {
      const users = await this.prisma.user.findMany({
        where: { id: { in: ids } },
        select: USER_SELECT,
      });
      const byId = new Map(users.map((user) => [user.id, user]));
      const data = await Promise.all(
        ids.map(async (id, index) => {
          const user = byId.get(id);
          if (!user) return null;
          const score = await this.redis.zscore(key, id).catch(() => null);
          return {
            ...user,
            xp: score ?? user.xp,
            rank: offset + index + 1,
          };
        }),
      );
      const total = await this.totalFor(
        key,
        seededTotal,
        scope,
        period,
      );
      return paginateOffset(
        data.filter((entry): entry is LeaderboardEntry => entry !== null),
        limit,
        offset,
        total,
      );
    }

    const total = await this.totalFor(key, seededTotal, scope, period);
    const users = await this.prisma.user.findMany({
      where: scope ? { id: { in: scope } } : {},
      orderBy: [{ xp: 'desc' }, { id: 'asc' }],
      skip: offset,
      take: limit,
      select: USER_SELECT,
    });
    const data = users.map((user, index) => ({
      ...user,
      rank: offset + index + 1,
    }));
    return paginateOffset(data, limit, offset, total);
  }

  async myRank(
    userId: string,
    period: LeaderboardPeriod,
  ): Promise<{ rank: number | null; xp: number; period: LeaderboardPeriod }> {
    const key = leaderboardKey(period, userId);
    const scope = await this.scopeIds(userId, period);
    await this.seedIfMissing(key, period, scope);

    const cachedRank = await this.redis.zrank(key, userId).catch(() => null);
    const cachedScore = await this.redis.zscore(key, userId).catch(() => null);
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: { xp: true },
    });
    const xp = cachedScore ?? user?.xp ?? 0;

    if (cachedRank !== null) {
      return { rank: cachedRank + 1, xp, period };
    }

    const scores = await this.scoresFor(period, scope);
    const ranked = [...scores.entries()].sort(
      (left, right) => right[1] - left[1] || left[0].localeCompare(right[0]),
    );
    const rank = ranked.findIndex(([id]) => id === userId);
    return { rank: rank >= 0 ? rank + 1 : null, xp, period };
  }

  /** Called after an XP award. Keeps hot caches current and drops friend caches,
   * which are cheap to rebuild and would otherwise show a stale rank. */
  async applyXp(userId: string, amount: number): Promise<void> {
    for (const period of ['allTime', 'weekly', 'monthly'] as PeriodKey[]) {
      const key = leaderboardKey(period);
      const cached = await this.redis.exists(key).catch(() => false);
      if (cached) {
        await this.redis.zincrby(key, amount, userId).catch(() => undefined);
        await this.redis.expire(key, LEADERBOARD_TTL_SECONDS).catch(() => undefined);
      }
    }

    const relations = await this.prisma.friendship
      .findMany({
        where: { OR: [{ userId }, { friendId: userId }] },
        select: { userId: true, friendId: true },
      })
      .catch(() => []);
    const affected = new Set<string>([userId]);
    for (const relation of relations) {
      affected.add(relation.userId);
      affected.add(relation.friendId);
    }
    for (const id of affected) {
      const key = leaderboardKey('friends', id);
      await this.redis.del(key).catch(() => undefined);
      await this.redis.del(`count:${key}`).catch(() => undefined);
    }
  }

  async syncFriendLeaderboards(userId: string): Promise<void> {
    const scope = await this.scopeIds(userId, 'friends');
    const users = await this.prisma.user.findMany({
      where: { id: { in: scope ?? [] } },
      select: { id: true, xp: true },
    });
    const key = leaderboardKey('friends', userId);
    await this.redis.del(key).catch(() => undefined);
    await this.redis
      .zadd(
        key,
        users.map((user) => [user.xp, user.id] as [number, string]),
      )
      .catch(() => undefined);
    await this.redis.set(
      `count:${key}`,
      String(users.length),
      LEADERBOARD_TTL_SECONDS,
    ).catch(() => undefined);
  }

  /** Seeds a missing/expired cache and returns the number of ranked players.
   *
   * A short-lived Redis lock elects one seeder per board: concurrent cold
   * reads wait briefly for the winner's board instead of each running the
   * aggregation and racing to write the same sorted set. */
  private async seedIfMissing(
    key: string,
    period: LeaderboardPeriod,
    scope: string[] | null,
  ): Promise<number | null> {
    const cached = await this.cachedTotal(key);
    if (cached !== null) return cached;

    const lockToken = await this.redis
      .acquireLock(`lock:${key}`, LEADERBOARD_SEED_LOCK_TTL_SECONDS)
      .catch(() => null);

    if (lockToken === false) {
      // Another request is seeding: poll briefly, then fall through and
      // seed ourselves if the lock holder failed to produce a board.
      for (let attempt = 0; attempt < LEADERBOARD_SEED_POLL_ATTEMPTS; attempt++) {
        const total = await this.cachedTotal(key);
        if (total !== null) return total;
        await new Promise((resolve) =>
          setTimeout(resolve, LEADERBOARD_SEED_POLL_DELAY_MS),
        );
      }
    }

    try {
      const scores = await this.scoresFor(period, scope);
      const members = [...scores.entries()].map(
        ([id, xp]) => [xp, id] as [number, string],
      );
      // Rebuild authoritatively: clear any partial/stale board first.
      await this.redis.del(key).catch(() => undefined);
      await this.redis.zadd(key, members).catch(() => undefined);
      await this.redis.expire(key, LEADERBOARD_TTL_SECONDS).catch(() => undefined);
      await this.redis
        .set(`count:${key}`, String(members.length), LEADERBOARD_TTL_SECONDS)
        .catch(() => undefined);
      return members.length;
    } finally {
      if (typeof lockToken === 'string') {
        await this.redis.releaseLock(`lock:${key}`, lockToken).catch(() => undefined);
      }
    }
  }

  private async cachedTotal(key: string): Promise<number | null> {
    const exists = await this.redis.exists(key).catch(() => false);
    if (!exists) return null;
    const stored = await this.redis.get(`count:${key}`).catch(() => null);
    const total = stored === null ? null : Number(stored);
    return total !== null && Number.isFinite(total) ? total : null;
  }

  /** Authoritative scores. Weekly/monthly use XP earned inside the UTC window,
   * not the lifetime XP stored on the user row. */
  private async scoresFor(
    period: LeaderboardPeriod,
    scope: string[] | null,
  ): Promise<Map<string, number>> {
    if (period === 'weekly' || period === 'monthly') {
      const grouped = await this.prisma.xPTransaction.groupBy({
        by: ['userId'],
        where: {
          createdAt: { gte: periodWindowStart(period) },
          ...(scope ? { userId: { in: scope } } : {}),
        },
        _sum: { amount: true },
      });
      return new Map(
        grouped.map((row) => [row.userId, row._sum.amount ?? 0]),
      );
    }

    const users = await this.prisma.user.findMany({
      where: scope ? { id: { in: scope } } : {},
      select: { id: true, xp: true },
    });
    return new Map(users.map((user) => [user.id, user.xp]));
  }

  private async totalFor(
    key: string,
    seededTotal: number | null,
    scope: string[] | null,
    period: LeaderboardPeriod,
  ): Promise<number> {
    if (seededTotal !== null) return seededTotal;
    if (period === 'weekly' || period === 'monthly') {
      return (await this.scoresFor(period, scope)).size;
    }
    return scope ? scope.length : this.prisma.user.count();
  }

  private async safeIds(
    key: string,
    offset: number,
    limit: number,
  ): Promise<string[]> {
    try {
      return await this.redis.zrevrange(key, offset, offset + limit - 1);
    } catch {
      return [];
    }
  }

  private async scopeIds(
    userId: string,
    period: LeaderboardPeriod,
  ): Promise<string[] | null> {
    if (period !== 'friends') return null;
    // Friendship rows are directional at rest but mutual in the product:
    // include edges stored in either direction so a reverse-only friendship
    // still appears on both users' friend boards.
    const relations = await this.prisma.friendship.findMany({
      where: { OR: [{ userId }, { friendId: userId }] },
      select: { userId: true, friendId: true },
    });
    const scope = new Set<string>([userId]);
    for (const relation of relations) {
      scope.add(relation.userId === userId ? relation.friendId : relation.userId);
    }
    return [...scope];
  }

  private offset(cursor?: string): number {
    if (!cursor) return 0;
    const value = Number(cursor);
    return Number.isInteger(value) && value >= 0 ? value : 0;
  }
}
