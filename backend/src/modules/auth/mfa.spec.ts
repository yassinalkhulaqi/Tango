import { HttpStatus } from '@nestjs/common';
import * as bcrypt from 'bcryptjs';
import { AuthService } from './auth.service';
import { normalizeRecoveryCode, totp } from '../../common/totp';

const configValues: Record<string, string> = {
  JWT_ACCESS_SECRET: 'test-access-secret',
  JWT_REFRESH_SECRET: 'test-refresh-secret',
  JWT_ACCESS_TTL: '15m',
  JWT_REFRESH_TTL: '7d',
  BCRYPT_ROUNDS: '4',
};

const SECRET = 'JBSWY3DPEHPK3PXP';
const PASSWORD = 'StrongPass123!';

async function buildUser(overrides: Record<string, unknown> = {}) {
  return {
    id: 'user-1',
    email: 'learner@codebro.app',
    passwordHash: await bcrypt.hash(PASSWORD, 4),
    displayName: 'Learner',
    avatarUrl: null,
    bio: null,
    locale: 'en',
    xp: 0,
    level: 1,
    streakCount: 0,
    longestStreak: 0,
    role: 'USER',
    mfaEnabled: false,
    mfaSecret: null,
    mfaRecoveryCodes: [] as string[],
    createdAt: new Date('2026-01-01T00:00:00.000Z'),
    ...overrides,
  };
}

async function buildService(user: Record<string, unknown>) {
  const prisma = {
    user: {
      findUnique: jest.fn().mockResolvedValue(user),
      update: jest.fn(async ({ data }: { data: Record<string, unknown> }) => ({
        ...user,
        ...data,
      })),
    },
    refreshToken: {
      create: jest.fn().mockResolvedValue({ id: 'rt-1' }),
      findUnique: jest.fn(),
      update: jest.fn().mockResolvedValue({}),
      updateMany: jest.fn().mockResolvedValue({ count: 1 }),
    },
  };
  const jwt = {
    signAsync: jest.fn(async (payload: { type?: string; jti?: string }, options?: { secret?: string }) => {
      if (payload.type === 'mfa') return 'mfa.challenge';
      if (options?.secret === configValues.JWT_REFRESH_SECRET) return `refresh.${payload.jti}`;
      return 'access.token';
    }),
    verifyAsync: jest.fn(async (token: string) => {
      if (token === 'mfa.challenge') return { sub: user.id, type: 'mfa' };
      if (token === 'access-like') return { sub: user.id, type: 'access' };
      throw new Error('invalid token');
    }),
  };
  const config = { get: jest.fn((key: string) => configValues[key]) };
  const service = new AuthService(prisma as never, jwt as never, config as never);
  return { service, prisma, jwt };
}

