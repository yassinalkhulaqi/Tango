import { ExecutionContext, HttpStatus } from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { Role } from '@prisma/client';
import { RolesGuard } from './roles.guard';
import { IS_PUBLIC_KEY } from '../decorators/public.decorator';
import { ROLES_KEY } from '../decorators/roles.decorator';

describe('RolesGuard', () => {
  const build = (role?: Role, isPublic = false) => {
    const metadata: Record<string, unknown> = {};
    if (isPublic) metadata[IS_PUBLIC_KEY] = true;
    else metadata[ROLES_KEY] = [Role.ADMIN];
    const reflector = {
      getAllAndOverride: jest.fn((key: string) => metadata[key]),
    } as unknown as Reflector;
    const request = { user: role ? { role } : undefined };
    const context = {
      getHandler: jest.fn(),
      getClass: jest.fn(),
      switchToHttp: () => ({ getRequest: () => request }),
    } as unknown as ExecutionContext;
    return new RolesGuard(reflector).canActivate(context);
  };

  it('allows an admin on a protected route', () => {
    expect(build(Role.ADMIN)).toBe(true);
  });

  it('denies a regular user on an admin route', () => {
    expect(() => build(Role.USER)).toThrow(
      expect.objectContaining({ status: HttpStatus.FORBIDDEN }),
    );
  });

  it('denies an unauthenticated request on a protected route', () => {
    expect(() => build(undefined)).toThrow(
      expect.objectContaining({ status: HttpStatus.UNAUTHORIZED }),
    );
  });

  it('allows public routes regardless of role', () => {
    expect(build(undefined, true)).toBe(true);
  });

  it('allows a moderator when the route requires admin only', () => {
    expect(() => build(Role.MODERATOR)).toThrow();
  });
});
