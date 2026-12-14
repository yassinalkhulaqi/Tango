import { ExecutionContext } from '@nestjs/common';
import { JwtAuthGuard, denylistKey } from './jwt-auth.guard';

function buildContext(): ExecutionContext {
  const request = { headers: { authorization: 'Bearer token' }, user: undefined };
  return {
    switchToHttp: () => ({ getRequest: () => request }),
    getHandler: () => undefined,
    getClass: () => undefined,
  } as unknown as ExecutionContext;
}

function buildGuard(denied: boolean) {
  const jwt = {
    verifyAsync: jest
      .fn()
      .mockResolvedValue({ sub: 'user-1', type: 'access', sid: 'session-1' }),
  };
  const reflector = { getAllAndOverride: jest.fn().mockReturnValue(false) };
  const redis = { exists: jest.fn().mockResolvedValue(denied) };
  return {
    guard: new JwtAuthGuard(jwt as never, reflector as never, redis as never),
    redis,
  };
}

describe('JwtAuthGuard access-token denylist', () => {
  it('rejects a logged-out session even with a valid JWT', async () => {
    const { guard, redis } = buildGuard(true);
    await expect(guard.canActivate(buildContext())).rejects.toMatchObject({
      status: 401,
      code: 'UNAUTHENTICATED',
    });
    expect(redis.exists).toHaveBeenCalledWith(denylistKey('session-1'));
  });

  it('accepts a token whose session is not denied', async () => {
    const { guard } = buildGuard(false);
    await expect(guard.canActivate(buildContext())).resolves.toBe(true);
  });

  it('fails open when Redis is not provided', async () => {
    const jwt = {
      verifyAsync: jest
        .fn()
        .mockResolvedValue({ sub: 'user-1', type: 'access', sid: 'session-1' }),
    };
    const reflector = { getAllAndOverride: jest.fn().mockReturnValue(false) };
    const guard = new JwtAuthGuard(jwt as never, reflector as never);
    await expect(guard.canActivate(buildContext())).resolves.toBe(true);
  });
});
