import { randomBytes } from 'node:crypto';
import { hashRecoveryCode, MfaService } from './mfa.service';
import { base32Decode, totpCode } from './totp';

const key = randomBytes(32).toString('base64');

function buildService(overrides: Record<string, unknown> = {}) {
  const user: Record<string, unknown> = {
    id: 'user-1',
    email: 'learner@codebro.app',
    mfaEnabled: false,
    mfaSecret: null,
    ...overrides,
  };
  const prisma = {
    user: {
      findUnique: jest.fn().mockResolvedValue(user),
      update: jest.fn().mockResolvedValue(user),
    },
    mfaRecoveryCode: {
      create: jest.fn().mockResolvedValue({}),
      deleteMany: jest.fn().mockResolvedValue({ count: 0 }),
      findMany: jest.fn().mockResolvedValue([]),
      update: jest.fn().mockResolvedValue({}),
    },
    $transaction: jest.fn(async (ops: Promise<unknown>[]) => Promise.all(ops)),
  };
  const config = {
    get: jest.fn((name: string) =>
      name === 'MFA_ENCRYPTION_KEY'
        ? key
        : name === 'JWT_ACCESS_SECRET'
          ? 'access-secret'
          : undefined,
    ),
  };
  const audit = { record: jest.fn().mockResolvedValue(undefined) };
  const service = new MfaService(prisma as never, config as never, audit as never);
  return { service, prisma, audit, user };
}

/** Enrolls, confirms with a valid code and leaves the account MFA-enabled. */
async function enableMfa(context: ReturnType<typeof buildService>) {
  const enrollment = await context.service.enroll('user-1');
  const storedSecret = context.prisma.user.update.mock.calls[0][0].data.mfaSecret;
  context.prisma.user.findUnique.mockResolvedValue({
    ...context.user,
    mfaEnabled: false,
    mfaSecret: storedSecret,
  });
  const code = totpCode(base32Decode(enrollment.secret), Date.now());
  const recoveryCodes = await context.service.confirm('user-1', code);
  context.prisma.user.findUnique.mockResolvedValue({
    ...context.user,
    mfaEnabled: true,
    mfaSecret: storedSecret,
  });
  return { enrollment, code, recoveryCodes, storedSecret, secret: enrollment.secret };
}

