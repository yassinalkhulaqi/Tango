import { ReviewService } from './review.service';

function buildService() {
  const prisma = {
    reviewItem: {
      findUnique: jest.fn().mockResolvedValue(null),
      upsert: jest.fn().mockImplementation(async ({ create }: any) => ({
        id: 'item-1',
        ...create,
      })),
      findMany: jest.fn().mockResolvedValue([]),
      count: jest.fn().mockResolvedValue(0),
      findFirst: jest.fn().mockResolvedValue(null),
      update: jest.fn().mockImplementation(async ({ data }: any) => ({
        id: 'item-1',
        ...data,
      })),
    },
  };
  return { service: new ReviewService(prisma as never), prisma };
}

describe('ReviewService', () => {
  it('enqueues a missed question as due now', async () => {
    const { service, prisma } = buildService();

    await service.recordAnswer('user-1', 'quiz-1', 'q1', false);

    const create = prisma.reviewItem.upsert.mock.calls[0][0].create;
    expect(create).toMatchObject({
      userId: 'user-1',
      quizId: 'quiz-1',
      questionId: 'q1',
      intervalDays: 1,
      repetitions: 0,
      lapses: 1,
    });
    expect(create.dueAt.getTime()).toBeGreaterThan(Date.now());
  });

  it('ignores a correct answer for a question never missed', async () => {
    const { service, prisma } = buildService();

    const result = await service.recordAnswer('user-1', 'quiz-1', 'q1', true);

    expect(result).toBeNull();
    expect(prisma.reviewItem.upsert).not.toHaveBeenCalled();
  });

  it('advances an existing entry on a correct answer', async () => {
    const { service, prisma } = buildService();
    prisma.reviewItem.findUnique.mockResolvedValueOnce({
      intervalDays: 3,
      ease: 2.5,
      repetitions: 2,
      lapses: 1,
    });

    await service.recordAnswer('user-1', 'quiz-1', 'q1', true);

    const update = prisma.reviewItem.upsert.mock.calls[0][0].update;
    expect(update.repetitions).toBe(3);
    expect(update.intervalDays).toBeGreaterThan(3);
  });

  it('resets an existing entry on a wrong answer', async () => {
    const { service, prisma } = buildService();
    prisma.reviewItem.findUnique.mockResolvedValueOnce({
      intervalDays: 20,
      ease: 2.5,
      repetitions: 4,
      lapses: 0,
    });

    await service.recordAnswer('user-1', 'quiz-1', 'q1', false);

    const update = prisma.reviewItem.upsert.mock.calls[0][0].update;
    expect(update).toMatchObject({ intervalDays: 1, repetitions: 0, lapses: 1 });
  });

  it('lists only due items with question content', async () => {
    const { service, prisma } = buildService();

    await service.due('user-1', { limit: 10 });

    const call = prisma.reviewItem.findMany.mock.calls[0][0];
    expect(call.where.userId).toBe('user-1');
    expect(call.where.dueAt.lte).toBeInstanceOf(Date);
    expect(call.include.question).toBeDefined();
    expect(call.include.quiz).toBeDefined();
  });

  it('reports due and total counts', async () => {
    const { service, prisma } = buildService();
    prisma.reviewItem.count.mockResolvedValueOnce(2).mockResolvedValueOnce(7);

    expect(await service.stats('user-1')).toEqual({ due: 2, total: 7 });
  });

  it('answers an own item and reschedules it', async () => {
    const { service, prisma } = buildService();
    prisma.reviewItem.findFirst.mockResolvedValueOnce({
      id: 'item-1',
      intervalDays: 1,
      ease: 2.6,
      repetitions: 1,
      lapses: 0,
    });

    const result = await service.answer('user-1', 'item-1', { correct: true });

    expect(prisma.reviewItem.findFirst).toHaveBeenCalledWith({
      where: { id: 'item-1', userId: 'user-1' },
    });
    expect(result.repetitions).toBe(2);
    expect(result.intervalDays).toBe(3);
  });

  it('refuses to answer someone else\'s item', async () => {
    const { service } = buildService();
    await expect(
      service.answer('user-1', 'item-x', { correct: true }),
    ).rejects.toMatchObject({ code: 'REVIEW_ITEM_NOT_FOUND' });
  });
});
