import { INestApplication, ValidationPipe } from '@nestjs/common';
import { ThrottlerStorage } from '@nestjs/throttler';
import { Test } from '@nestjs/testing';
import request from 'supertest';
import { AppModule } from '../src/app.module';
import { AllExceptionsFilter } from '../src/common/filters/all-exceptions.filter';
import { PrismaService } from '../src/prisma/prisma.service';

// Concurrency/idempotency tests against real PostgreSQL + Redis.
// Skipped automatically when no DATABASE_URL is provided.
if (process.env.DATABASE_URL) {
  process.env.NODE_ENV = 'test';
  process.env.JWT_ACCESS_SECRET ??= 'e2e-access-secret-not-for-production';
  process.env.JWT_REFRESH_SECRET ??= 'e2e-refresh-secret-not-for-production';
  process.env.CORS_ORIGINS ??= 'http://localhost:3000';
  process.env.BCRYPT_ROUNDS ??= '4';
  process.env.REDIS_ENABLED ??= 'true';
  process.env.REDIS_HOST ??= 'localhost';
  process.env.REDIS_PORT ??= '6379';
}

const describeInfra = process.env.DATABASE_URL ? describe : describe.skip;

// Deterministic IDs from prisma/seed.ts for the Flutter course.
const LESSON_ID = 'course-flutter-m1-l1';
const QUIZ_ID = 'quiz-flutter';
const CORRECT_ANSWERS = [
  { questionId: 'quiz-flutter-q1', optionId: 'quiz-flutter-q1-a2' },
  { questionId: 'quiz-flutter-q2', optionId: 'quiz-flutter-q2-a3' },
  { questionId: 'quiz-flutter-q3', optionId: 'quiz-flutter-q3-a2' },
];

