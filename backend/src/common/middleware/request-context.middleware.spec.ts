import { Logger } from '@nestjs/common';
import {
  buildLogRecord,
  REQUEST_ID_RESPONSE_HEADER,
  RequestContextMiddleware,
} from './request-context.middleware';

function buildMocks(inboundId?: string) {
  let finishHandler: (() => void) | undefined;
  const req = {
    header: (name: string) => (name === 'x-request-id' ? inboundId : undefined),
    method: 'GET',
    originalUrl: '/api/v1/courses',
    url: '/api/v1/courses',
    user: { id: 'user-1' },
  };
  const res = {
    statusCode: 201,
    setHeader: jest.fn(),
    on: jest.fn((event: string, handler: () => void) => {
      if (event === 'finish') finishHandler = handler;
    }),
  };
  return { req, res, finish: () => finishHandler?.() };
}

describe('RequestContextMiddleware', () => {
  it('builds a structured record with user and duration', () => {
    expect(buildLogRecord('req-1', 'GET', '/x', 200, 12, 'u1')).toEqual({
      event: 'http_request',
      requestId: 'req-1',
      method: 'GET',
      path: '/x',
      status: 200,
      durationMs: 12,
      userId: 'u1',
    });
    expect(buildLogRecord('req-2', 'POST', '/y', 500, 3).userId).toBeNull();
  });

  it('preserves a valid inbound request id and echoes it', () => {
    const middleware = new RequestContextMiddleware();
    const { req, res } = buildMocks('client-trace-123');
    const next = jest.fn();

    middleware.use(req as never, res as never, next);

    expect((req as { requestId?: string }).requestId).toBe('client-trace-123');
    expect(res.setHeader).toHaveBeenCalledWith(
      REQUEST_ID_RESPONSE_HEADER,
      'client-trace-123',
    );
    expect(next).toHaveBeenCalledTimes(1);
  });

  it('generates an id for missing or unusable inbound values', () => {
    const middleware = new RequestContextMiddleware();
    for (const inbound of [undefined, 'bad id with spaces', 'short']) {
      const { req, res } = buildMocks(inbound);
      middleware.use(req as never, res as never, jest.fn());
      const assigned = (req as { requestId?: string }).requestId;
      expect(assigned).toMatch(
        /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/,
      );
      expect(res.setHeader).toHaveBeenCalledWith(
        REQUEST_ID_RESPONSE_HEADER,
        assigned,
      );
    }
  });

  it('logs one structured record when the response finishes', () => {
    const logSpy = jest.spyOn(Logger.prototype, 'log').mockImplementation();
    const middleware = new RequestContextMiddleware();
    const { req, res, finish } = buildMocks('trace-0001');

    middleware.use(req as never, res as never, jest.fn());
    finish();

    expect(logSpy).toHaveBeenCalledTimes(1);
    const record = logSpy.mock.calls[0][0] as {
      event: string;
      requestId: string;
      method: string;
      path: string;
      status: number;
      userId: string | null;
    };
    expect(record).toMatchObject({
      event: 'http_request',
      requestId: 'trace-0001',
      method: 'GET',
      path: '/api/v1/courses',
      status: 201,
      userId: 'user-1',
    });
    logSpy.mockRestore();
  });
});
