import * as fs from 'fs';
import * as path from 'path';

const backendRoot = path.resolve(process.cwd());
const read = (relative: string) =>
  fs.readFileSync(path.join(backendRoot, relative), 'utf8');

describe('Prisma migration and seed assets', () => {
  it('locks the migration provider to PostgreSQL', () => {
    expect(read('prisma/migrations/migration_lock.toml')).toContain(
      'provider = "postgresql"',
    );
  });

  it('keeps the initial migration checked in with the core tables', () => {
    const sql = read('prisma/migrations/20261128000000_init/migration.sql');
    for (const table of [
      '"User"',
      '"Course"',
      '"Module"',
      '"Lesson"',
      '"XPTransaction"',
      '"Badge"',
      '"Notification"',
    ]) {
      expect(sql).toContain(`CREATE TABLE ${table}`);
    }
  });

  it('declares a PostgreSQL datasource driven by DATABASE_URL', () => {
    const schema = read('prisma/schema.prisma');
    expect(schema).toContain('provider = "postgresql"');
    expect(schema).toContain('env("DATABASE_URL")');
  });

  it('uses only upserts for seeded rows so the seed is idempotent', () => {
    const seed = read('prisma/seed.ts');
    expect(seed).toContain('async function main');
    expect(seed.match(/\.upsert\(/g)?.length ?? 0).toBeGreaterThan(5);
    expect(seed).not.toMatch(/\.create\(/);
    expect(seed).not.toMatch(/\.deleteMany\(/);
  });

  it('exposes generate, migrate, deploy and seed scripts', () => {
    const pkg = JSON.parse(read('package.json')) as {
      scripts: Record<string, string>;
    };
    expect(pkg.scripts).toMatchObject({
      'prisma:generate': expect.any(String),
      'prisma:migrate': expect.any(String),
      'prisma:migrate:deploy': expect.any(String),
      'prisma:seed': expect.any(String),
    });
  });
});
