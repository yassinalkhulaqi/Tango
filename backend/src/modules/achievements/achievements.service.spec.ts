import { BadgeCriteriaType, NotificationType, XPReason } from '@prisma/client';
import { AchievementsService } from './achievements.service';

const badge = {
  id: 'badge-1',
  code: 'FIRST_STEP',
  name: 'First Step',
  description: 'Complete a lesson',
  criteriaType: BadgeCriteriaType.XP_THRESHOLD,
  criteriaValue: 100,
  xpReward: 25,
  rarity: 'COMMON',
};

function buildService(overrides: Record<string, unknown> = {}) {
  const prisma = {
    badge: {
      findMany: jest.fn().mockResolvedValue([badge]),
    },
    userBadge: {
      findMany: jest.fn().mockResolvedValue([]),
      create: jest.fn().mockResolvedValue({}),
    },
    user: {
      findUnique: jest.fn().mockResolvedValue({ xp: 150, longestStreak: 4 }),
    },
    lessonProgress: { count: jest.fn().mockResolvedValue(0) },
    quizAttempt: { count: jest.fn().mockResolvedValue(0) },
    enrollment: { count: jest.fn().mockResolvedValue(0) },
    friendship: { count: jest.fn().mockResolvedValue(0) },
    socialPost: { count: jest.fn().mockResolvedValue(0) },
    notification: { create: jest.fn().mockResolvedValue({}) },
    ...overrides,
  };
  const xp = { award: jest.fn().mockResolvedValue({ xp: 175, level: 2 }) };
  const notifications = { create: jest.fn().mockResolvedValue({}) };
  return {
    service: new AchievementsService(prisma as never, xp as never, notifications as never),
    prisma,
    xp,
    notifications,
  };
}

describe('AchievementsService', () => {
  it('lists badges by rarity and code with pagination', async () => {
    const { service, prisma } = buildService();
    const result = await service.listBadges({ limit: 10 });

    expect(prisma.badge.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        orderBy: [{ rarity: 'asc' }, { code: 'asc' }],
      }),
    );
    expect(result.data).toHaveLength(1);
    expect(result.meta.hasMore).toBe(false);
  });

  it('scopes unlocked badges to the requesting user', async () => {
    const { service, prisma } = buildService();
    await service.myBadges('user-1', { limit: 10, cursor: 'ub-1' });

    expect(prisma.userBadge.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: { userId: 'user-1' },
        cursor: { id: 'ub-1' },
        skip: 1,
        orderBy: [{ unlockedAt: 'desc' }, { id: 'asc' }],
      }),
    );
  });

  it('throws when evaluating a missing user', async () => {
    const { service, prisma } = buildService();
    prisma.user.findUnique.mockResolvedValueOnce(null);
    await expect(service.evaluate('missing')).rejects.toMatchObject({
      code: 'USER_NOT_FOUND',
    });
  });

  it('unlocks a qualifying badge once with XP and a notification', async () => {
    const { service, prisma, xp, notifications } = buildService();
    const result = await service.evaluate('user-1');

    expect(result).toEqual({ evaluated: 1, unlocked: [badge] });
    expect(prisma.userBadge.create).toHaveBeenCalledWith({
      data: { userId: 'user-1', badgeId: 'badge-1' },
    });
    expect(xp.award).toHaveBeenCalledWith(
      'user-1',
      25,
      XPReason.BADGE_UNLOCK,
      'badge-1',
      'Badge unlocked: First Step',
    );
    expect(notifications.create).toHaveBeenCalledWith(
      'user-1',
      NotificationType.ACHIEVEMENT_UNLOCKED,
      'Badge unlocked: First Step',
      expect.any(String),
      { badgeId: 'badge-1', code: 'FIRST_STEP' },
    );
  });

  it('skips badges already unlocked by the user', async () => {
    const { service, prisma, xp } = buildService();
    prisma.userBadge.findMany.mockResolvedValueOnce([{ badgeId: 'badge-1' }]);

    const result = await service.evaluate('user-1');
    expect(result.unlocked).toHaveLength(0);
    expect(prisma.userBadge.create).not.toHaveBeenCalled();
    expect(xp.award).not.toHaveBeenCalled();
  });

  it('does not unlock a badge whose XP threshold is not met', async () => {
    const { service, prisma } = buildService();
    prisma.user.findUnique.mockResolvedValueOnce({ xp: 40, longestStreak: 1 });

    const result = await service.evaluate('user-1');
    expect(result.unlocked).toHaveLength(0);
    expect(prisma.userBadge.create).not.toHaveBeenCalled();
  });

  it('evaluates lesson, quiz, course, friend and post criteria', async () => {
    const cases: Array<[BadgeCriteriaType, string, number]> = [
      [BadgeCriteriaType.LESSON_COUNT, 'lessonProgress', 3],
      [BadgeCriteriaType.QUIZ_COUNT, 'quizAttempt', 1],
      [BadgeCriteriaType.COURSE_COUNT, 'enrollment', 1],
      [BadgeCriteriaType.FRIEND_COUNT, 'friendship', 1],
      [BadgeCriteriaType.POST_COUNT, 'socialPost', 1],
    ];

    for (const [criteriaType, store, value] of cases) {
      const { service, prisma } = buildService({
        badge: {
          findMany: jest.fn().mockResolvedValue([
            { ...badge, criteriaType, criteriaValue: value },
          ]),
        },
      });
      (prisma as unknown as Record<string, { count: jest.Mock }>)[
        store
      ].count.mockResolvedValue(value);

      const result = await service.evaluate('user-1');
      expect(result.unlocked).toHaveLength(1);
    }
  });
});
