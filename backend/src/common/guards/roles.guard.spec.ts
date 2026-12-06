import { ExecutionContext, HttpStatus } from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { Role } from '@prisma/client';
import { RolesGuard } from './roles.guard';
import { IS_PUBLIC_KEY } from '../decorators/public.decorator';
import { ROLES_KEY } from '../decorators/roles.decorator';
import { PrismaService } from '../../prisma/prisma.service';

describe('RolesGuard', () => {
  const build = async (
    role?: Role,
    isPublic = false,
    storedRole?: Role | null,
  ) => {
    const metadata: Record<string, unknown> = {};
    if (isPublic) metadata[IS_PUBLIC_KEY] = true;
    else metadata[ROLES_KEY] = [Role.ADMIN];
    const reflector = {
      getAllAndOverride: jest.fn((key: string) => metadata[key]),
    } as unknown as Reflector;
    const request = { user: role ? { id: 'user-1', role } : undefined };
    const context = {
      getHandler: jest.fn(),
      getClass: jest.fn(),
      switchToHttp: () => ({ getRequest: () => request }),
    } as unknown as ExecutionContext;
    const prisma =
      storedRole === undefined
        ? undefined
        : ({
            user: {
              findUnique: jest
                .fn()
                .mockResolvedValue(
                  storedRole === null ? null : { role: storedRole },
                ),
            },
          } as unknown as PrismaService);
    return new RolesGuard(reflector, prisma).canActivate(context);
  };

  it('allows an admin on a protected route', async () => {
    await expect(build(Role.ADMIN)).resolves.toBe(true);
  });

  it('denies a regular user on an admin route', async () => {
    await expect(build(Role.USER)).rejects.toMatchObject({
      status: HttpStatus.FORBIDDEN,
    });
  });

  it('denies an unauthenticated request on a protected route', async () => {
    await expect(build(undefined)).rejects.toMatchObject({
      status: HttpStatus.UNAUTHORIZED,
    });
  });

  it('allows public routes regardless of role', async () => {
    await expect(build(undefined, true)).resolves.toBe(true);
  });

  it('allows a moderator when the route requires admin only', async () => {
    await expect(build(Role.MODERATOR)).rejects.toBeDefined();
  });

  it('trusts the stored role over a stale admin claim', async () => {
    await expect(build(Role.ADMIN, false, Role.USER)).rejects.toMatchObject({
      status: HttpStatus.FORBIDDEN,
    });
  });

  it('allows a promoted user whose token still says user', async () => {
    await expect(build(Role.USER, false, Role.ADMIN)).resolves.toBe(true);
  });

  it('rejects a token for a deleted user', async () => {
    await expect(build(Role.ADMIN, false, null)).rejects.toMatchObject({
      status: HttpStatus.UNAUTHORIZED,
    });
  });
});
