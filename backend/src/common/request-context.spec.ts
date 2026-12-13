import {
  currentRequestId,
  requestContext,
  setContextUser,
} from './request-context';

describe('request context', () => {
  it('is empty outside a request', () => {
    expect(currentRequestId()).toBeUndefined();
  });

  it('exposes the request id inside the run scope', () => {
    requestContext.run({ requestId: 'req-123' }, () => {
      expect(currentRequestId()).toBe('req-123');
    });
    expect(currentRequestId()).toBeUndefined();
  });

  it('lets the auth guard attach the authenticated user', () => {
    requestContext.run({ requestId: 'req-123' }, () => {
      setContextUser('user-9');
      expect(requestContext.getStore()?.userId).toBe('user-9');
    });
  });

  it('ignores user updates without a scope', () => {
    expect(() => setContextUser('user-9')).not.toThrow();
  });
});
