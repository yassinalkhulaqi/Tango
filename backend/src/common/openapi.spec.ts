import { readFileSync } from 'node:fs';
import { join } from 'node:path';

interface Operation {
  responses?: Record<string, unknown>;
  security?: Array<Record<string, string[]>>;
  parameters?: Array<{ name: string; in: string }>;
}

interface OpenApiDocument {
  openapi: string;
  info: { title: string; version: string };
  paths: Record<string, Record<string, Operation>>;
  components: {
    securitySchemes?: Record<string, { type: string; scheme?: string }>;
  };
}

const document = JSON.parse(
  readFileSync(join(process.cwd(), 'openapi.json'), 'utf8'),
) as OpenApiDocument;

const operations = Object.entries(document.paths).flatMap(([path, item]) =>
  Object.entries(item)
    .filter(([, value]) => value && typeof value === 'object')
    .map(([method, operation]) => ({ path, method, operation: operation as Operation })),
);

describe('OpenAPI contract', () => {
  it('is an OpenAPI 3 document for the versioned API', () => {
    expect(document.openapi).toMatch(/^3\./);
    expect(document.info).toEqual(
      expect.objectContaining({ title: 'CodeBro API', version: '1.0' }),
    );
  });

  it('documents every route under the /api/v1 prefix', () => {
    expect(Object.keys(document.paths).length).toBeGreaterThan(30);
    for (const path of Object.keys(document.paths)) {
      expect(path.startsWith('/api/v1/')).toBe(true);
    }
  });

  it('declares the bearer security scheme', () => {
    expect(document.components.securitySchemes?.['access-token']).toMatchObject({
      type: 'http',
      scheme: 'bearer',
    });
  });

  it('covers the critical flows', () => {
    for (const path of [
      '/api/v1/auth/login',
      '/api/v1/auth/register',
      '/api/v1/auth/refresh',
      '/api/v1/auth/mfa/challenge',
      '/api/v1/auth/reset-password',
      '/api/v1/courses',
      '/api/v1/progress/lessons/{lessonId}/complete',
      '/api/v1/leaderboard',
      '/api/v1/health/live',
      '/api/v1/health/ready',
      '/api/v1/admin/audit-logs',
    ]) {
      expect(document.paths[path]).toBeDefined();
    }
  });

  it('gives every operation at least one response and a unique method/path', () => {
    const seen = new Set<string>();
    for (const { path, method, operation } of operations) {
      expect(Object.keys(operation.responses ?? {}).length).toBeGreaterThan(0);
      const key = `${method} ${path}`;
      expect(seen.has(key)).toBe(false);
      seen.add(key);
    }
  });

  it('keeps list endpoints paginated by limit and cursor', () => {
    const listPaths = ['/api/v1/courses', '/api/v1/notifications'];
    for (const path of listPaths) {
      const names =
        document.paths[path]?.get?.parameters?.map((parameter) => parameter.name) ??
        [];
      expect(names).toEqual(expect.arrayContaining(['limit', 'cursor']));
    }
  });
});
