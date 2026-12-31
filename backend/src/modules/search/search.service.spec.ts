import { SearchService } from './search.service';

function buildService() {
  const prisma = {
    course: {
      findMany: jest.fn().mockResolvedValue([
        {
          id: 'course-1',
          slug: 'flutter-basics',
          title: 'Flutter Basics',
          level: 'BEGINNER',
          thumbnailUrl: null,
          category: { name: 'Flutter' },
          _count: { modules: 3 },
        },
      ]),
    },
    lesson: {
      findMany: jest.fn().mockResolvedValue([
        {
          id: 'lesson-1',
          title: 'Widgets 101',
          estimatedMinutes: 8,
          xpReward: 20,
          module: {
            title: 'Foundations',
            course: { id: 'course-1', title: 'Flutter Basics' },
          },
        },
      ]),
    },
    user: {
      findMany: jest.fn().mockResolvedValue([
        {
          id: 'user-1',
          displayName: 'Flutter Fan',
          avatarUrl: null,
          level: 3,
          xp: 250,
        },
      ]),
    },
  };
  return { service: new SearchService(prisma as never), prisma };
}

describe('SearchService', () => {
  it('searches all three sections and maps them to a flat contract', async () => {
    const { service, prisma } = buildService();

    const result = await service.search({ q: '  flutter  ', limit: 5 });

    expect(result.query).toBe('flutter');
    expect(result.courses).toEqual([
      {
        id: 'course-1',
        slug: 'flutter-basics',
        title: 'Flutter Basics',
        level: 'BEGINNER',
        thumbnailUrl: null,
        category: 'Flutter',
        moduleCount: 3,
      },
    ]);
    expect(result.lessons).toEqual([
      {
        id: 'lesson-1',
        title: 'Widgets 101',
        estimatedMinutes: 8,
        xpReward: 20,
        moduleTitle: 'Foundations',
        courseId: 'course-1',
        courseTitle: 'Flutter Basics',
      },
    ]);
    expect(result.users).toEqual([
      {
        id: 'user-1',
        displayName: 'Flutter Fan',
        avatarUrl: null,
        level: 3,
        xp: 250,
      },
    ]);
    for (const call of [
      prisma.course.findMany.mock.calls[0][0],
      prisma.lesson.findMany.mock.calls[0][0],
      prisma.user.findMany.mock.calls[0][0],
    ]) {
      expect(call.take).toBe(5);
    }
  });

  it('only searches published courses and lessons of published courses', async () => {
    const { service, prisma } = buildService();

    await service.search({ q: 'flutter', limit: 5 });

    expect(prisma.course.findMany.mock.calls[0][0].where.published).toBe(true);
    expect(prisma.lesson.findMany.mock.calls[0][0].where.module).toEqual({
      course: { published: true },
    });
  });

  it('never exposes email or private fields for people', async () => {
    const { service, prisma } = buildService();

    await service.search({ q: 'flutter', limit: 5 });

    const select = prisma.user.findMany.mock.calls[0][0].select;
    expect(select).toEqual({
      id: true,
      displayName: true,
      avatarUrl: true,
      level: true,
      xp: true,
    });
    expect(select).not.toHaveProperty('email');
    expect(prisma.user.findMany.mock.calls[0][0].where).toEqual({
      displayName: { contains: 'flutter', mode: 'insensitive' },
    });
  });

  it('restricts the searched sections to the requested types', async () => {
    const { service, prisma } = buildService();

    const result = await service.search({
      q: 'flutter',
      limit: 5,
      types: ['users'],
    });

    expect(prisma.user.findMany).toHaveBeenCalled();
    expect(prisma.course.findMany).not.toHaveBeenCalled();
    expect(prisma.lesson.findMany).not.toHaveBeenCalled();
    expect(result.courses).toEqual([]);
    expect(result.lessons).toEqual([]);
  });

  it('defaults to five results per section and caps the limit at twenty', async () => {
    const { service, prisma } = buildService();

    await service.search({ q: 'flutter' } as never);
    expect(prisma.course.findMany.mock.calls[0][0].take).toBe(5);

    await service.search({ q: 'flutter', limit: 500 });
    expect(prisma.course.findMany.mock.calls[1][0].take).toBe(20);
  });

  it('orders every section deterministically', async () => {
    const { service, prisma } = buildService();

    await service.search({ q: 'flutter', limit: 5 });

    expect(prisma.course.findMany.mock.calls[0][0].orderBy).toEqual([
      { featured: 'desc' },
      { title: 'asc' },
      { id: 'asc' },
    ]);
    expect(prisma.lesson.findMany.mock.calls[0][0].orderBy).toEqual([
      { title: 'asc' },
      { id: 'asc' },
    ]);
    expect(prisma.user.findMany.mock.calls[0][0].orderBy).toEqual([
      { xp: 'desc' },
      { id: 'asc' },
    ]);
  });
});
