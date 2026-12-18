import { AdminService } from './admin.service';

function buildService() {
  const prisma = {
    user: {
      findUnique: jest.fn(),
      update: jest.fn().mockResolvedValue({}),
      findMany: jest.fn().mockResolvedValue([]),
    },
    refreshToken: { updateMany: jest.fn().mockResolvedValue({ count: 3 }) },
    $transaction: jest.fn(async (operations: Promise<unknown>[]) =>
      Promise.all(operations),
    ),
  };
  const audit = { record: jest.fn().mockResolvedValue(undefined) };
  return {
    service: new AdminService(prisma as never, audit as never),
    prisma,
    audit,
  };
}

describe('AdminService', () => {
  it('suspends a user for a duration, revokes sessions and audits', async () => {
    const { service, prisma, audit } = buildService();
    prisma.user.findUnique.mockResolvedValue({
      id: 'user-2',
      role: 'USER',
      suspendedAt: null,
      suspendedUntil: null,
    });

    const before = Date.now();
    const result = await service.suspend('admin-1', 'user-2', {
      reason: 'Abusive content',
      durationHours: 24,
    });

    expect(result.suspended).toBe(true);
    expect(result.suspendedUntil!.getTime()).toBeGreaterThanOrEqual(
      before + 24 * 3_600_000,
    );
    expect(prisma.user.update).toHaveBeenCalledWith(
      expect.objectContaining({
        where: { id: 'user-2' },
        data: expect.objectContaining({
          suspensionReason: 'Abusive content',
          suspendedUntil: expect.any(Date),
        }),
      }),
    );
    expect(prisma.refreshToken.updateMany).toHaveBeenCalledWith(
      expect.objectContaining({ where: { userId: 'user-2', revokedAt: null } }),
    );
    expect(audit.record).toHaveBeenCalledWith(
      expect.objectContaining({
        action: 'admin.user_suspended',
        actorId: 'admin-1',
        targetId: 'user-2',
      }),
    );
  });

  it('creates an indefinite suspension when no duration is given', async () => {
    const { service, prisma } = buildService();
    prisma.user.findUnique.mockResolvedValue({
      id: 'user-2',
      role: 'USER',
      suspendedAt: null,
      suspendedUntil: null,
    });

    const result = await service.suspend('admin-1', 'user-2', {
      reason: 'Investigation',
    });

    expect(result.suspendedUntil).toBeNull();
  });

  it('refuses self-suspension', async () => {
    const { service } = buildService();
    await expect(
      service.suspend('admin-1', 'admin-1', { reason: 'oops' }),
    ).rejects.toMatchObject({ code: 'CANNOT_SUSPEND_SELF' });
  });

  it('refuses to suspend administrators', async () => {
    const { service, prisma } = buildService();
    prisma.user.findUnique.mockResolvedValue({
      id: 'admin-2',
      role: 'ADMIN',
      suspendedAt: null,
      suspendedUntil: null,
    });
    await expect(
      service.suspend('admin-1', 'admin-2', { reason: 'oops' }),
    ).rejects.toMatchObject({ code: 'CANNOT_SUSPEND_ADMIN' });
  });

  it('rejects a second suspension of the same account', async () => {
    const { service, prisma } = buildService();
    prisma.user.findUnique.mockResolvedValue({
      id: 'user-2',
      role: 'USER',
      suspendedAt: new Date(),
      suspendedUntil: null,
    });
    await expect(
      service.suspend('admin-1', 'user-2', { reason: 'again' }),
    ).rejects.toMatchObject({ code: 'ALREADY_SUSPENDED' });
  });

  it('rejects suspending a missing user', async () => {
    const { service, prisma } = buildService();
    prisma.user.findUnique.mockResolvedValue(null);
    await expect(
      service.suspend('admin-1', 'ghost', { reason: 'nope' }),
    ).rejects.toMatchObject({ code: 'USER_NOT_FOUND' });
  });

  it('lifts a suspension and audits it', async () => {
    const { service, prisma, audit } = buildService();
    prisma.user.findUnique.mockResolvedValue({
      id: 'user-2',
      suspendedAt: new Date(),
    });

    const result = await service.unsuspend('admin-1', 'user-2');

    expect(result).toEqual({ id: 'user-2', suspended: false });
    expect(prisma.user.update).toHaveBeenCalledWith(
      expect.objectContaining({
        data: { suspendedAt: null, suspendedUntil: null, suspensionReason: null },
      }),
    );
    expect(audit.record).toHaveBeenCalledWith(
      expect.objectContaining({ action: 'admin.user_unsuspended' }),
    );
  });

  it('refuses to unsuspend an active account', async () => {
    const { service, prisma } = buildService();
    prisma.user.findUnique.mockResolvedValue({ id: 'user-2', suspendedAt: null });
    await expect(service.unsuspend('admin-1', 'user-2')).rejects.toMatchObject({
      code: 'NOT_SUSPENDED',
    });
  });

  it('filters the account list by suspension state', async () => {
    const { service, prisma } = buildService();
    await service.users({ limit: 20, status: 'suspended' });
    expect(prisma.user.findMany).toHaveBeenCalledWith(
      expect.objectContaining({ where: { suspendedAt: { not: null } } }),
    );
    await service.users({ limit: 20, status: 'active' });
    expect(prisma.user.findMany).toHaveBeenLastCalledWith(
      expect.objectContaining({ where: { suspendedAt: null } }),
    );
  });
});
