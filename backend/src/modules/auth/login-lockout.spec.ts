import * as bcrypt from 'bcryptjs';
import { AuthService } from './auth.service';

const configValues: Record<string, string> = {
  JWT_ACCESS_SECRET: 'test-access-secret',
  JWT_REFRESH_SECRET: 'test-refresh-secret',
  JWT_ACCESS_TTL: '15m',
  JWT_REFRESH_TTL: '7d',
  BCRYPT_ROUNDS: '4',
};

async function buildService(overrides: Record<string, unknown> = {}) {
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
    lockedUntil: null as Date | null,
    createdAt: new Date('2026-01-01T00:00:00.000Z'),
    ...overrides,
  };
  const prisma = {
    user: {
      findUnique: jest.fn().mockResolvedValue(user),
      update: jest.fn().mockResolvedValue(user),
      create: jest.fn(),
    },
    refreshToken: {
      create: jest.fn().mockResolvedValue({ id: 'rt-1' }),
      findUnique: jest.fn(),
      update: jest.fn().mockResolvedValue({}),
      updateMany: jest.fn().mockResolvedValue({ count: 1 }),
    },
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
  return { service, prisma, audit, user };
}

describe('AuthService login lockout', () => {
  it('increments the failure counter without locking below the threshold', async () => {
    const { service, prisma } = await buildService({ failedLoginAttempts: 2 });

    await expect(
      service.login({ email: 'learner@codebro.app', password: 'wrong' }),
    ).rejects.toMatchObject({ code: 'INVALID_CREDENTIALS' });

    expect(prisma.user.update).toHaveBeenCalledWith({
      where: { id: 'user-1' },
      data: { failedLoginAttempts: 3 },
    });
  });

  it('locks the account on the fifth consecutive failure and audits it', async () => {
    const { service, prisma, audit } = await buildService({ failedLoginAttempts: 4 });

    await expect(
      service.login({ email: 'learner@codebro.app', password: 'wrong' }),
    ).rejects.toMatchObject({ code: 'INVALID_CREDENTIALS' });

    const data = prisma.user.update.mock.calls[0][0].data;
    expect(data.failedLoginAttempts).toBe(5);
    expect(data.lockedUntil.getTime()).toBeGreaterThan(Date.now());
    expect(audit.record).toHaveBeenCalledWith(
      expect.objectContaining({ action: 'auth.account_locked' }),
    );
  });

  it('rejects the correct password while locked, without extending the lock', async () => {
    const lockedUntil = new Date(Date.now() + 60_000);
    const { service, prisma } = await buildService({
      failedLoginAttempts: 9,
      lockedUntil,
    });

    await expect(
      service.login({ email: 'learner@codebro.app', password: 'CorrectPass123!' }),
    ).rejects.toMatchObject({ code: 'INVALID_CREDENTIALS' });

    expect(prisma.user.update).not.toHaveBeenCalled();
    expect(prisma.refreshToken.create).not.toHaveBeenCalled();
  });

  it('accepts the correct password once the lock expired and clears the counters', async () => {
    const { service, prisma } = await buildService({
      failedLoginAttempts: 7,
      lockedUntil: new Date(Date.now() - 1_000),
    });

    const result = await service.login({
      email: 'learner@codebro.app',
      password: 'CorrectPass123!',
    });

    expect(result).toEqual(expect.objectContaining({ accessToken: 'signed.token' }));
    expect(prisma.user.update).toHaveBeenCalledWith({
      where: { id: 'user-1' },
      data: { failedLoginAttempts: 0, lockedUntil: null },
    });
  });

  it('does not write counters on a clean successful login', async () => {
    const { service, prisma } = await buildService();

    await service.login({ email: 'learner@codebro.app', password: 'CorrectPass123!' });

    expect(prisma.user.update).not.toHaveBeenCalled();
  });

  it('keeps the response generic for unknown emails', async () => {
    const { service, prisma, audit } = await buildService();
    prisma.user.findUnique.mockResolvedValueOnce(null);

    await expect(
      service.login({ email: 'nobody@codebro.app', password: 'whatever' }),
    ).rejects.toMatchObject({
      code: 'INVALID_CREDENTIALS',
      message: 'Invalid email or password',
    });
    expect(audit.record).toHaveBeenCalledWith({ action: 'auth.login_failed' });
  });
});
