import { AsyncLocalStorage } from 'node:async_hooks';

export interface RequestContextData {
  requestId: string;
  userId?: string | null;
}

/**
 * Request-scoped ambient context. Populated by RequestContextMiddleware so that
 * services (e.g. AuditService) can correlate their records with request logs
 * without threading the request through every call signature.
 */
export const requestContext = new AsyncLocalStorage<RequestContextData>();

export function currentRequestId(): string | undefined {
  return requestContext.getStore()?.requestId;
}

export function currentUserId(): string | null | undefined {
  return requestContext.getStore()?.userId;
}

export function setContextUser(userId: string | null): void {
  const store = requestContext.getStore();
  if (store) store.userId = userId;
}