describe('MFA', () => {
  it('login returns a challenge instead of tokens when MFA is enabled', async () => {
    const user = await buildUser({ mfaEnabled: true, mfaSecret: SECRET });
    const { service } = await buildService(user);

    const result = await service.login({ email: user.email, password: PASSWORD });

    expect(result).toEqual({ mfaRequired: true, challengeToken: 'mfa.challenge' });
  });

  it('login issues tokens when MFA is disabled', async () => {
    const user = await buildUser();
    const { service } = await buildService(user);

    const result = await service.login({ email: user.email, password: PASSWORD });

    expect(result).toMatchObject({ accessToken: 'access.token' });
  });

  it('setup generates and stores a secret', async () => {
    const user = await buildUser();
    const { service, prisma } = await buildService(user);

    const result = await service.mfaSetup(user.id);

    expect(result.secret).toMatch(/^[A-Z2-7]+$/);
    expect(result.otpauthUri).toContain(result.secret);
    expect(prisma.user.update).toHaveBeenCalledWith({
      where: { id: user.id },
      data: { mfaSecret: result.secret },
    });
  });

  it('setup refuses when MFA is already enabled', async () => {
    const user = await buildUser({ mfaEnabled: true, mfaSecret: SECRET });
    const { service } = await buildService(user);

    await expect(service.mfaSetup(user.id)).rejects.toMatchObject({
      status: HttpStatus.CONFLICT,
      code: 'MFA_ALREADY_ENABLED',
    });
  });

  it('enable requires a pending secret', async () => {
    const user = await buildUser();
    const { service } = await buildService(user);

    await expect(service.mfaEnable(user.id, '123456')).rejects.toMatchObject({
      status: HttpStatus.BAD_REQUEST,
      code: 'MFA_NOT_STARTED',
    });
  });

  it('enable rejects an invalid code', async () => {
    const user = await buildUser({ mfaSecret: SECRET });
    const { service } = await buildService(user);

    await expect(service.mfaEnable(user.id, '000000')).rejects.toMatchObject({
      status: HttpStatus.UNAUTHORIZED,
      code: 'MFA_INVALID_CODE',
    });
  });

  it('enable stores hashed recovery codes and turns MFA on', async () => {
    const user = await buildUser({ mfaSecret: SECRET });
    const { service, prisma } = await buildService(user);

    const result = await service.mfaEnable(user.id, totp(SECRET));

    expect(result.enabled).toBe(true);
    expect(result.recoveryCodes).toHaveLength(8);
    const stored = prisma.user.update.mock.calls[0][0].data as {
      mfaEnabled: boolean;
      mfaRecoveryCodes: string[];
    };
    expect(stored.mfaEnabled).toBe(true);
    expect(stored.mfaRecoveryCodes).toHaveLength(8);
    expect(stored.mfaRecoveryCodes[0]).not.toBe(result.recoveryCodes[0]);
    expect(
      await bcrypt.compare(
        normalizeRecoveryCode(result.recoveryCodes[0]),
        stored.mfaRecoveryCodes[0],
      ),
    ).toBe(true);
  });

  it('verify exchanges a valid challenge and code for tokens', async () => {
    const user = await buildUser({ mfaEnabled: true, mfaSecret: SECRET });
    const { service } = await buildService(user);

    const result = await service.mfaVerify('mfa.challenge', totp(SECRET));

    expect(result.accessToken).toBe('access.token');
    expect(result.refreshToken).toMatch(/^refresh\./);
  });

  it('verify rejects a bad challenge token', async () => {
    const user = await buildUser({ mfaEnabled: true, mfaSecret: SECRET });
    const { service } = await buildService(user);

    await expect(service.mfaVerify('expired', '123456')).rejects.toMatchObject({
      status: HttpStatus.UNAUTHORIZED,
      code: 'INVALID_MFA_CHALLENGE',
    });
  });

  it('verify rejects an access token used as a challenge', async () => {
    const user = await buildUser({ mfaEnabled: true, mfaSecret: SECRET });
    const { service } = await buildService(user);

    await expect(
      service.mfaVerify('access-like', '123456'),
    ).rejects.toMatchObject({ code: 'INVALID_MFA_CHALLENGE' });
  });

  it('verify rejects a wrong authenticator code', async () => {
    const user = await buildUser({ mfaEnabled: true, mfaSecret: SECRET });
    const { service } = await buildService(user);

    await expect(service.mfaVerify('mfa.challenge', '000000')).rejects.toMatchObject({
      code: 'MFA_INVALID_CODE',
    });
  });

  it('verify rejects accounts without active MFA', async () => {
    const user = await buildUser();
    const { service } = await buildService(user);

    await expect(
      service.mfaVerify('mfa.challenge', totp(SECRET)),
    ).rejects.toMatchObject({ code: 'MFA_NOT_ENABLED' });
  });

  it('a recovery code signs in once and is then consumed', async () => {
    const code = 'A1B2-C3D4-E5F6';
    const hashed = await bcrypt.hash(normalizeRecoveryCode(code), 4);
    const user = await buildUser({
      mfaEnabled: true,
      mfaSecret: SECRET,
      mfaRecoveryCodes: [hashed, await bcrypt.hash('OTHERCODE', 4)],
    });
    const { service, prisma } = await buildService(user);

    const result = await service.mfaRecovery('mfa.challenge', code);
    expect(result.accessToken).toBe('access.token');
    expect(prisma.user.update).toHaveBeenCalledWith({
      where: { id: user.id },
      data: { mfaRecoveryCodes: [user.mfaRecoveryCodes[1]] },
    });
  });

  it('recovery rejects an unknown code', async () => {
    const user = await buildUser({
      mfaEnabled: true,
      mfaRecoveryCodes: [await bcrypt.hash('KNOWNCODE', 4)],
    });
    const { service } = await buildService(user);

    await expect(
      service.mfaRecovery('mfa.challenge', 'WRONG-CODE'),
    ).rejects.toMatchObject({ code: 'MFA_INVALID_CODE' });
  });

  it('disable requires the correct password and clears the fields', async () => {
    const user = await buildUser({ mfaEnabled: true, mfaSecret: SECRET });
    const { service, prisma } = await buildService(user);

    await expect(service.mfaDisable(user.id, 'wrong')).rejects.toMatchObject({
      code: 'INVALID_CREDENTIALS',
    });

    const result = await service.mfaDisable(user.id, PASSWORD);
    expect(result.enabled).toBe(false);
    expect(prisma.user.update).toHaveBeenLastCalledWith({
      where: { id: user.id },
      data: { mfaEnabled: false, mfaSecret: null, mfaRecoveryCodes: [] },
    });
  });
});
