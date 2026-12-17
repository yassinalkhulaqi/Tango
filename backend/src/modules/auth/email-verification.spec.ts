import { HttpStatus } from '@nestjs/common';
import * as bcrypt from 'bcryptjs';
import { createHash, randomBytes } from 'node:crypto';
import { AuthService } from './auth.service';

const configValues: Record<string, string> = {
  JWT_ACCESS_SECRET: 'test-access-secret',
  JWT_REFRESH_SECRET: 'test-refresh-secret',
  BCRYPT_ROUNDS: '4',
  EMAIL_VERIFICATION_TTL: '24h',
  EMAIL_VERIFICATION_RETURN_TOKEN: 'true',
  NODE_ENV: 'test',
};

function buildService(overrides: Record<string, string> = {}) {
  const prisma = {
    user: {
      findUnique: jest.fn(),
      update: jest.fn().mockResolvedValue({}),
    },
    emailVerificationToken: {
      create: jest.fn().mockResolvedValue({ id: 'evt-1' }),
      findUnique: jest.fn(),
      update: jest.fn().mockResolvedValue({}),
      updateMany: jest.fn().mockResolvedValue({ count: 1 }),
    },
    $transaction: jest.fn(async (operations: Promise<unknown>[]) =>
      Promise.all(operations),
    ),
  };
  const jwt = { signAsync: jest.fn(), verifyAsync: jest.fn() };
  const values = { ...configValues, ...overrides };
  const config = { get: jest.fn((key: string) => values[key]) };
  const audit = { record: jest.fn().mockResolvedValue(undefined) };
  const mfa = { verify: jest.fn() };
  const service = new AuthService(
    prisma as never,
    jwt as never,
    config as never,
    audit as never,
    mfa as never,
  );
  return { service, prisma, audit };
}

describe('AuthService email verification', () => {
  it('issues a hashed single-use token and returns it only in dev mode', async () => {
    const { service, prisma, audit } = buildService();
    prisma.user.findUnique.mockResolvedValue({
      id: 'user-1',
      emailVerifiedAt: null,
    });

    const result = await service.requestEmailVerification('user-1');

    expect(result.accepted).toBe(true);
    expect(result.alreadyVerified).toBe(false);
    expect(result.verificationToken).toMatch(/^[0-9a-f]{64}$/);

    const stored = prisma.emailVerificationToken.create.mock.calls[0][0].data;
    expect(stored.lookupHash).toBe(
      createHash('sha256').update(result.verificationToken!).digest('hex'),
    );
    expect(stored.tokenHash).not.toBe(result.verificationToken);
    expect(
      await bcrypt.compare(result.verificationToken!, stored.tokenHash),
    ).toBe(true);
    expect(stored.expiresAt.getTime()).toBeGreaterThan(Date.now());

    expect(
      prisma.emailVerificationToken.updateMany,
    ).toHaveBeenCalledWith(
      expect.objectContaining({ where: { userId: 'user-1', usedAt: null } }),
    );
    expect(audit.record).toHaveBeenCalledWith(
      expect.objectContaining({
        action: 'auth.email_verification_requested',
        actorId: 'user-1',
      }),
    );
  });

  it('hides the token when the dev return flag is off', async () => {
    const { service, prisma } = buildService({
      EMAIL_VERIFICATION_RETURN_TOKEN: 'false',
    });
    prisma.user.findUnique.mockResolvedValue({
      id: 'user-1',
      emailVerifiedAt: null,
    });

    const result = await service.requestEmailVerification('user-1');

    expect(result).toEqual({ accepted: true, alreadyVerified: false });
  });

  it('does not issue a token for an already verified address', async () => {
    const { service, prisma } = buildService();
    prisma.user.findUnique.mockResolvedValue({
      id: 'user-1',
      emailVerifiedAt: new Date(),
    });

    const result = await service.requestEmailVerification('user-1');

    expect(result).toEqual({ accepted: true, alreadyVerified: true });
    expect(prisma.emailVerificationToken.create).not.toHaveBeenCalled();
  });

  it('verifies the address and consumes every outstanding token', async () => {
    const { service, prisma, audit } = buildService();
    const token = randomBytes(32).toString('hex');
    prisma.emailVerificationToken.findUnique.mockResolvedValue({
      id: 'evt-1',
      userId: 'user-1',
      lookupHash: createHash('sha256').update(token).digest('hex'),
      tokenHash: await bcrypt.hash(token, 4),
      expiresAt: new Date(Date.now() + 60_000),
      usedAt: null,
    });

    const result = await service.verifyEmail(token);

    expect(result).toEqual({ verified: true });
    expect(prisma.user.update).toHaveBeenCalledWith(
      expect.objectContaining({
        where: { id: 'user-1' },
        data: { emailVerifiedAt: expect.any(Date) },
      }),
    );
    expect(prisma.emailVerificationToken.updateMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: { userId: 'user-1', id: { not: 'evt-1' }, usedAt: null },
      }),
    );
    expect(audit.record).toHaveBeenCalledWith(
      expect.objectContaining({ action: 'auth.email_verified' }),
    );
  });

  it('rejects an expired token', async () => {
    const { service, prisma } = buildService();
    const token = randomBytes(32).toString('hex');
    prisma.emailVerificationToken.findUnique.mockResolvedValue({
      id: 'evt-1',
      userId: 'user-1',
      tokenHash: await bcrypt.hash(token, 4),
      expiresAt: new Date(Date.now() - 1_000),
      usedAt: null,
    });

    await expect(service.verifyEmail(token)).rejects.toMatchObject({
      status: HttpStatus.BAD_REQUEST,
      code: 'INVALID_VERIFICATION_TOKEN',
    });
    expect(prisma.user.update).not.toHaveBeenCalled();
  });

  it('rejects an already used token', async () => {
    const { service, prisma } = buildService();
    const token = randomBytes(32).toString('hex');
    prisma.emailVerificationToken.findUnique.mockResolvedValue({
      id: 'evt-1',
      userId: 'user-1',
      tokenHash: await bcrypt.hash(token, 4),
      expiresAt: new Date(Date.now() + 60_000),
      usedAt: new Date(),
    });

    await expect(service.verifyEmail(token)).rejects.toMatchObject({
      code: 'INVALID_VERIFICATION_TOKEN',
    });
  });

  it('rejects a token whose hash does not match', async () => {
    const { service, prisma } = buildService();
    const token = randomBytes(32).toString('hex');
    prisma.emailVerificationToken.findUnique.mockResolvedValue({
      id: 'evt-1',
      userId: 'user-1',
      tokenHash: await bcrypt.hash('another-token', 4),
      expiresAt: new Date(Date.now() + 60_000),
      usedAt: null,
    });

    await expect(service.verifyEmail(token)).rejects.toMatchObject({
      code: 'INVALID_VERIFICATION_TOKEN',
    });
  });

  it('reports the current verification status', async () => {
    const { service, prisma } = buildService();
    prisma.user.findUnique.mockResolvedValue({
      email: 'learner@codebro.app',
      emailVerifiedAt: new Date(),
    });

    await expect(service.emailStatus('user-1')).resolves.toEqual({
      email: 'learner@codebro.app',
      verified: true,
    });
  });
});
