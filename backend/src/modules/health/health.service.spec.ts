import { HealthService } from './health.service';

function buildService() {
  const prisma = {
    $queryRaw: jest.fn().mockResolvedValue([{ '?column?': 1 }]),
  };
  const redis = { ping: jest.fn().mockResolvedValue('PONG') };
  return {
    service: new HealthService(prisma as never, redis as never),
    prisma,
    redis,
  };
}

describe('HealthService', () => {
  it('reports ok when both dependencies answer', async () => {
    const { service } = buildService();
    const result = await service.check();

    expect(result.status).toBe('ok');
    expect(result.database).toBe(true);
    expect(result.redis).toBe(true);
    expect(result.uptimeSeconds).toBeGreaterThanOrEqual(0);
    expect(Number.isNaN(Date.parse(result.timestamp))).toBe(false);
  });

  it('degrades when the database probe throws', async () => {
    const { service, prisma } = buildService();
    prisma.$queryRaw.mockRejectedValueOnce(new Error('db down'));

    const result = await service.check();
    expect(result.status).toBe('degraded');
    expect(result.database).toBe(false);
    expect(result.redis).toBe(true);
  });

  it('degrades when the Redis ping fails', async () => {
    const { service, redis } = buildService();
    redis.ping.mockRejectedValueOnce(new Error('redis down'));

    const result = await service.check();
    expect(result.status).toBe('degraded');
    expect(result.redis).toBe(false);
    expect(result.database).toBe(true);
  });

  it('degrades when both dependencies fail', async () => {
    const { service, prisma, redis } = buildService();
    prisma.$queryRaw.mockRejectedValueOnce(new Error('db down'));
    redis.ping.mockRejectedValueOnce(new Error('redis down'));

    const result = await service.check();
    expect(result).toMatchObject({ status: 'degraded', database: false, redis: false });
  });

  it('liveness never touches dependencies', () => {
    const { service, prisma, redis } = buildService();
    const result = service.live();

    expect(result.status).toBe('ok');
    expect(result.uptimeSeconds).toBeGreaterThanOrEqual(0);
    expect(prisma.$queryRaw).not.toHaveBeenCalled();
    expect(redis.ping).not.toHaveBeenCalled();
  });

  it('is ready when the database answers, even if Redis is down', async () => {
    const { service, redis } = buildService();
    redis.ping.mockRejectedValueOnce(new Error('redis down'));

    await expect(service.ready()).resolves.toMatchObject({
      ready: true,
      details: { database: true, redis: false },
    });
  });

  it('is not ready when the database is down', async () => {
    const { service, prisma } = buildService();
    prisma.$queryRaw.mockRejectedValueOnce(new Error('db down'));

    await expect(service.ready()).resolves.toMatchObject({
      ready: false,
      details: { database: false },
    });
  });
});
