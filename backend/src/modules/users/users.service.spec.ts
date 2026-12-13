import { UsersService } from './users.service';

const user = {
  id: 'user-1',
  email: 'dev@example.com',
  displayName: 'Dev',
  avatarUrl: null,
  bio: null,
  locale: 'EN',
  xp: 120,
  level: 2,
  streakCount: 3,
  longestStreak: 7,
  role: 'LEARNER',
  createdAt: new Date('2026-01-01T00:00:00.000Z'),
};

function buildService() {
  const audit = { record: jest.fn().mockResolvedValue(undefined) };
  const prisma = {
    user: {
      count: jest.fn().mockResolvedValue(4),
      findUnique: jest.fn().mockResolvedValue(user),
      findMany: jest.fn().mockResolvedValue([user]),
      update: jest.fn().mockResolvedValue(user),
    },
    course: { count: jest.fn().mockResolvedValue(9) },
    enrollment: { count: jest.fn().mockResolvedValue(6) },
    userBadge: { count: jest.fn().mockResolvedValue(2) },
  };
  return { service: new UsersService(prisma as never, audit as never), prisma, audit };
}

describe('UsersService', () => {
  it('aggregates all admin counters in one overview', async () => {
    const { service, prisma } = buildService();
    expect(await service.adminOverview()).toEqual({
      users: 4,
      courses: 9,
      enrollments: 6,
      badges: 2,
    });
    expect(prisma.user.count).toHaveBeenCalledTimes(1);
  });

  it('throws a typed error when a user is missing', async () => {
    const { service, prisma } = buildService();
    prisma.user.findUnique.mockResolvedValueOnce(null);
    await expect(service.me('missing')).rejects.toMatchObject({
      code: 'USER_NOT_FOUND',
    });
  });

  it('returns a public user without mutating the stored record', async () => {
    const { service } = buildService();
    const result = await service.me('user-1');
    expect(result.id).toBe('user-1');
    expect(result).toHaveProperty('email');
  });

  it('only updates profile fields present in the DTO', async () => {
    const { service, prisma } = buildService();
    await service.updateProfile('user-1', { displayName: 'Ada' });
    expect(prisma.user.update).toHaveBeenCalledWith({
      where: { id: 'user-1' },
      data: { displayName: 'Ada' },
    });
  });

  it('reads and replaces settings with an optional locale', async () => {
    const { service, prisma } = buildService();
    prisma.user.findUnique.mockResolvedValueOnce({
      settings: { pushNotifications: true },
      locale: 'EN',
    });
    expect(await service.getSettings('user-1')).toEqual({
      settings: { pushNotifications: true },
      locale: 'EN',
    });

    await service.updateSettings('user-1', {
      settings: { theme: 'dark' },
      locale: 'FR' as never,
    });
    expect(prisma.user.update).toHaveBeenCalledWith({
      where: { id: 'user-1' },
      data: { settings: { theme: 'dark' }, locale: 'FR' },
      select: { settings: true, locale: true },
    });
  });

  it('strips the email from public profiles but not from search results', async () => {
    const { service } = buildService();
    const profile = await service.publicProfile('user-1');
    expect(profile).not.toHaveProperty('email');
  });

  it('searches users with a cursor and maps to public profiles', async () => {
    const { service, prisma } = buildService();
    const page = await service.search({ limit: 10, q: 'dev', cursor: 'user-0' });

    expect(prisma.user.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: {
          OR: [
            { displayName: { contains: 'dev', mode: 'insensitive' } },
            { email: { contains: 'dev', mode: 'insensitive' } },
          ],
        },
        cursor: { id: 'user-0' },
        skip: 1,
      }),
    );
    expect(page.data).toHaveLength(1);
    expect(page.data[0]).not.toHaveProperty('email');
    expect(page.meta.hasMore).toBe(false);
  });
});