describeInfra('XP / streak / quiz write idempotency under concurrency', () => {
  const email = `idem-${Date.now()}-${Math.random().toString(36).slice(2, 8)}@codebro.test`;
  const password = 'StrongPass123!';
  let app: INestApplication;
  let prisma: PrismaService;
  let accessToken = '';
  let userId = '';

  const http = () => request(app.getHttpServer());
  const api = (path: string) => `/api/v1${path}`;
  const authed = () => ({ Authorization: `Bearer ${accessToken}` });

  beforeAll(async () => {
    const moduleRef = await Test.createTestingModule({ imports: [AppModule] })
      .overrideProvider(ThrottlerStorage)
      .useValue({
        increment: async () => ({
          totalHits: 1,
          timeToExpire: 60,
          isBlocked: false,
          timeToBlockExpire: 0,
        }),
      })
      .compile();
    app = moduleRef.createNestApplication();
    app.setGlobalPrefix('api/v1');
    app.useGlobalPipes(
      new ValidationPipe({
        whitelist: true,
        forbidNonWhitelisted: true,
        transform: true,
      }),
    );
    app.useGlobalFilters(new AllExceptionsFilter());
    await app.init();
    prisma = app.get(PrismaService);

    const registered = await http()
      .post(api('/auth/register'))
      .send({ email, password, displayName: 'Idem Learner' })
      .expect(201);
    accessToken = registered.body.data.accessToken;
    userId = registered.body.data.user.id;
  });

  afterAll(async () => {
    if (prisma) {
      await prisma.user.deleteMany({ where: { email } });
    }
    await app?.close();
  });

  it('credits a lesson completion exactly once across parallel retries', async () => {
    const responses = await Promise.all(
      Array.from({ length: 3 }, () =>
        http()
          .post(api(`/progress/lessons/${LESSON_ID}/complete`))
          .set(authed())
          .send({}),
      ),
    );

    for (const response of responses) {
      expect([200, 201]).toContain(response.status);
    }

    const lessonXp = await prisma.xPTransaction.findMany({
      where: { userId, reason: 'LESSON_COMPLETE', referenceId: LESSON_ID },
    });
    expect(lessonXp).toHaveLength(1);
    expect(lessonXp[0].amount).toBe(20);
  });

  it('credits the daily check-in exactly once across parallel retries', async () => {
    const responses = await Promise.all(
      Array.from({ length: 3 }, () =>
        http().post(api('/streaks/check-in')).set(authed()),
      ),
    );

    for (const response of responses) {
      expect([200, 201]).toContain(response.status);
    }

    const checkinXp = await prisma.xPTransaction.findMany({
      where: { userId, reason: 'STREAK_CHECK_IN' },
    });
    // The lesson-completion scenario above already triggered one check-in;
    // this scenario must not add a second one for the same UTC day.
    expect(checkinXp).toHaveLength(1);
    expect(checkinXp[0].referenceId).toMatch(/^checkin:\d{4}-\d{2}-\d{2}$/);
  });

  it('credits a first quiz pass exactly once across parallel duplicate submits', async () => {
    const responses = await Promise.all(
      Array.from({ length: 3 }, () =>
        http()
          .post(api(`/quizzes/${QUIZ_ID}/attempts`))
          .set(authed())
          .send({ answers: CORRECT_ANSWERS }),
      ),
    );

    for (const response of responses) {
      expect([200, 201]).toContain(response.status);
    }

    // Exactly one response reports the XP reward; the duplicates are no-ops
    // for XP even though every submission is recorded as an attempt.
    const rewarded = responses
      .map((r) => r.body?.data?.xpAwarded ?? 0)
      .filter((xp: number) => xp > 0);
    expect(rewarded).toHaveLength(1);
    expect(rewarded[0]).toBe(50);

    const quizXp = await prisma.xPTransaction.findMany({
      where: { userId, reason: 'QUIZ_PASS', referenceId: QUIZ_ID },
    });
    expect(quizXp).toHaveLength(1);
    expect(quizXp[0].amount).toBe(50);

    // Graded detail is returned after submit so the client can review mistakes.
    const graded = responses[0].body?.data;
    expect(graded.results).toHaveLength(3);
    for (const item of graded.results) {
      expect(item.questionId).toEqual(expect.any(String));
      expect(item.correctOptionId).toEqual(expect.any(String));
      expect(item.options).toEqual(expect.any(Array));
      for (const option of item.options) {
        expect(option).toHaveProperty('isCorrect');
      }
    }
    // The seeded Flutter quiz carries explanations; they are revealed here.
    expect(graded.results[0].explanation).toEqual(expect.any(String));
  });

  it('withholds explanations and correctness from the pre-submit quiz payload', async () => {
    const response = await http()
      .get(api(`/quizzes/${QUIZ_ID}`))
      .set(authed())
      .expect(200);

    const quiz = response.body.data;
    expect(quiz.questions).toHaveLength(3);
    for (const question of quiz.questions) {
      expect(question).not.toHaveProperty('explanation');
      for (const option of question.options) {
        expect(option).not.toHaveProperty('isCorrect');
      }
    }
  });

  it('pays the STREAK daily quest reward exactly once with a day-scoped key', async () => {
    const questRewards = await prisma.xPTransaction.findMany({
      where: { userId, reason: 'DAILY_QUEST' },
    });
    const streakRewards = questRewards.filter((row) =>
      row.referenceId?.startsWith('quest:STREAK:'),
    );
    expect(streakRewards).toHaveLength(1);
    expect(streakRewards[0].referenceId).toMatch(
      /^quest:STREAK:\d{4}-\d{2}-\d{2}$/,
    );
  });

  it('keeps the user XP balance equal to the sum of ledger entries', async () => {
    const user = await prisma.user.findUnique({
      where: { email },
      select: { id: true, xp: true },
    });
    expect(user).not.toBeNull();

    const ledger = await prisma.xPTransaction.findMany({
      where: { userId: user!.id },
      select: { amount: true },
    });
    const sum = ledger.reduce((total, row) => total + row.amount, 0);
    expect(user!.xp).toBe(sum);

    // The lesson progress row exists for this user (explicit ownership check).
    const progress = await prisma.lessonProgress.findUnique({
      where: {
        userId_lessonId: { userId: user!.id, lessonId: LESSON_ID },
      },
    });
    expect(progress?.completed).toBe(true);
  });
});
