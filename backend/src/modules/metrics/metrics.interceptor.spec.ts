import { CallHandler, ExecutionContext } from '@nestjs/common';
import { lastValueFrom, of, throwError } from 'rxjs';
import { MetricsInterceptor } from './metrics.interceptor';

function buildContext(request: object, statusCode = 200): ExecutionContext {
  return {
    switchToHttp: () => ({
      getRequest: () => request,
      getResponse: () => ({ statusCode }),
    }),
  } as unknown as ExecutionContext;
}

describe('MetricsInterceptor', () => {
  it('records the matched route, method, status and a duration', async () => {
    const metrics = { observeRequest: jest.fn() };
    const interceptor = new MetricsInterceptor(metrics as never);
    const next: CallHandler = { handle: () => of('ok') };

    await lastValueFrom(
      interceptor.intercept(
        buildContext({ method: 'GET', route: { path: '/courses' } }, 200),
        next,
      ),
    );

    expect(metrics.observeRequest).toHaveBeenCalledTimes(1);
    const [method, route, status, duration] = metrics.observeRequest.mock.calls[0];
    expect(method).toBe('GET');
    expect(route).toBe('/courses');
    expect(status).toBe(200);
    expect(duration).toBeGreaterThanOrEqual(0);
  });

  it('marks requests that matched no route', async () => {
    const metrics = { observeRequest: jest.fn() };
    const interceptor = new MetricsInterceptor(metrics as never);

    await lastValueFrom(
      interceptor.intercept(buildContext({ method: 'GET' }, 404), {
        handle: () => of(null),
      }),
    );

    expect(metrics.observeRequest).toHaveBeenCalledWith(
      'GET',
      'unmatched',
      404,
      expect.any(Number),
    );
  });

  it('still records when the handler fails', async () => {
    const metrics = { observeRequest: jest.fn() };
    const interceptor = new MetricsInterceptor(metrics as never);

    await expect(
      lastValueFrom(
        interceptor.intercept(
          buildContext({ method: 'POST', route: { path: '/auth/login' } }, 500),
          { handle: () => throwError(() => new Error('boom')) },
        ),
      ),
    ).rejects.toThrow('boom');

    expect(metrics.observeRequest).toHaveBeenCalledWith(
      'POST',
      '/auth/login',
      500,
      expect.any(Number),
    );
  });
});
