import * as bcrypt from 'bcryptjs';
import { UsersService } from './users.service';

async function buildService() {
  const passwordHash = await bcrypt.hash('CorrectPass123!', 4);
  const user = {
    id: 'user-1',
    email: 'dev@example.com',
    passwordHash,
    mfaSecret: 'v1:encrypted',
    displayName: 'Dev',
    avatarUrl: null,
    bio: null,
    locale: 'en',
    xp: 120,
    level: 2,
    streakCount: 3,
    longestStreak: 7,
    role: 'USER',
    createdAt: new Date('2026-01-01T00:00:00.000Z'),
    enrollments: [{ id: 'enrollment-1' }],
    xpTransactions: [{ id: 'xp-1', amount: 10 }],
    posts: [{ id: 'post-1', content: 'hello' }],
  };
  const prisma = {
    user: {
      findUnique: jest.fn().mockResolvedValue(user),
      delete: jest.fn().mockResolvedValue(user),
    },
  };
  const audit = { record: jest.fn().mockResolvedValue(undefined) };
  const storage = {
    save: jest.fn(),
    read: jest.fn().mockResolvedValue(null),
    delete: jest.fn().mockResolvedValue(undefined),
  };
  return {
    service: new UsersService(prisma as never, audit as never, storage as never),
    prisma,
    audit,
    storage,
    user,
  };
}

describe('UsersService account data', () => {
  it('exports the personal data without credential material', async () => {
    const { service, audit, user } = await buildService();

    const exported = await service.exportData('user-1');

    expect(exported).toMatchObject({
      id: user.id,
      email: user.email,
      xp: 120,
      enrollments: [{ id: 'enrollment-1' }],
      posts: [{ id: 'post-1' }],
    });
    expect(exported).not.toHaveProperty('passwordHash');
    expect(exported).not.toHaveProperty('mfaSecret');
    expect(JSON.stringify(exported)).not.toContain(user.passwordHash);
    expect(exported.exportedAt).toEqual(expect.any(String));
    expect(audit.record).toHaveBeenCalledWith(
      expect.objectContaining({ action: 'account.exported' }),
    );
  });

  it('deletes the account after confirming the password', async () => {
    const { service, prisma, audit } = await buildService();

    await expect(
      service.deleteAccount('user-1', { password: 'CorrectPass123!' }),
    ).resolves.toEqual({ deleted: true });
    expect(prisma.user.delete).toHaveBeenCalledWith({ where: { id: 'user-1' } });
    expect(audit.record).toHaveBeenCalledWith(
      expect.objectContaining({ action: 'account.deleted', actorId: null }),
    );
  });

  it('refuses to delete with a wrong password', async () => {
    const { service, prisma } = await buildService();

    await expect(
      service.deleteAccount('user-1', { password: 'wrong' }),
    ).rejects.toMatchObject({ code: 'INVALID_CREDENTIALS' });
    expect(prisma.user.delete).not.toHaveBeenCalled();
  });

  it('404s for a missing user', async () => {
    const { service, prisma } = await buildService();
    prisma.user.findUnique.mockResolvedValueOnce(null);

    await expect(
      service.exportData('missing'),
    ).rejects.toMatchObject({ code: 'USER_NOT_FOUND' });
  });
});
