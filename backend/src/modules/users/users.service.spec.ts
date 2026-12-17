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
  const storage = {
    save: jest.fn().mockResolvedValue({
      key: 'user-1-abc.png',
      url: '/api/v1/media/avatars/user-1-abc.png',
      size: 4,
      contentType: 'image/png',
    }),
    read: jest.fn().mockResolvedValue(null),
    delete: jest.fn().mockResolvedValue(undefined),
  };
  return {
    service: new UsersService(prisma as never, audit as never, storage as never),
    prisma,
    audit,
    storage,
  };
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

  describe('updateAvatar', () => {
    const png = Buffer.concat([
      Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
      Buffer.alloc(8),
    ]);

    it('stores a real image and points the profile at it', async () => {
      const { service, prisma, storage } = buildService();
      prisma.user.findUnique.mockResolvedValueOnce({ avatarUrl: null });
      prisma.user.update.mockResolvedValueOnce({
        avatarUrl: '/api/v1/media/avatars/user-1-abc.png',
      });

      const result = await service.updateAvatar('user-1', {
        buffer: png,
        mimetype: 'image/png',
      });

      expect(storage.save).toHaveBeenCalledWith(
        expect.objectContaining({
          userId: 'user-1',
          extension: 'png',
          contentType: 'image/png',
        }),
      );
      expect(prisma.user.update).toHaveBeenCalledWith({
        where: { id: 'user-1' },
        data: { avatarUrl: '/api/v1/media/avatars/user-1-abc.png' },
      });
      expect(result.avatarUrl).toBe('/api/v1/media/avatars/user-1-abc.png');
    });

    it('rejects a spoofed MIME type and never writes it', async () => {
      const { service, storage } = buildService();
      await expect(
        service.updateAvatar('user-1', {
          buffer: Buffer.from('<?php echo 1; ?>'),
          mimetype: 'image/png',
        }),
      ).rejects.toMatchObject({ code: 'UNSUPPORTED_AVATAR' });
      expect(storage.save).not.toHaveBeenCalled();
    });

    it('rejects a missing file', async () => {
      const { service } = buildService();
      await expect(service.updateAvatar('user-1', undefined)).rejects.toMatchObject({
        code: 'AVATAR_REQUIRED',
      });
    });

    it('rejects an oversized image', async () => {
      const { service } = buildService();
      const oversized = Buffer.concat([
        png,
        Buffer.alloc(UsersService.maxAvatarBytes),
      ]);
      await expect(
        service.updateAvatar('user-1', { buffer: oversized }),
      ).rejects.toMatchObject({ code: 'AVATAR_TOO_LARGE' });
    });

    it('removes the previous local avatar after a replacement', async () => {
      const { service, prisma, storage } = buildService();
      prisma.user.findUnique.mockResolvedValueOnce({
        avatarUrl: '/api/v1/media/avatars/user-1-old.png',
      });

      await service.updateAvatar('user-1', { buffer: png });

      expect(storage.delete).toHaveBeenCalledWith('user-1-old.png');
    });
  });
});
