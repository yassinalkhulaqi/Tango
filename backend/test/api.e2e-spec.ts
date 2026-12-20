import { INestApplication, ValidationPipe } from '@nestjs/common';
import { ThrottlerStorage } from '@nestjs/throttler';
import { Test } from '@nestjs/testing';
import request from 'supertest';
import { rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { AppModule } from '../src/app.module';
import { AllExceptionsFilter } from '../src/common/filters/all-exceptions.filter';
import { PrismaService } from '../src/prisma/prisma.service';
import { base32Decode, totpCode } from '../src/modules/auth/totp';

// Real-infrastructure e2e: PostgreSQL + Redis must be reachable.
// Skipped automatically when no database URL is provided.
if (process.env.DATABASE_URL) {
  process.env.NODE_ENV = 'test';
  process.env.JWT_ACCESS_SECRET ??= 'e2e-access-secret-not-for-production';
  process.env.JWT_REFRESH_SECRET ??= 'e2e-refresh-secret-not-for-production';
  process.env.CORS_ORIGINS ??= 'http://localhost:3000';
  process.env.BCRYPT_ROUNDS ??= '4';
  process.env.REDIS_ENABLED ??= 'true';
  process.env.REDIS_HOST ??= 'localhost';
  process.env.REDIS_PORT ??= '6379';
  process.env.PASSWORD_RESET_RETURN_TOKEN = 'true';
  process.env.EMAIL_VERIFICATION_RETURN_TOKEN = 'true';
  process.env.UPLOAD_DIR ??= join(tmpdir(), `codebro-e2e-uploads-${process.pid}`);
  process.env.MFA_ENCRYPTION_KEY ??=
    'MDEyMzQ1Njc4OWFiY2RlZjAxMjM0NTY3ODlhYmNkZWY=';
}

const describeInfra = process.env.DATABASE_URL ? describe : describe.skip;

describeInfra('API e2e (real PostgreSQL + Redis)', () => {
  const email = `e2e-${Date.now()}@codebro.test`;
  const password = 'StrongPass123!';
  let app: INestApplication;
  let prisma: PrismaService;
  let accessToken = '';
  let refreshToken = '';
  let mfaSecret = '';
  let mfaToken = '';

  const http = () => request(app.getHttpServer());
  const api = (path: string) => `/api/v1${path}`;
  const authed = () => ({ Authorization: `Bearer ${accessToken}` });

  let uploadDir = '';

  beforeAll(async () => {
    uploadDir = process.env.UPLOAD_DIR!;
    // Rate limits are exercised by the unit specs; the e2e suite makes many
    // auth calls in a few seconds and would trip the 5/min login window.
    const moduleRef = await Test.createTestingModule({
      imports: [AppModule],
    })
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
  });

  afterAll(async () => {
    if (prisma) {
      await prisma.user.deleteMany({ where: { email } });
    }
    await app?.close();
    if (uploadDir) await rm(uploadDir, { recursive: true, force: true });
  });

  it('serves liveness and readiness probes', async () => {
    await http().get(api('/health/live')).expect(200);
    const ready = await http().get(api('/health/ready')).expect(200);
    expect(ready.body.data.database).toBe(true);
    const full = await http().get(api('/health')).expect(200);
    expect(full.body.data).toMatchObject({ status: 'ok', database: true });
  });

  it('exposes Prometheus metrics without sensitive labels', async () => {
    await http().get(api('/courses')).expect(401);
    const response = await http().get(api('/metrics')).expect(200);
    expect(response.text).toContain('# TYPE http_requests_total counter');
    expect(response.text).toContain('http_requests_total{');
    expect(response.text).toContain('process_uptime_seconds');
    expect(response.text).not.toContain(email);
  });

  it('registers a user against the real database', async () => {
    const response = await http()
      .post(api('/auth/register'))
      .send({ email, password, displayName: 'E2E Learner' })
      .expect(201);
    accessToken = response.body.data.accessToken;
    refreshToken = response.body.data.refreshToken;
    expect(accessToken).toEqual(expect.any(String));
    expect(response.body.data.user.email).toBe(email);
    expect(response.body.data.user).not.toHaveProperty('passwordHash');
  });

  it('returns the authenticated user', async () => {
    const response = await http().get(api('/auth/me')).set(authed()).expect(200);
    expect(response.body.data.email).toBe(email);
  });

  it('verifies the email with a single-use token', async () => {
    const before = await http()
      .get(api('/auth/email/status'))
      .set(authed())
      .expect(200);
    expect(before.body.data).toEqual({ email, verified: false });

    const requested = await http()
      .post(api('/auth/email/verification/request'))
      .set(authed())
      .expect(200);
    const token = requested.body.data.verificationToken;
    expect(token).toMatch(/^[0-9a-f]{64}$/);

    await http()
      .post(api('/auth/email/verify'))
      .send({ token })
      .expect(200);

    await http()
      .post(api('/auth/email/verify'))
      .send({ token })
      .expect(400);

    const after = await http()
      .get(api('/auth/email/status'))
      .set(authed())
      .expect(200);
    expect(after.body.data.verified).toBe(true);

    const again = await http()
      .post(api('/auth/email/verification/request'))
      .set(authed())
      .expect(200);
    expect(again.body.data.alreadyVerified).toBe(true);
  });

  it('rejects anonymous access with the error envelope', async () => {
    const response = await http().get(api('/auth/me')).expect(401);
    expect(response.body.error.code).toBe('UNAUTHENTICATED');
  });

  it('lists the seeded course catalogue', async () => {
    const response = await http().get(api('/courses')).set(authed()).expect(200);
    expect(Array.isArray(response.body.data)).toBe(true);
    expect(response.body.data.length).toBeGreaterThan(0);
    expect(response.body.meta).toEqual(expect.objectContaining({ hasMore: expect.any(Boolean) }));
  });

  it('searches courses, lessons and people in one request', async () => {
    const catalogue = await http().get(api('/courses')).set(authed()).expect(200);
    const course = catalogue.body.data[0] as { id: string; title: string };
    const term = course.title.split(' ')[0];

    const response = await http()
      .get(api(`/search?q=${encodeURIComponent(term)}`))
      .set(authed())
      .expect(200);
    expect(response.body.data.query).toBe(term);
    expect(response.body.data.courses.map((row: { id: string }) => row.id)).toContain(
      course.id,
    );
    expect(Array.isArray(response.body.data.lessons)).toBe(true);
    expect(Array.isArray(response.body.data.users)).toBe(true);
    expect(JSON.stringify(response.body.data.users)).not.toContain('@');

    const usersOnly = await http()
      .get(api(`/search?q=${encodeURIComponent(term)}&types=users`))
      .set(authed())
      .expect(200);
    expect(usersOnly.body.data.courses).toEqual([]);

    await http().get(api('/search?q=a')).set(authed()).expect(400);
    await http().get(api('/search?q=test')).expect(401);
  });

  it('enrolls, completes a lesson and awards XP', async () => {
    const course = await prisma.course.findFirstOrThrow({
      where: { published: true },
      include: { modules: { include: { lessons: true } } },
    });
    const lesson = course.modules.flatMap((module) => module.lessons)[0];
    expect(lesson).toBeDefined();

    await http()
      .post(api('/progress/enroll'))
      .set(authed())
      .send({ slug: course.slug })
      .expect(200);

    const completed = await http()
      .post(api(`/progress/lessons/${lesson.id}/complete`))
      .set(authed())
      .send({})
      .expect(200);
    expect(completed.body.data).toBeDefined();

    const summary = await http().get(api('/xp/summary')).set(authed()).expect(200);
    expect(summary.body.data).toBeDefined();

    const overall = await http()
      .get(api('/progress/overall'))
      .set(authed())
      .expect(200);
    expect(overall.body.data).toBeDefined();
  });

  it('serves leaderboards from PostgreSQL/Redis', async () => {
    const response = await http()
      .get(api('/leaderboard?period=allTime'))
      .set(authed())
      .expect(200);
    expect(response.body.data).toBeDefined();
    await http().get(api('/leaderboard/me')).set(authed()).expect(200);
  });

  it('rotates refresh tokens and detects reuse', async () => {
    const rotated = await http()
      .post(api('/auth/refresh'))
      .send({ refreshToken })
      .expect(200);
    const nextRefresh = rotated.body.data.refreshToken;
    expect(nextRefresh).not.toBe(refreshToken);

    const reused = await http()
      .post(api('/auth/refresh'))
      .send({ refreshToken })
      .expect(401);
    expect(reused.body.error.code).toBe('INVALID_REFRESH_TOKEN');

    // Reuse revoked the family, including the newly rotated token.
    await http()
      .post(api('/auth/refresh'))
      .send({ refreshToken: nextRefresh })
      .expect(401);

    const login = await http()
      .post(api('/auth/login'))
      .send({ email, password })
      .expect(200);
    accessToken = login.body.data.accessToken;
    refreshToken = login.body.data.refreshToken;
  });

  it('resets a password with a single-use token', async () => {
    const forgot = await http()
      .post(api('/auth/forgot-password'))
      .send({ email })
      .expect(200);
    const resetToken = forgot.body.data.resetToken;
    expect(resetToken).toEqual(expect.any(String));

    const newPassword = 'EvenStronger456!';
    await http()
      .post(api('/auth/reset-password'))
      .send({ token: resetToken, password: newPassword })
      .expect(200);
    await http()
      .post(api('/auth/reset-password'))
      .send({ token: resetToken, password: 'Another789!' })
      .expect(400);

    const login = await http()
      .post(api('/auth/login'))
      .send({ email, password: newPassword })
      .expect(200);
    accessToken = login.body.data.accessToken;
    refreshToken = login.body.data.refreshToken;
  });

  it('enrolls MFA, then requires and completes a challenge at login', async () => {
    const enrolled = await http()
      .post(api('/auth/mfa/enroll'))
      .set(authed())
      .expect(200);
    mfaSecret = enrolled.body.data.secret;

    const code = totpCode(base32Decode(mfaSecret), Date.now());
    const confirmed = await http()
      .post(api('/auth/mfa/confirm'))
      .set(authed())
      .send({ code })
      .expect(200);
    expect(confirmed.body.data).toHaveLength(10);

    const login = await http()
      .post(api('/auth/login'))
      .send({ email, password: 'EvenStronger456!' })
      .expect(200);
    expect(login.body.data.mfaRequired).toBe(true);
    mfaToken = login.body.data.mfaToken;

    const challengeCode = totpCode(base32Decode(mfaSecret), Date.now());
    const completed = await http()
      .post(api('/auth/mfa/challenge'))
      .send({ mfaToken, code: challengeCode })
      .expect(200);
    expect(completed.body.data.accessToken).toEqual(expect.any(String));

    const rejected = await http()
      .post(api('/auth/mfa/challenge'))
      .send({ mfaToken, code: '000000' })
      .expect(400);
    expect(rejected.body.error.code).toBe('INVALID_MFA_CODE');
  });

  it('manages sessions, exports data and changes the password', async () => {
    const sessions = await http()
      .get(api('/auth/sessions'))
      .set(authed())
      .expect(200);
    expect(sessions.body.data.length).toBeGreaterThanOrEqual(1);
    const current = sessions.body.data.find(
      (session: { current: boolean }) => session.current,
    );
    expect(current).toBeDefined();

    await http()
      .delete(api(`/auth/sessions/${current.id}`))
      .set(authed())
      .expect(400);

    const other = sessions.body.data.find(
      (session: { current: boolean }) => !session.current,
    );
    if (other) {
      await http()
        .delete(api(`/auth/sessions/${other.id}`))
        .set(authed())
        .expect(200);
    }

    const exported = await http()
      .get(api('/users/me/export'))
      .set(authed())
      .expect(200);
    expect(exported.body.data.email).toBe(email);
    expect(exported.body.data).not.toHaveProperty('passwordHash');
    expect(exported.body.data).not.toHaveProperty('mfaSecret');

    await http()
      .post(api('/auth/change-password'))
      .set(authed())
      .send({ currentPassword: 'EvenStronger456!', newPassword: 'FinalPass789!' })
      .expect(200);
    await http()
      .post(api('/auth/login'))
      .send({ email, password: 'EvenStronger456!' })
      .expect(401);
  });

  it('blocks users, filters their content and runs the report lifecycle', async () => {
    const otherEmail = `e2e-other-${Date.now()}@codebro.test`;
    const registered = await http()
      .post(api('/auth/register'))
      .send({ email: otherEmail, password, displayName: 'Other Learner' })
      .expect(201);
    const otherToken = registered.body.data.accessToken as string;
    const otherId = registered.body.data.user.id as string;
    const other = { Authorization: `Bearer ${otherToken}` };

    const created = await http()
      .post(api('/social/posts'))
      .set(other)
      .send({ content: 'Post from the block target' })
      .expect(201);
    const postId = created.body.data.id as string;

    await http()
      .post(api('/social/blocks'))
      .set(authed())
      .send({ userId: otherId })
      .expect(200);

    const feed = await http().get(api('/social/posts')).set(authed()).expect(200);
    expect(feed.body.data.map((post: { id: string }) => post.id)).not.toContain(postId);

    const me = await http().get(api('/auth/me')).set(authed()).expect(200);
    await http()
      .post(api('/social/friend-requests'))
      .set(other)
      .send({ receiverId: me.body.data.id })
      .expect(403);
    await http()
      .post(api(`/social/posts/${postId}/like`))
      .set(authed())
      .expect(403);

    const blocked = await http().get(api('/social/blocks')).set(authed()).expect(200);
    expect(blocked.body.data.map((row: { blocked: { id: string } }) => row.blocked.id)).toContain(otherId);

    const report = await http()
      .post(api('/social/reports'))
      .set(authed())
      .send({ targetType: 'POST', targetId: postId, reason: 'SPAM' })
      .expect(201);
    const reportId = report.body.data.id as string;
    const duplicate = await http()
      .post(api('/social/reports'))
      .set(authed())
      .send({ targetType: 'POST', targetId: postId, reason: 'SPAM' })
      .expect(201);
    expect(duplicate.body.data).toMatchObject({ id: reportId, duplicate: true });

    await http().get(api('/social/admin/reports')).set(authed()).expect(403);

    await prisma.user.update({ where: { email }, data: { role: 'MODERATOR' } });
    const queue = await http()
      .get(api('/social/admin/reports?status=OPEN'))
      .set(authed())
      .expect(200);
    expect(queue.body.data.map((row: { id: string }) => row.id)).toContain(reportId);

    await http()
      .post(api(`/social/admin/reports/${reportId}/resolve`))
      .set(authed())
      .send({ status: 'RESOLVED', resolution: 'Reviewed in e2e' })
      .expect(200);
    await http()
      .post(api(`/social/admin/reports/${reportId}/resolve`))
      .set(authed())
      .send({ status: 'DISMISSED' })
      .expect(409);
    await prisma.user.update({ where: { email }, data: { role: 'USER' } });

    await http().delete(api(`/social/blocks/${otherId}`)).set(authed()).expect(200);
    const visible = await http()
      .get(api(`/social/posts/${postId}`))
      .set(authed())
      .expect(200);
    expect(visible.body.data.id).toBe(postId);

    await prisma.user.delete({ where: { email: otherEmail } });
  });

  it('suspends and reinstates an account through the admin API', async () => {
    const victimEmail = `e2e-victim-${Date.now()}@codebro.test`;
    const victim = await http()
      .post(api('/auth/register'))
      .send({ email: victimEmail, password, displayName: 'Victim Learner' })
      .expect(201);
    const victimId = victim.body.data.user.id as string;
    const victimRefresh = victim.body.data.refreshToken as string;

    await http()
      .post(api(`/admin/users/${victimId}/suspend`))
      .set(authed())
      .send({ reason: 'Not an admin' })
      .expect(403);

    await prisma.user.update({ where: { email }, data: { role: 'ADMIN' } });
    try {
      const suspended = await http()
        .post(api(`/admin/users/${victimId}/suspend`))
        .set(authed())
        .send({ reason: 'E2E suspension', durationHours: 24 })
        .expect(200);
      expect(suspended.body.data).toMatchObject({ id: victimId, suspended: true });

      await http()
        .post(api('/auth/login'))
        .send({ email: victimEmail, password })
        .expect(403)
        .expect((response) => {
          expect(response.body.error.code).toBe('ACCOUNT_SUSPENDED');
        });
      await http()
        .post(api('/auth/refresh'))
        .send({ refreshToken: victimRefresh })
        .expect(401);

      const listed = await http()
        .get(api('/admin/users?status=suspended'))
        .set(authed())
        .expect(200);
      expect(listed.body.data.map((row: { id: string }) => row.id)).toContain(victimId);

      await http()
        .post(api(`/admin/users/${victimId}/unsuspend`))
        .set(authed())
        .expect(200);
      await http()
        .post(api('/auth/login'))
        .send({ email: victimEmail, password })
        .expect(200);
    } finally {
      await prisma.user.update({ where: { email }, data: { role: 'USER' } });
      await prisma.user.delete({ where: { email: victimEmail } });
    }
  });

  it('uploads an avatar and serves it, rejecting spoofed or oversized files', async () => {
    const png = Buffer.from(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
      'base64',
    );

    const uploaded = await http()
      .post(api('/users/me/avatar'))
      .set(authed())
      .attach('file', png, 'avatar.png')
      .expect(200);
    const url = uploaded.body.data.avatarUrl as string;
    expect(url).toMatch(/\/media\/avatars\/.+\.png$/);

    const served = await http().get(url).expect(200);
    expect(served.headers['content-type']).toContain('image/png');
    expect(served.headers['x-content-type-options']).toBe('nosniff');

    await http()
      .post(api('/users/me/avatar'))
      .set(authed())
      .attach('file', Buffer.from('<?php echo 1; ?>'), 'evil.png')
      .expect(415);

    await http()
      .post(api('/users/me/avatar'))
      .set(authed())
      .attach('file', Buffer.alloc(2 * 1024 * 1024 + 10), 'big.png')
      .expect(413);

    await http().get('/api/v1/media/avatars/..%2F..%2Fetc%2Fpasswd').expect(404);
  });

  it('deletes the account and its data on request', async () => {
    await http()
      .delete(api('/users/me'))
      .set(authed())
      .send({ password: 'wrong' })
      .expect(401);

    await http()
      .delete(api('/users/me'))
      .set(authed())
      .send({ password: 'FinalPass789!' })
      .expect(200);

    const remaining = await prisma.user.count({ where: { email } });
    expect(remaining).toBe(0);
  });
});