describe('MfaService', () => {
  describe('status', () => {
    it('reports enabled and pending states', async () => {
      await expect(
        buildService({ mfaEnabled: true }).service.status('user-1'),
      ).resolves.toEqual({ enabled: true, pending: false });
      await expect(
        buildService({ mfaSecret: 'v1:x:y:z' }).service.status('user-1'),
      ).resolves.toEqual({ enabled: false, pending: true });
      await expect(buildService().service.status('user-1')).resolves.toEqual({
        enabled: false,
        pending: false,
      });
    });

    it('404s for a missing user', async () => {
      const { service, prisma } = buildService();
      prisma.user.findUnique.mockResolvedValueOnce(null);
      await expect(service.status('nope')).rejects.toMatchObject({
        code: 'USER_NOT_FOUND',
      });
    });
  });

  describe('enroll', () => {
    it('stores the secret encrypted and returns it once with an otpauth URI', async () => {
      const { service, prisma } = buildService();

      const result = await service.enroll('user-1');

      expect(result.secret).toMatch(/^[A-Z2-7]{32}$/);
      expect(result.otpauthUri).toContain(
        'otpauth://totp/CodeBro%3Alearner%40codebro.app',
      );
      expect(result.otpauthUri).toContain(`secret=${result.secret}`);
      expect(result.otpauthUri).toContain('issuer=CodeBro');
      const stored = prisma.user.update.mock.calls[0][0].data.mfaSecret as string;
      expect(stored).toMatch(/^v1:/);
      expect(stored).not.toContain(result.secret);
    });

    it('refuses to re-enroll an enabled account', async () => {
      const { service } = buildService({ mfaEnabled: true });
      await expect(service.enroll('user-1')).rejects.toMatchObject({
        code: 'MFA_ALREADY_ENABLED',
      });
    });
  });

  describe('confirm', () => {
    it('enables MFA, stores hashed recovery codes and returns them once', async () => {
      const context = buildService();
      const { recoveryCodes } = await enableMfa(context);

      expect(recoveryCodes).toHaveLength(10);
      expect(new Set(recoveryCodes).size).toBe(10);
      expect(context.prisma.user.update).toHaveBeenCalledWith({
        where: { id: 'user-1' },
        data: { mfaEnabled: true },
      });
      const hashes = context.prisma.mfaRecoveryCode.create.mock.calls.map(
        (call) => call[0].data.codeHash as string,
      );
      expect(hashes).toHaveLength(10);
      for (const hash of hashes) expect(hash).toMatch(/^[0-9a-f]{64}$/);
      expect(hashes).not.toEqual(expect.arrayContaining(recoveryCodes));
    });

    it('rejects a wrong code and audits the failure', async () => {
      const { service, audit, prisma, user } = buildService();
      await service.enroll('user-1');
      prisma.user.findUnique.mockResolvedValue({
        ...user,
        mfaSecret: prisma.user.update.mock.calls[0][0].data.mfaSecret,
      });

      await expect(service.confirm('user-1', '000000')).rejects.toMatchObject({
        code: 'INVALID_MFA_CODE',
      });
      expect(audit.record).toHaveBeenCalledWith(
        expect.objectContaining({ action: 'mfa.challenge_failed' }),
      );
    });

    it('requires an enrollment in progress', async () => {
      const { service } = buildService();
      await expect(service.confirm('user-1', '123456')).rejects.toMatchObject({
        code: 'MFA_NOT_STARTED',
      });
    });
  });

  describe('verify', () => {
    it('accepts the current TOTP code', async () => {
      const context = buildService();
      const { secret } = await enableMfa(context);
      const code = totpCode(base32Decode(secret), Date.now());
      await expect(context.service.verify('user-1', code)).resolves.toBe('totp');
    });

    it('accepts a recovery code exactly once', async () => {
      const context = buildService();
      const { recoveryCodes } = await enableMfa(context);
      context.prisma.mfaRecoveryCode.findMany.mockResolvedValue(
        recoveryCodes.map((code, index) => ({
          id: `rc-${index}`,
          codeHash: hashRecoveryCode(code),
          usedAt: null,
        })),
      );

      await expect(
        context.service.verify('user-1', recoveryCodes[0]),
      ).resolves.toBe('recovery');
      expect(context.prisma.mfaRecoveryCode.update).toHaveBeenCalledWith({
        where: { id: 'rc-0' },
        data: { usedAt: expect.any(Date) },
      });
    });

    it('rejects an unknown code', async () => {
      const context = buildService();
      await enableMfa(context);
      await expect(context.service.verify('user-1', '000000')).rejects.toMatchObject({
        code: 'INVALID_MFA_CODE',
      });
    });

    it('rejects when MFA is not enabled', async () => {
      const { service } = buildService({ mfaEnabled: false, mfaSecret: null });
      await expect(service.verify('user-1', '123456')).rejects.toMatchObject({
        code: 'MFA_NOT_ENABLED',
      });
    });
  });

  describe('disable and regenerate', () => {
    it('disables MFA after a valid code and clears recovery codes', async () => {
      const context = buildService();
      const { secret } = await enableMfa(context);
      const code = totpCode(base32Decode(secret), Date.now());

      await context.service.disable('user-1', code);

      expect(context.prisma.user.update).toHaveBeenCalledWith({
        where: { id: 'user-1' },
        data: { mfaEnabled: false, mfaSecret: null },
      });
      expect(context.prisma.mfaRecoveryCode.deleteMany).toHaveBeenCalledWith({
        where: { userId: 'user-1' },
      });
    });

    it('does not disable on a wrong code', async () => {
      const context = buildService();
      await enableMfa(context);
      context.prisma.user.update.mockClear();
      await expect(
        context.service.disable('user-1', '000000'),
      ).rejects.toMatchObject({ code: 'INVALID_MFA_CODE' });
      expect(context.prisma.user.update).not.toHaveBeenCalledWith(
        expect.objectContaining({
          data: expect.objectContaining({ mfaEnabled: false }),
        }),
      );
    });

    it('rotates recovery codes after a valid code', async () => {
      const context = buildService();
      const { secret } = await enableMfa(context);
      const code = totpCode(base32Decode(secret), Date.now());
      context.prisma.mfaRecoveryCode.create.mockClear();

      const codes = await context.service.regenerateRecoveryCodes('user-1', code);

      expect(codes).toHaveLength(10);
      expect(context.prisma.mfaRecoveryCode.deleteMany).toHaveBeenCalledWith({
        where: { userId: 'user-1' },
      });
      expect(context.prisma.mfaRecoveryCode.create).toHaveBeenCalledTimes(10);
    });
  });
});
