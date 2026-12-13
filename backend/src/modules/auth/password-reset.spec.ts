import { HttpStatus } from '@nestjs/common';
import * as bcrypt from 'bcryptjs';
import { createHash } from 'node:crypto';
import { AuthService } from './auth.service';

function buildService(returnToken = false) {
  const prisma = {
    user: {
      findUnique: jest.fn().mockResolvedValue({ id: 'user-1' }),
      update: jest.fn().mockResolvedValue({ id: 'user-1' }),
    },
    passwordResetToken: {
      create: jest.fn().mockResolvedValue({ id: 'reset-1' }),
      findUnique: jest.fn(),
      update: jest.fn().mockResolvedValue({ id: 'reset-1' }),
      updateMany: jest.fn().mockResolvedValue({ count: 0 }),
    },
    refreshToken: { updateMany: jest.fn().mockResolvedValue({ count: 2 }) },
    $transaction: jest.fn(async (ops: Promise<unknown>[]) =>
      Promise.all(ops),
    ),
  };
  const jwt = { signAsync: jest.fn(), verifyAsync: jest.fn() };
  const values: Record<string, string> = {
    JWT_ACCESS_SECRET: 'access',
    JWT_REFRESH_SECRET: 'refresh',
    BCRYPT_ROUNDS: '4',
    PASSWORD_RESET_TTL: '30m',
    PASSWORD_RESET_RETURN_TOKEN: returnToken ? 'true' : 'false',
  };
  const config = { get: jest.fn((key: string) => values[key]) };
  const audit = { record: jest.fn().mockResolvedValue(undefined) };
  const mfa = { verify: jest.fn().mockResolvedValue('totp') };
  const service = new AuthService(
    prisma as never,
    jwt as never,
    config as never,
    audit as never,

    mfa as never,
  );
  return { service, prisma, audit };
}

describe('password reset', () => {
  it('stores a hashed, single-use token without revealing it by default', async () => {
    const { service, prisma } = buildService();

    const result = await service.forgotPassword({ email: 'learner@codebro.app' });

    expect(result).toEqual({
      accepted: true,
      message: 'If the account exists, a password reset link has been sent.',
    });
    expect(result).not.toHaveProperty('resetToken');
    const data = prisma.passwordResetToken.create.mock.calls[0][0].data;
    expect(data.lookupHash).toMatch(/^[0-9a-f]{64}$/);
    expect(data.tokenHash).not.toBe(data.lookupHash);
    expect(data.expiresAt.getTime()).toBeGreaterThan(Date.now());
  });

  it('returns the raw token only when explicitly enabled for local/dev use', async () => {
    const { service } = buildService(true);
    const result = await service.forgotPassword({ email: 'learner@codebro.app' });
    expect(result.resetToken).toMatch(/^[0-9a-f]{64}$/);
  });

  it('does not create a token for an unknown email', async () => {
    const { service, prisma } = buildService();
    prisma.user.findUnique.mockResolvedValue(null);
    await service.forgotPassword({ email: 'nobody@codebro.app' });
    expect(prisma.passwordResetToken.create).not.toHaveBeenCalled();
  });

  it('resets the password, consumes the token and revokes sessions', async () => {
    const { service, prisma } = buildService();
    const token = 'a'.repeat(64);
    prisma.passwordResetToken.findUnique.mockResolvedValue({
      id: 'reset-1',
      userId: 'user-1',
      lookupHash: createHash('sha256').update(token).digest('hex'),
      tokenHash: bcrypt.hashSync(token, 4),
      expiresAt: new Date(Date.now() + 60_000),
      usedAt: null,
    });

    const result = await service.resetPassword({
      token,
      password: 'NewStrongPass123!',
    });

    expect(result).toEqual({ reset: true });
    expect(prisma.user.update).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({ passwordHash: expect.any(String) }),
      }),
    );
    expect(prisma.passwordResetToken.update).toHaveBeenCalledWith(
      expect.objectContaining({ data: { usedAt: expect.any(Date) } }),
    );
    expect(prisma.refreshToken.updateMany).toHaveBeenCalled();
  });

  it('rejects an expired token', async () => {
    const { service, prisma } = buildService();
    const token = 'b'.repeat(64);
    prisma.passwordResetToken.findUnique.mockResolvedValue({
      id: 'reset-2',
      userId: 'user-1',
      tokenHash: bcrypt.hashSync(token, 4),
      expiresAt: new Date(Date.now() - 1000),
      usedAt: null,
    });
    await expect(
      service.resetPassword({ token, password: 'NewStrongPass123!' }),
    ).rejects.toMatchObject({ status: HttpStatus.BAD_REQUEST });
    expect(prisma.user.update).not.toHaveBeenCalled();
  });

  it('rejects a token that was already used', async () => {
    const { service, prisma } = buildService();
    const token = 'c'.repeat(64);
    prisma.passwordResetToken.findUnique.mockResolvedValue({
      id: 'reset-3',
      userId: 'user-1',
      tokenHash: bcrypt.hashSync(token, 4),
      expiresAt: new Date(Date.now() + 60_000),
      usedAt: new Date(),
    });
    await expect(
      service.resetPassword({ token, password: 'NewStrongPass123!' }),
    ).rejects.toMatchObject({ status: HttpStatus.BAD_REQUEST });
  });
});
