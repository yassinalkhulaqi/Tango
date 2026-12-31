import { ApiError } from '../../common/api-error';
import { ProgressService } from './progress.service';

function buildService() {
  const prisma = {
    course: {
      findFirst: jest.fn().mockResolvedValue({ id: 'course-1' }),
      findUnique: jest.fn().mockResolvedValue({ id: 'course-1', published: true }),
    },
    enrollment: {
      upsert: jest.fn().mockResolvedValue({ id: 'enroll-1' }),
      findUnique: jest.fn().mockResolvedValue({ status: 'ACTIVE' }),
      updateMany: jest.fn().mockResolvedValue({ count: 1 }),
      count: jest.fn().mockResolvedValue(2),
    },
    lesson: {
      findUnique: jest.fn().mockResolvedValue({
        id: 'lesson-1',
        title: 'Variables',
        xpReward: 20,
        module: { courseId: 'course-1' },
      }),
      count: jest.fn().mockResolvedValue(2),
    },
    lessonProgress: {
      findUnique: jest.fn().mockResolvedValue(null),
      upsert: jest.fn().mockResolvedValue({}),
      count: jest.fn().mockResolvedValue(1),
    },
    quizAttempt: { count: jest.fn().mockResolvedValue(3) },
    user: {
      findUnique: jest.fn().mockResolvedValue({
        xp: 500,
        level: 3,
        streakCount: 4,
        longestStreak: 9,
      }),
    },
    xPTransaction: {
      aggregate: jest.fn().mockResolvedValue({ _sum: { amount: 60 } }),
    },
    dailyQuest: {
      findUnique: jest.fn().mockResolvedValue(null),
      upsert: jest.fn().mockResolvedValue({}),
    },
    notification: { create: jest.fn().mockResolvedValue({}) },
    $executeRaw: jest.fn().mockResolvedValue(1),
  };
  // Interactive-transaction mock: run the callback against the same stubs.
  (prisma as Record<string, unknown>).$transaction = jest.fn(
    async (callback: (tx: typeof prisma) => Promise<unknown>) =>
      callback(prisma),
  );
  const xp = {
    award: jest
      .fn()
      .mockResolvedValue({ xp: 520, level: 3, awarded: true }),
  };
  const streaks = { checkIn: jest.fn().mockResolvedValue({ streakCount: 5 }) };
  const achievements = {
    evaluate: jest.fn().mockResolvedValue({ evaluated: 0, unlocked: [] }),
  };
  const notifications = { create: jest.fn().mockResolvedValue({}) };
  const service = new ProgressService(
    prisma as never,
    xp as never,
    streaks as never,
    achievements as never,
    notifications as never,
  );
  return { service, prisma, xp, streaks, achievements, notifications };
}

describe('ProgressService', () => {
  it('enrolls only in a published course and upserts the enrollment', async () => {
    const { service, prisma } = buildService();
    await service.enroll('user-1', { slug: 'flutter-basics' });

    expect(prisma.course.findFirst).toHaveBeenCalledWith({
      where: { slug: 'flutter-basics', published: true },
      select: { id: true },
    });
    expect(prisma.enrollment.upsert).toHaveBeenCalledWith(
      expect.objectContaining({
        where: { userId_courseId: { userId: 'user-1', courseId: 'course-1' } },
      }),
    );
  });

  it('throws when the enrollment target is missing', async () => {
    const { service, prisma } = buildService();
    prisma.course.findFirst.mockResolvedValueOnce(null);
    await expect(service.enroll('user-1', { slug: 'missing' })).rejects.toBeInstanceOf(
      ApiError,
    );
  });

  it('awards XP and advances quests only on first completion', async () => {
    const { service, prisma, xp } = buildService();
    const result = await service.completeLesson('user-1', 'lesson-1', {});

    expect(result.xpAwarded).toBe(20);
    expect(xp.award).toHaveBeenCalledWith(
      'user-1',
      20,
      'LESSON_COMPLETE',
      'lesson-1',
      expect.stringContaining('Variables'),
    );
    expect(prisma.dailyQuest.upsert).toHaveBeenCalledTimes(2);
  });

  it('does not re-award XP when the lesson was already completed', async () => {
    const { service, prisma, xp } = buildService();
    prisma.lessonProgress.findUnique.mockResolvedValueOnce({
      completed: true,
      completedAt: new Date(),
    });

    const result = await service.completeLesson('user-1', 'lesson-1', {});
    expect(result.xpAwarded).toBe(0);
    expect(xp.award).not.toHaveBeenCalled();
  });

  it('completes the enrollment and emits a notification at 100 percent', async () => {
    const { service, prisma, xp, notifications } = buildService();
    prisma.lessonProgress.count.mockResolvedValue(2);

    await service.completeLesson('user-1', 'lesson-1', {});
    expect(prisma.enrollment.updateMany).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({ progressPercent: 100 }),
      }),
    );
    expect(xp.award).toHaveBeenCalledWith(
      'user-1',
      100,
      'COURSE_COMPLETE',
      'course-1',
      'Course completed',
    );
    expect(notifications.create).toHaveBeenCalled();
  });

  it('returns a computed overview with weekly XP', async () => {
    const { service } = buildService();
    const overview = await service.overview('user-1');

    expect(overview).toMatchObject({
      xp: 500,
      level: 3,
      activeCourses: 2,
      completedLessons: 1,
      passedQuizzes: 3,
      weeklyXp: 60,
    });
    expect(overview.computedLevel).toBeGreaterThan(0);
  });

  it('rejects an unpublished course in courseProgress', async () => {
    const { service, prisma } = buildService();
    prisma.course.findUnique.mockResolvedValueOnce({
      id: 'course-1',
      published: false,
    });
    await expect(service.courseProgress('user-1', 'draft')).rejects.toBeInstanceOf(
      ApiError,
    );
  });
});
