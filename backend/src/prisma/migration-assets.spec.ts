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

  it('ships the audit-log migration with its indexes and foreign key', () => {
    const sql = read('prisma/migrations/20261213000000_audit_log/migration.sql');
    expect(sql).toContain('CREATE TABLE "AuditLog"');
    expect(sql).toContain('"AuditLog_actorId_createdAt_idx"');
    expect(sql).toContain('"AuditLog_action_createdAt_idx"');
    expect(sql).toContain('FOREIGN KEY ("actorId") REFERENCES "User"("id")');
    expect(sql).toContain('ON DELETE SET NULL');
  });

  it('ships the login-lockout migration', () => {
    const sql = read('prisma/migrations/20261213010000_login_lockout/migration.sql');
    expect(sql).toContain('"failedLoginAttempts" INTEGER NOT NULL DEFAULT 0');
    expect(sql).toContain('"lockedUntil" TIMESTAMP(3)');
  });

  it('ships the MFA migration', () => {
    const sql = read('prisma/migrations/20261213020000_mfa/migration.sql');
    expect(sql).toContain('"mfaEnabled" BOOLEAN NOT NULL DEFAULT false');
    expect(sql).toContain('"mfaSecret" TEXT');
    expect(sql).toContain('CREATE TABLE "MfaRecoveryCode"');
    expect(sql).toContain('ON DELETE CASCADE');
  });

  it('ships BOM-free migration SQL', () => {
    const root = path.join(backendRoot, 'prisma/migrations');
    for (const entry of fs.readdirSync(root)) {
      const file = path.join(root, entry, 'migration.sql');
      if (!fs.existsSync(file)) continue;
      const bytes = fs.readFileSync(file);
      expect(bytes[0] === 0xef && bytes[1] === 0xbb).toBe(false);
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
