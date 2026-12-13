import { Injectable, Logger, NestMiddleware } from '@nestjs/common';
import { NextFunction, Request, Response } from 'express';
import { randomUUID } from 'node:crypto';
import { requestContext } from '../request-context';

export const REQUEST_ID_HEADER = 'x-request-id';
export const REQUEST_ID_RESPONSE_HEADER = 'X-Request-Id';

export interface RequestWithId extends Request {
  requestId?: string;
}

export interface HttpLogRecord {
  event: 'http_request';
  requestId: string;
  method: string;
  path: string;
  status: number;
  durationMs: number;
  userId: string | null;
}

/** Pure record builder so log shape is unit-testable without a server. */
export function buildLogRecord(
  requestId: string,
  method: string,
  path: string,
  status: number,
  durationMs: number,
  userId?: string | null,
): HttpLogRecord {
  return {
    event: 'http_request',
    requestId,
    method,
    path,
    status,
    durationMs,
    userId: userId ?? null,
  };
}

function isUsableRequestId(value: string | undefined): value is string {
  return (
    typeof value === 'string' &&
    value.length >= 8 &&
    value.length <= 128 &&
    /^[A-Za-z0-9._-]+$/.test(value)
  );
}

/**
 * Assigns (or preserves a valid inbound) correlation id to every request,
 * echoes it in the response header, and emits exactly one structured log
 * line per finished response with method, path, status and duration.
 */
@Injectable()
export class RequestContextMiddleware implements NestMiddleware {
  private readonly logger = new Logger(RequestContextMiddleware.name);

  use(req: Request, res: Response, next: NextFunction): void {
    const inbound = req.header(REQUEST_ID_HEADER);
    const requestId = isUsableRequestId(inbound) ? inbound : randomUUID();
    (req as RequestWithId).requestId = requestId;
    res.setHeader(REQUEST_ID_RESPONSE_HEADER, requestId);

    const startedAt = Date.now();
    res.on('finish', () => {
      const userId =
        (req as Request & { user?: { id?: string } }).user?.id ?? null;
      this.logger.log(
        buildLogRecord(
          requestId,
          req.method,
          req.originalUrl ?? req.url,
          res.statusCode,
          Date.now() - startedAt,
          userId,
        ),
      );
    });

    requestContext.run({ requestId }, () => next());
  }
}
