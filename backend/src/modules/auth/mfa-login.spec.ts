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
    lockedUntil: null,
    mfaEnabled: true,
    mfaSecret: 'v1:x:y:z',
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
    signAsync: jest.fn(
      async (payload: { type?: string; jti?: string }, options?: { secret?: string }) =>
        options?.secret === configValues.JWT_REFRESH_SECRET
          ? `refresh.${payload.jti}`
          : `${payload.type ?? 'access'}.token`,
    ),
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
  return { service, prisma, jwt, audit, mfa, user };
}

describe('AuthService MFA login', () => {
  it('returns an MFA challenge instead of tokens when MFA is enabled', async () => {
    const { service, prisma } = await buildService();

    const result = await service.login({
      email: 'learner@codebro.app',
      password: 'CorrectPass123!',
    });

    expect(result).toEqual({
      mfaRequired: true,
      mfaToken: 'mfa.token',
      expiresIn: 300,
    });
    expect(prisma.refreshToken.create).not.toHaveBeenCalled();
  });

  it('still returns tokens directly when MFA is disabled', async () => {
    const { service } = await buildService({ mfaEnabled: false, mfaSecret: null });

    const result = await service.login({
      email: 'learner@codebro.app',
      password: 'CorrectPass123!',
    });

    expect(result).toHaveProperty('accessToken', 'access.token');
    expect(result).not.toHaveProperty('mfaRequired');
  });

  it('exchanges a valid MFA challenge for tokens', async () => {
    const { service, jwt, mfa } = await buildService();
    jwt.verifyAsync.mockResolvedValue({ sub: 'user-1', type: 'mfa' });

    const result = await service.completeMfaChallenge('mfa-token', '123456');

    expect(mfa.verify).toHaveBeenCalledWith('user-1', '123456');
    expect(result.accessToken).toBe('access.token');
    expect(result.refreshToken).toMatch(/^refresh\./);
  });

  it('rejects an invalid or expired challenge token', async () => {
    const { service, jwt } = await buildService();
    jwt.verifyAsync.mockRejectedValue(new Error('expired'));

    await expect(
      service.completeMfaChallenge('bad', '123456'),
    ).rejects.toMatchObject({ code: 'INVALID_MFA_TOKEN' });
  });

  it('rejects a token that is not an MFA challenge', async () => {
    const { service, jwt } = await buildService();
    jwt.verifyAsync.mockResolvedValue({ sub: 'user-1', type: 'access' });

    await expect(
      service.completeMfaChallenge('access-token', '123456'),
    ).rejects.toMatchObject({ code: 'INVALID_MFA_TOKEN' });
  });

  it('propagates a rejected MFA code', async () => {
    const { service, jwt, mfa } = await buildService();
    jwt.verifyAsync.mockResolvedValue({ sub: 'user-1', type: 'mfa' });
    mfa.verify.mockRejectedValueOnce(new Error('invalid code'));

    await expect(
      service.completeMfaChallenge('mfa-token', '000000'),
    ).rejects.toThrow('invalid code');
  });

  it('issues a step-up token after password re-verification', async () => {
    const { service, audit } = await buildService();

    const result = await service.stepUp('user-1', 'CorrectPass123!');

    expect(result).toEqual({ stepUpToken: 'step_up.token', expiresIn: 300 });
    expect(audit.record).toHaveBeenCalledWith(
      expect.objectContaining({ action: 'auth.step_up' }),
    );
  });

  it('rejects a wrong password for step-up', async () => {
    const { service } = await buildService();

    await expect(service.stepUp('user-1', 'wrong')).rejects.toMatchObject({
      code: 'INVALID_CREDENTIALS',
    });
  });
});
