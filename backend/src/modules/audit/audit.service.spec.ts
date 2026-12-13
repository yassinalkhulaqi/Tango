import { requestContext } from '../../common/request-context';
import { AuditService } from './audit.service';
import { AuditActions } from './audit.constants';

function buildService() {
  const prisma = {
    auditLog: {
      create: jest.fn().mockResolvedValue({ id: 'audit-1' }),
      findMany: jest.fn().mockResolvedValue([]),
    },
  };
  return { service: new AuditService(prisma as never), prisma };
}

describe('AuditService', () => {
  it('persists an event with the ambient request id', async () => {
    const { service, prisma } = buildService();
    await requestContext.run({ requestId: 'req-42' }, () =>
      service.record({
        actorId: 'user-1',
        action: AuditActions.authLogin,
        targetType: 'user',
        targetId: 'user-1',
      }),
    );

    expect(prisma.auditLog.create).toHaveBeenCalledWith({
      data: expect.objectContaining({
        actorId: 'user-1',
        action: 'auth.login',
        targetType: 'user',
        targetId: 'user-1',
        metadata: {},
        requestId: 'req-42',
      }),
    });
  });

  it('writes anonymous events without an actor', async () => {
    const { service, prisma } = buildService();
    await service.record({ action: AuditActions.authLoginFailed });

    expect(prisma.auditLog.create.mock.calls[0][0].data).toMatchObject({
      actorId: null,
      requestId: null,
      metadata: {},
    });
  });

  it('never propagates a persistence failure to the caller', async () => {
    const { service, prisma } = buildService();
    prisma.auditLog.create.mockRejectedValueOnce(new Error('db down'));

    await expect(
      service.record({ action: AuditActions.authLogout, actorId: 'user-1' }),
    ).resolves.toBeUndefined();
  });

  it('lists with filters, a descending order and a cursor', async () => {
    const { service, prisma } = buildService();
    const rows = Array.from({ length: 3 }, (_, index) => ({
      id: `audit-${index}`,
      actorId: 'user-1',
      action: 'auth.login',
      targetType: 'user',
      targetId: 'user-1',
      metadata: {},
      requestId: null,
      createdAt: new Date(),
    }));
    prisma.auditLog.findMany.mockResolvedValueOnce(rows);

    const result = await service.list({
      limit: 2,
      cursor: 'audit-x',
      actorId: 'user-1',
      action: 'auth.login',
      from: '2026-01-01T00:00:00.000Z',
      to: '2026-02-01T00:00:00.000Z',
    });

    expect(prisma.auditLog.findMany).toHaveBeenCalledWith({
      where: {
        actorId: 'user-1',
        action: 'auth.login',
        createdAt: {
          gte: new Date('2026-01-01T00:00:00.000Z'),
          lte: new Date('2026-02-01T00:00:00.000Z'),
        },
      },
      orderBy: [{ createdAt: 'desc' }, { id: 'desc' }],
      take: 3,
      cursor: { id: 'audit-x' },
      skip: 1,
    });
    expect(result.data).toHaveLength(2);
    expect(result.meta).toEqual({ nextCursor: 'audit-1', hasMore: true });
  });

  it('lists everything by default with an empty filter', async () => {
    const { service, prisma } = buildService();
    const result = await service.list({ limit: 20 });

    expect(prisma.auditLog.findMany).toHaveBeenCalledWith(
      expect.objectContaining({ where: {}, take: 21 }),
    );
    expect(result.meta).toEqual({ nextCursor: null, hasMore: false });
  });
});
