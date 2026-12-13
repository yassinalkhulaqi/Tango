import * as bcrypt from 'bcryptjs';
import { AuthService } from './auth.service';

const configValues: Record<string, string> = {
  JWT_ACCESS_SECRET: 'test-access-secret',
  JWT_REFRESH_SECRET: 'test-refresh-secret',
  JWT_ACCESS_TTL: '15m',
  JWT_REFRESH_TTL: '7d',
  BCRYPT_ROUNDS: '4',
};

async function buildService() {
  const user = {
    id: 'user-1',
    email: 'learner@codebro.app',
    passwordHash: await bcrypt.hash('CorrectPass123!', 4),
    displayName: 'Learner',
    avatarUrl: null,
    bio: null,
    locale: 'en',
    xp: 0,
    level: 1,
    streakCount: 0,
    longestStreak: 0,
    role: 'USER',
    failedLoginAttempts: 0,
    lockedUntil: null,
    mfaEnabled: false,
    mfaSecret: null,
    createdAt: new Date('2026-01-01T00:00:00.000Z'),
  };
  const sessions = [
    {
      id: 'session-current',
      jti: 'jti-current',
      userAgent: 'Mozilla/5.0 (X11; Linux x86_64) Chrome/120',
      lastUsedAt: new Date('2026-12-13T10:00:00.000Z'),
      createdAt: new Date('2026-12-12T10:00:00.000Z'),
      expiresAt: new Date('2026-12-19T10:00:00.000Z'),
    },
    {
      id: 'session-other',
      jti: 'jti-other',
      userAgent: 'okhttp/4.12.0 Android',
      lastUsedAt: new Date('2026-12-13T09:00:00.000Z'),
      createdAt: new Date('2026-12-11T10:00:00.000Z'),
      expiresAt: new Date('2026-12-18T10:00:00.000Z'),
    },
  ];
  const prisma = {
    user: {
      findUnique: jest.fn().mockResolvedValue(user),
      create: jest.fn().mockResolvedValue(user),
      update: jest.fn().mockResolvedValue(user),
    },
    refreshToken: {
      create: jest.fn().mockResolvedValue({ id: 'rt-1' }),
      findMany: jest.fn().mockResolvedValue(sessions),
      findFirst: jest.fn(),
      update: jest.fn().mockResolvedValue({}),
      updateMany: jest.fn().mockResolvedValue({ count: 1 }),
    },
    $transaction: jest.fn(async (ops: Promise<unknown>[]) => Promise.all(ops)),
  };
  const jwt = {
    signAsync: jest.fn().mockResolvedValue('signed.token'),
    verifyAsync: jest.fn(),
  };
  const config = { get: jest.fn((key: string) => configValues[key]) };
  const audit = { record: jest.fn().mockResolvedValue(undefined) };
  const mfa = { verify: jest.fn().mockResolvedValue('totp') };
  const service = new AuthService(
    prisma as never,
    jwt as never,
    config as never,
    audit as never,
    mfa as never,
  );
  return { service, prisma, jwt, audit, user };
}

describe('AuthService session management', () => {
  it('lists active sessions and marks the current one', async () => {
    const { service, prisma } = await buildService();

    const sessions = await service.listSessions('user-1', 'jti-current');

    expect(prisma.refreshToken.findMany).toHaveBeenCalledWith({
      where: {
        userId: 'user-1',
        revokedAt: null,
        expiresAt: { gt: expect.any(Date) },
      },
      orderBy: [{ lastUsedAt: 'desc' }, { createdAt: 'desc' }],
    });
    expect(sessions).toHaveLength(2);
    expect(sessions[0]).toMatchObject({ id: 'session-current', current: true });
    expect(sessions[1]).toMatchObject({ id: 'session-other', current: false });
  });

  it('revokes a remote session and audits it', async () => {
    const { service, prisma, audit } = await buildService();
    prisma.refreshToken.findFirst.mockResolvedValue({
      id: 'session-other',
      jti: 'jti-other',
    });

    await expect(
      service.revokeSession('user-1', 'session-other', 'jti-current'),
    ).resolves.toEqual({ revoked: true });
    expect(prisma.refreshToken.update).toHaveBeenCalledWith({
      where: { id: 'session-other' },
      data: { revokedAt: expect.any(Date) },
    });
    expect(audit.record).toHaveBeenCalledWith(
      expect.objectContaining({ action: 'auth.session_revoked' }),
    );
  });

  it('refuses to revoke the current session', async () => {
    const { service, prisma } = await buildService();
    prisma.refreshToken.findFirst.mockResolvedValue({
      id: 'session-current',
      jti: 'jti-current',
    });

    await expect(
      service.revokeSession('user-1', 'session-current', 'jti-current'),
    ).rejects.toMatchObject({ code: 'SESSION_CURRENT' });
  });

  it('404s for a session that belongs to someone else', async () => {
    const { service, prisma } = await buildService();
    prisma.refreshToken.findFirst.mockResolvedValue(null);

    await expect(
      service.revokeSession('user-1', 'not-mine', 'jti-current'),
    ).rejects.toMatchObject({ code: 'SESSION_NOT_FOUND' });
  });

  it('revokes every other session', async () => {
    const { service, prisma } = await buildService();
    prisma.refreshToken.updateMany.mockResolvedValueOnce({ count: 3 });

    await expect(
      service.revokeOtherSessions('user-1', 'jti-current'),
    ).resolves.toEqual({ revoked: 3 });
    expect(prisma.refreshToken.updateMany).toHaveBeenCalledWith({
      where: { userId: 'user-1', revokedAt: null, jti: { not: 'jti-current' } },
      data: { revokedAt: expect.any(Date) },
    });
  });

  it('changes the password and keeps only the current session', async () => {
    const { service, prisma, audit } = await buildService();

    await expect(
      service.changePassword(
        'user-1',
        'CorrectPass123!',
        'NewStrongPass456!',
        'jti-current',
      ),
    ).resolves.toEqual({ changed: true });

    const update = prisma.user.update.mock.calls[0][0];
    expect(await bcrypt.compare('NewStrongPass456!', update.data.passwordHash)).toBe(
      true,
    );
    expect(prisma.refreshToken.updateMany).toHaveBeenCalledWith({
      where: { userId: 'user-1', revokedAt: null, jti: { not: 'jti-current' } },
      data: { revokedAt: expect.any(Date) },
    });
    expect(audit.record).toHaveBeenCalledWith(
      expect.objectContaining({ action: 'auth.password_changed' }),
    );
  });

  it('rejects a wrong current password', async () => {
    const { service } = await buildService();
    await expect(
      service.changePassword('user-1', 'wrong', 'NewStrongPass456!'),
    ).rejects.toMatchObject({ code: 'INVALID_CREDENTIALS' });
  });

  it('rejects reusing the same password', async () => {
    const { service } = await buildService();
    await expect(
      service.changePassword('user-1', 'CorrectPass123!', 'CorrectPass123!'),
    ).rejects.toMatchObject({ code: 'PASSWORD_UNCHANGED' });
  });

  it('records the device user-agent when issuing tokens', async () => {
    const { service, prisma } = await buildService();
    prisma.user.findUnique.mockResolvedValueOnce(null);
    prisma.refreshToken.create.mockClear();

    await service.register(
      {
        email: 'New@CodeBro.App',
        password: 'StrongPass123!',
        displayName: 'New',
      },
      'Mozilla/5.0 Test Browser',
    );

    expect(prisma.refreshToken.create.mock.calls[0][0].data.userAgent).toBe(
      'Mozilla/5.0 Test Browser',
    );
  });
});
