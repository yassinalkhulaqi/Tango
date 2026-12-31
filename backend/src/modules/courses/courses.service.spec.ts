import { ApiError } from '../../common/api-error';
import { CoursesService } from './courses.service';

const course = {
  id: 'course-1',
  slug: 'flutter-basics',
  title: 'Flutter Basics',
  published: true,
  category: { id: 'cat-1', slug: 'mobile' },
  _count: { modules: 2, enrollments: 5 },
};

function buildService() {
  const prisma = {
    course: {
      findMany: jest.fn().mockResolvedValue([course]),
      findUnique: jest.fn().mockResolvedValue(course),
    },
    category: { findMany: jest.fn().mockResolvedValue([]) },
    module: { findMany: jest.fn().mockResolvedValue([]) },
    lesson: { findMany: jest.fn().mockResolvedValue([]) },
  };
  return { service: new CoursesService(prisma as never), prisma };
}

describe('CoursesService', () => {
  it('lists only published courses with published-ordered pagination', async () => {
    const { service, prisma } = buildService();
    const result = await service.list({ limit: 20 });

    expect(prisma.course.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: expect.objectContaining({ published: true }),
        orderBy: [{ featured: 'desc' }, { createdAt: 'desc' }, { id: 'asc' }],
      }),
    );
    expect(result.data).toHaveLength(1);
    expect(result.meta.hasMore).toBe(false);
  });

  it('adds an aggregated lessonCount per course without N+1 queries', async () => {
    const { service, prisma } = buildService();
    prisma.module.findMany.mockResolvedValueOnce([
      { courseId: 'course-1', _count: { lessons: 3 } },
      { courseId: 'course-1', _count: { lessons: 4 } },
    ]);

    const result = await service.list({ limit: 20 });

    expect(result.data[0].lessonCount).toBe(7);
    // One grouped module query for the page, not one per course.
    expect(prisma.module.findMany).toHaveBeenCalledTimes(1);
    expect(prisma.module.findMany.mock.calls[0][0]).toMatchObject({
      where: { courseId: { in: ['course-1'] } },
      select: { courseId: true, _count: { select: { lessons: true } } },
    });
  });

  it('maps category, level, featured and search filters into the query', async () => {
    const { service, prisma } = buildService();
    await service.list({
      limit: 10,
      category: 'mobile',
      level: 'BEGINNER' as never,
      featured: 'true',
      q: 'flutter',
    });

    const args = prisma.course.findMany.mock.calls[0][0];
    expect(args.where.category).toEqual({ slug: 'mobile' });
    expect(args.where.level).toBe('BEGINNER');
    expect(args.where.featured).toBe(true);
    expect(args.where.OR).toHaveLength(2);
  });

  it('computes hasMore and the next cursor from an over-fetched page', async () => {
    const { service, prisma } = buildService();
    const rows = [
      { ...course, id: 'a' },
      { ...course, id: 'b' },
    ];
    prisma.course.findMany.mockResolvedValueOnce(rows);

    const result = await service.list({ limit: 1 });
    expect(result.data).toHaveLength(1);
    expect(result.meta.hasMore).toBe(true);
    expect(result.meta.nextCursor).toBe('a');
  });

  it('passes a cursor with skip to avoid repeating the anchor row', async () => {
    const { service, prisma } = buildService();
    await service.list({ limit: 5, cursor: 'course-1' });
    expect(prisma.course.findMany).toHaveBeenCalledWith(
      expect.objectContaining({ cursor: { id: 'course-1' }, skip: 1 }),
    );
  });

  it('paginates categories by sort order', async () => {
    const { service, prisma } = buildService();
    await service.categories({ limit: 5 });
    expect(prisma.category.findMany).toHaveBeenCalledWith(
      expect.objectContaining({ orderBy: [{ sortOrder: 'asc' }, { id: 'asc' }] }),
    );
  });

  it('rejects a missing or unpublished course slug', async () => {
    const { service, prisma } = buildService();
    prisma.course.findUnique.mockResolvedValueOnce(null);
    await expect(service.findBySlug('missing')).rejects.toMatchObject({
      code: 'COURSE_NOT_FOUND',
    });

    prisma.course.findUnique.mockResolvedValueOnce({ ...course, published: false });
    await expect(service.modules('draft', { limit: 20 })).rejects.toBeInstanceOf(
      ApiError,
    );
  });

  it('scopes modules and lessons to the resolved course', async () => {
    const { service, prisma } = buildService();
    await service.modules('flutter-basics', { limit: 10 });
    expect(prisma.module.findMany).toHaveBeenCalledWith(
      expect.objectContaining({ where: { courseId: 'course-1' } }),
    );

    await service.lessons('flutter-basics', { limit: 10, moduleId: 'mod-1' });
    expect(prisma.lesson.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: { module: { courseId: 'course-1' }, moduleId: 'mod-1' },
      }),
    );
  });
});
