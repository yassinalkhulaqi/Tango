import { HttpStatus } from '@nestjs/common';
import { Prisma, XPReason } from '@prisma/client';
import { ApiError } from '../../common/api-error';
import { XpService } from './xp.service';

function buildService() {
  const prisma = {
    user: {
      findUnique: jest.fn().mockResolvedValue({ xp: 950 }),
      update: jest.fn().mockResolvedValue({ xp: 1000, level: 4 }),
    },
    xPTransaction: {
      create: jest.fn().mockResolvedValue({ id: 'tx-1' }),
      findFirst: jest.fn().mockResolvedValue(null),
      findMany: jest.fn().mockResolvedValue([]),
      aggregate: jest
        .fn()
        .mockResolvedValueOnce({ _count: { _all: 7 } })
        .mockResolvedValueOnce({ _sum: { amount: 120 } })
        .mockResolvedValue({ _sum: { amount: 120 }, _count: { _all: 7 } }),
    },
    $transaction: jest.fn(),
  };
  // Interactive-transaction mock: run the callback against the same stubs.
  prisma.$transaction.mockImplementation(
    async (callback: (tx: typeof prisma) => Promise<unknown>) =>
      callback(prisma),
  );
  const leaderboard = { applyXp: jest.fn().mockResolvedValue(undefined) };
  return {
    service: new XpService(prisma as never, leaderboard as never),
    prisma,
    leaderboard,
  };
}

describe('XpService', () => {
  it('throws when awarding to a missing user', async () => {
    const { service, prisma } = buildService();
    prisma.user.findUnique.mockResolvedValueOnce(null);

    await expect(
      service.award('missing', 10, XPReason.LESSON_COMPLETE),
    ).rejects.toMatchObject({ code: 'USER_NOT_FOUND' });
    expect(prisma.xPTransaction.create).not.toHaveBeenCalled();
  });

  it('writes the new totals and the ledger entry in one transaction', async () => {
    const { service, prisma, leaderboard } = buildService();
    const result = await service.award(
      'user-1',
      50,
      XPReason.LESSON_COMPLETE,
      'lesson-1',
      'Lesson completed',
    );

    expect(result.xp).toBe(1000);
    expect(prisma.$transaction).toHaveBeenCalledTimes(1);
    expect(prisma.$transaction).toHaveBeenCalledWith(
      expect.any(Function),
      { isolationLevel: 'Serializable' },
    );
    expect(prisma.xPTransaction.create).toHaveBeenCalledWith({
      data: {
        userId: 'user-1',
        amount: 50,
        reason: XPReason.LESSON_COMPLETE,
        referenceId: 'lesson-1',
        description: 'Lesson completed',
      },
    });
    expect(leaderboard.applyXp).toHaveBeenCalledWith('user-1', 50);
  });

  it('does not award the same reference twice', async () => {
    const { service, prisma, leaderboard } = buildService();
    prisma.xPTransaction.findFirst.mockResolvedValueOnce({ id: 'prior' });
    prisma.user.findUnique.mockResolvedValueOnce({ xp: 1000, level: 4 });

    const result = await service.award(
      'user-1',
      50,
      XPReason.LESSON_COMPLETE,
      'lesson-1',
    );

    expect(result).toEqual({ xp: 1000, level: 4, awarded: false });
    expect(prisma.$transaction).toHaveBeenCalledTimes(1);
    expect(prisma.xPTransaction.create).not.toHaveBeenCalled();
    expect(leaderboard.applyXp).not.toHaveBeenCalled();
  });

  it('reports awarded:true after a successful credit', async () => {
    const { service } = buildService();
    const result = await service.award('user-1', 50, XPReason.QUIZ_PASS, 'q-1');
    expect(result.awarded).toBe(true);
  });

  it('treats a unique-index violation as a lost idempotency race, not an error', async () => {
    const { service, prisma, leaderboard } = buildService();
    prisma.xPTransaction.create.mockRejectedValueOnce(
      new Prisma.PrismaClientKnownRequestError('duplicate', {
        code: 'P2002',
        clientVersion: '5.22.0',
      }),
    );
    prisma.user.findUnique.mockResolvedValue({ xp: 120, level: 2 });

    const result = await service.award(
      'user-1',
      50,
      XPReason.QUIZ_PASS,
      'quiz-1',
    );

    expect(result).toEqual({ xp: 120, level: 2, awarded: false });
    expect(leaderboard.applyXp).not.toHaveBeenCalled();
  });

  it('retries a serialization failure and then awards once', async () => {
    const { service, prisma } = buildService();
    prisma.$transaction
      .mockRejectedValueOnce(
        new Prisma.PrismaClientKnownRequestError('conflict', {
          code: 'P2034',
          clientVersion: '5.22.0',
        }),
      )
      .mockImplementation(
        async (callback: (tx: typeof prisma) => Promise<unknown>) =>
          callback(prisma),
      );

    const result = await service.award(
      'user-1',
      20,
      XPReason.LESSON_COMPLETE,
      'lesson-9',
    );

    expect(result.awarded).toBe(true);
    expect(prisma.$transaction).toHaveBeenCalledTimes(2);
    expect(prisma.xPTransaction.create).toHaveBeenCalledTimes(1);
  });

  it('rethrows a non-retryable error', async () => {
    const { service, prisma } = buildService();
    prisma.$transaction.mockRejectedValueOnce(new Error('boom'));
    await expect(
      service.award('user-1', 10, XPReason.BONUS),
    ).rejects.toThrow('boom');
  });

  it('does not fail the award when the leaderboard cache is unavailable', async () => {
    const { service, leaderboard } = buildService();
    leaderboard.applyXp.mockRejectedValueOnce(new Error('redis down'));

    await expect(
      service.award('user-1', 10, XPReason.QUIZ_PASS),
    ).resolves.toMatchObject({ xp: 960 });
  });

  it('paginates the ledger newest-first with a cursor', async () => {
    const { service, prisma } = buildService();
    await service.ledger('user-1', { limit: 5, cursor: 'tx-0' });

    expect(prisma.xPTransaction.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: { userId: 'user-1' },
        cursor: { id: 'tx-0' },
        skip: 1,
        orderBy: [{ createdAt: 'desc' }, { id: 'asc' }],
      }),
    );
  });

  it('summarizes total, weekly XP and transaction count', async () => {
    const { service, prisma } = buildService();
    prisma.user.findUnique.mockResolvedValueOnce({ xp: 1500, level: 5 });

    const summary = await service.summary('user-1');
    expect(summary).toEqual({
      total: 1500,
      level: 5,
      earnedThisWeek: 120,
      transactions: 7,
    });
    const weeklyArgs = prisma.xPTransaction.aggregate.mock.calls[1][0];
    expect(weeklyArgs.where.createdAt.gte).toBeInstanceOf(Date);
  });

  it('reports a missing user as a not-found ApiError', async () => {
    const { service, prisma } = buildService();
    prisma.user.findUnique.mockResolvedValueOnce(null);
    const error = await service.award('missing', 1, XPReason.LESSON_COMPLETE).catch((e) => e);
    expect(error).toBeInstanceOf(ApiError);
    expect(error.getStatus()).toBe(HttpStatus.NOT_FOUND);
  });
});
