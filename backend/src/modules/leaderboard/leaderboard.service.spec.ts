import { LeaderboardService } from './leaderboard.service';
import { LeaderboardQueryDto } from './dto/leaderboard.dto';
import {
  LEADERBOARD_SEED_LOCK_TTL_SECONDS,
  LEADERBOARD_TTL_SECONDS,
  leaderboardKey,
  periodWindowStart,
} from './leaderboard.keys';

function buildService() {
  const prisma = {
    xPTransaction: { groupBy: jest.fn().mockResolvedValue([]) },
    user: {
      findMany: jest.fn().mockResolvedValue([]),
      findUnique: jest.fn().mockResolvedValue({ xp: 0 }),
      count: jest.fn().mockResolvedValue(0),
    },
    friendship: { findMany: jest.fn().mockResolvedValue([]) },
  };
  const redis = {
    exists: jest.fn().mockResolvedValue(false),
    zadd: jest.fn().mockResolvedValue(undefined),
    zrevrange: jest.fn().mockResolvedValue([]),
    zscore: jest.fn().mockResolvedValue(null),
    zrank: jest.fn().mockResolvedValue(null),
    zincrby: jest.fn().mockResolvedValue(undefined),
    expire: jest.fn().mockResolvedValue(undefined),
    set: jest.fn().mockResolvedValue(undefined),
    get: jest.fn().mockResolvedValue(null),
    del: jest.fn().mockResolvedValue(undefined),
    acquireLock: jest.fn().mockResolvedValue('lock-token'),
    releaseLock: jest.fn().mockResolvedValue(undefined),
  };
  const service = new LeaderboardService(prisma as never, redis as never);
  return { service, prisma, redis };
}

