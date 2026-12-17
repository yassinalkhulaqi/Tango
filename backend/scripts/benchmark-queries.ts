/* eslint-disable no-console */
import { PrismaClient } from '@prisma/client';

// Representative hot-path queries, timed against the seeded database.
// Usage: DATABASE_URL=... ts-node scripts/benchmark-queries.ts [iterations]
const prisma = new PrismaClient();
const iterations = Number(process.argv[2] ?? 25);

interface Sample {
  name: string;
  sql: string;
  run: () => Promise<unknown>;
}

async function main(): Promise<void> {
  const user = await prisma.user.findFirst({ orderBy: { createdAt: 'asc' } });
  const course = await prisma.course.findFirst({ where: { published: true } });
  if (!user || !course) {
    throw new Error('Seed the database before benchmarking');
  }
  const userId = user.id;

  const samples: Sample[] = [
    {
      name: 'course catalogue page',
      sql: 'Course[published] ORDER BY createdAt, take 20 + category',
      run: () =>
        prisma.course.findMany({
          where: { published: true },
          take: 20,
          orderBy: [{ createdAt: 'desc' }, { id: 'asc' }],
          include: { category: true },
        }),
    },
    {
      name: 'course detail (modules + lessons)',
      sql: 'Course[slug] + Module[] + Lesson[]',
      run: () =>
        prisma.course.findUnique({
          where: { id: course.id },
          include: {
            modules: {
              orderBy: { order: 'asc' },
              include: { lessons: { orderBy: { order: 'asc' } } },
            },
          },
        }),
    },
    {
      name: 'lesson progress for a user',
      sql: 'LessonProgress[userId]',
      run: () => prisma.lessonProgress.findMany({ where: { userId } }),
    },
    {
      name: 'XP aggregate',
      sql: 'XPTransaction[userId] aggregate',
      run: () => prisma.xPTransaction.aggregate({ where: { userId }, _sum: { amount: true } }),
    },
    {
      name: 'global leaderboard top 50',
      sql: 'User ORDER BY xp DESC take 50',
      run: () =>
        prisma.user.findMany({
          take: 50,
          orderBy: [{ xp: 'desc' }, { id: 'asc' }],
          select: { id: true, displayName: true, xp: true, level: true },
        }),
    },
    {
      name: 'notifications page',
      sql: 'Notification[userId] ORDER BY read, createdAt take 20',
      run: () =>
        prisma.notification.findMany({
          where: { userId },
          take: 20,
          orderBy: [{ read: 'asc' }, { createdAt: 'desc' }, { id: 'asc' }],
        }),
    },
    {
      name: 'social feed page',
      sql: 'SocialPost take 20 + author + counts + viewer likes',
      run: () =>
        prisma.socialPost.findMany({
          take: 20,
          orderBy: [{ createdAt: 'desc' }, { id: 'asc' }],
          include: {
            author: { select: { id: true, displayName: true } },
            _count: { select: { likes: true, comments: true } },
            likes: { where: { userId }, select: { id: true } },
          },
        }),
    },
    {
      name: 'achievement counters (one round trip)',
      sql: '5 parallel counts for a user',
      run: () =>
        Promise.all([
          prisma.lessonProgress.count({ where: { userId, completed: true } }),
          prisma.quizAttempt.count({ where: { userId, passed: true } }),
          prisma.enrollment.count({ where: { userId, status: 'COMPLETED' } }),
          prisma.friendship.count({ where: { userId } }),
          prisma.socialPost.count({ where: { authorId: userId } }),
        ]),
    },
  ];

  const rows: Array<{ name: string; p50: number; p95: number; sql: string }> = [];
  for (const sample of samples) {
    const timings: number[] = [];
    for (let i = 0; i < iterations; i++) {
      const started = process.hrtime.bigint();
      await sample.run();
      timings.push(Number(process.hrtime.bigint() - started) / 1e6);
    }
    timings.sort((a, b) => a - b);
    const pick = (q: number) => timings[Math.min(timings.length - 1, Math.floor(q * timings.length))];
    rows.push({ name: sample.name, p50: pick(0.5), p95: pick(0.95), sql: sample.sql });
  }

  console.log(`| Query | p50 (ms) | p95 (ms) | Shape |`);
  console.log(`|---|---|---|---|`);
  for (const row of rows) {
    console.log(
      `| ${row.name} | ${row.p50.toFixed(2)} | ${row.p95.toFixed(2)} | \`${row.sql}\` |`,
    );
  }
}

main()
  .catch((error) => {
    console.error(error);
    process.exitCode = 1;
  })
  .finally(() => prisma.$disconnect());