describe('LeaderboardService', () => {
  it('ranks weekly by XP earned inside the UTC week and caches with a TTL', async () => {
    const { service, prisma, redis } = buildService();
    prisma.xPTransaction.groupBy.mockResolvedValue([
      { userId: 'u1', _sum: { amount: 120 } },
      { userId: 'u2', _sum: { amount: 80 } },
    ]);
    redis.zrevrange.mockResolvedValue(['u1', 'u2']);
    redis.zscore.mockImplementation(async (_key: string, id: string) =>
      id === 'u1' ? 120 : 80,
    );
    prisma.user.findMany.mockResolvedValue([
      {
        id: 'u1',
        displayName: 'Ada',
        avatarUrl: null,
        xp: 9000,
        level: 9,
        streakCount: 4,
      },
      {
        id: 'u2',
        displayName: 'Lin',
        avatarUrl: null,
        xp: 12000,
        level: 12,
        streakCount: 9,
      },
    ]);

    const result = await service.list(
      'u1',
      { period: 'weekly', limit: 20 } as LeaderboardQueryDto,
    );

    expect(prisma.xPTransaction.groupBy).toHaveBeenCalledWith(
      expect.objectContaining({
        where: expect.objectContaining({
          createdAt: { gte: periodWindowStart('weekly') },
        }),
      }),
    );
    expect(redis.zadd).toHaveBeenCalledWith(leaderboardKey('weekly'), [
      [120, 'u1'],
      [80, 'u2'],
    ]);
    expect(redis.expire).toHaveBeenCalledWith(
      leaderboardKey('weekly'),
      LEADERBOARD_TTL_SECONDS,
    );
    expect(result.data[0]).toMatchObject({ id: 'u1', xp: 120, rank: 1 });
    expect(result.data[1]).toMatchObject({ id: 'u2', xp: 80, rank: 2 });
    expect(result.meta.total).toBe(2);
  });

  it('ranks monthly by the month window, not lifetime XP', async () => {
    const { service, prisma } = buildService();
    await service.list('u1', { period: 'monthly' } as LeaderboardQueryDto);
    expect(prisma.xPTransaction.groupBy).toHaveBeenCalledWith(
      expect.objectContaining({
        where: expect.objectContaining({
          createdAt: { gte: periodWindowStart('monthly') },
        }),
      }),
    );
  });

  it('increments cached global boards after an XP award', async () => {
    const { service, redis } = buildService();
    redis.exists.mockResolvedValue(true);

    await service.applyXp('u1', 50);

    expect(redis.zincrby).toHaveBeenCalledTimes(3);
    expect(redis.zincrby).toHaveBeenCalledWith(leaderboardKey('allTime'), 50, 'u1');
    expect(redis.zincrby).toHaveBeenCalledWith(leaderboardKey('weekly'), 50, 'u1');
    expect(redis.expire).toHaveBeenCalledTimes(3);
  });

  it('does not create a partial cache for a cold board', async () => {
    const { service, redis } = buildService();
    redis.exists.mockResolvedValue(false);

    await service.applyXp('u1', 50);

    expect(redis.zincrby).not.toHaveBeenCalled();
  });

  it('drops friend boards for both sides of a friendship on XP award', async () => {
    const { service, prisma, redis } = buildService();
    prisma.friendship.findMany.mockResolvedValue([
      { userId: 'u1', friendId: 'u2' },
    ]);

    await service.applyXp('u1', 25);

    expect(redis.del).toHaveBeenCalledWith(leaderboardKey('friends', 'u1'));
    expect(redis.del).toHaveBeenCalledWith(leaderboardKey('friends', 'u2'));
  });

  it('rebuilds a friend board and stores its count with a TTL', async () => {
    const { service, prisma, redis } = buildService();
    prisma.friendship.findMany.mockResolvedValue([
      { userId: 'u1', friendId: 'u2' },
    ]);
    prisma.user.findMany.mockResolvedValue([
      { id: 'u1', xp: 300 },
      { id: 'u2', xp: 200 },
    ]);

    await service.syncFriendLeaderboards('u1');

    expect(redis.del).toHaveBeenCalledWith(leaderboardKey('friends', 'u1'));
    expect(redis.zadd).toHaveBeenCalledWith(leaderboardKey('friends', 'u1'), [
      [300, 'u1'],
      [200, 'u2'],
    ]);
    expect(redis.set).toHaveBeenCalledWith(
      `count:${leaderboardKey('friends', 'u1')}`,
      '2',
      LEADERBOARD_TTL_SECONDS,
    );
  });

  it('includes reverse-direction friendships in the friend scope', async () => {
    const { service, prisma } = buildService();
    // Only a reverse edge exists: u2 -> u1. u1's friend board must still
    // contain u2 alongside u1.
    prisma.friendship.findMany.mockResolvedValue([
      { userId: 'u2', friendId: 'u1' },
    ]);
    prisma.user.findMany.mockResolvedValue([
      { id: 'u1', xp: 10 },
      { id: 'u2', xp: 20 },
    ]);

    await service.list('u1', { period: 'friends' } as LeaderboardQueryDto);

    expect(prisma.friendship.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: { OR: [{ userId: 'u1' }, { friendId: 'u1' }] },
      }),
    );
    expect(prisma.user.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: { id: { in: ['u1', 'u2'] } },
      }),
    );
  });

  it('elects a single seeder and releases the lock afterwards', async () => {
    const { service, redis } = buildService();

    await service.list('u1', { period: 'weekly' } as LeaderboardQueryDto);

    expect(redis.acquireLock).toHaveBeenCalledWith(
      `lock:${leaderboardKey('weekly')}`,
      LEADERBOARD_SEED_LOCK_TTL_SECONDS,
    );
    expect(redis.releaseLock).toHaveBeenCalledWith(
      `lock:${leaderboardKey('weekly')}`,
      'lock-token',
    );
  });

  it('waits for the winning seeder instead of seeding twice', async () => {
    const { service, prisma, redis } = buildService();
    redis.acquireLock.mockResolvedValue(false);
    // Cold on first probe, present by the time the poll re-checks.
    redis.exists
      .mockResolvedValueOnce(false)
      .mockResolvedValueOnce(true)
      .mockResolvedValue(true);
    redis.get.mockResolvedValue('2');
    redis.zrevrange.mockResolvedValue(['u1', 'u2']);
    redis.zscore.mockResolvedValue(10);
    prisma.user.findMany.mockResolvedValue([
      { id: 'u1', displayName: 'Ada', avatarUrl: null, xp: 10, level: 1, streakCount: 0 },
      { id: 'u2', displayName: 'Lin', avatarUrl: null, xp: 10, level: 1, streakCount: 0 },
    ]);

    const result = await service.list(
      'u1',
      { period: 'allTime' } as LeaderboardQueryDto,
    );

    expect(redis.zadd).not.toHaveBeenCalled();
    expect(prisma.xPTransaction.groupBy).not.toHaveBeenCalled();
    expect(result.meta.total).toBe(2);
  });

  it('computes a rank from stored scores when the cache is cold', async () => {
    const { service, prisma, redis } = buildService();
    prisma.xPTransaction.groupBy.mockResolvedValue([
      { userId: 'u1', _sum: { amount: 100 } },
      { userId: 'u2', _sum: { amount: 250 } },
    ]);
    redis.zscore.mockResolvedValue(null);
    prisma.user.findUnique.mockResolvedValue({ xp: 100 });

    const result = await service.myRank('u1', 'weekly');
    expect(result).toEqual({ rank: 2, xp: 100, period: 'weekly' });
  });
});
