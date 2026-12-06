import {
  CanActivate,
  ExecutionContext,
  HttpStatus,
  Injectable,
  Optional,
} from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { Role } from '@prisma/client';
import { ApiError } from '../api-error';
import { IS_PUBLIC_KEY } from '../decorators/public.decorator';
import { ROLES_KEY } from '../decorators/roles.decorator';
import { AuthUser } from '../types';
import { PrismaService } from '../../prisma/prisma.service';

@Injectable()
export class RolesGuard implements CanActivate {
  constructor(
    private readonly reflector: Reflector,
    @Optional() private readonly prisma?: PrismaService,
  ) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const isPublic = this.reflector.getAllAndOverride<boolean>(IS_PUBLIC_KEY, [
      context.getHandler(),
      context.getClass(),
    ]);
    if (isPublic) return true;

    const roles = this.reflector.getAllAndOverride<Role[]>(ROLES_KEY, [
      context.getHandler(),
      context.getClass(),
    ]);
    if (!roles || roles.length === 0) return true;

    const request = context.switchToHttp().getRequest<{ user?: AuthUser }>();
    const user = request.user;
    if (!user) {
      throw new ApiError(
        HttpStatus.UNAUTHORIZED,
        'UNAUTHENTICATED',
        'Authentication required',
      );
    }

    // The role in a JWT can be stale after a demotion; when a database is
    // available, authorize against the current stored role instead.
    let role = user.role;
    if (this.prisma && user.id) {
      const record = await this.prisma.user.findUnique({
        where: { id: user.id },
        select: { role: true },
      });
      if (!record) {
        throw new ApiError(
          HttpStatus.UNAUTHORIZED,
          'UNAUTHENTICATED',
          'Authentication required',
        );
      }
      role = record.role;
    }

    if (role === Role.ADMIN || roles.includes(role)) return true;

    throw new ApiError(
      HttpStatus.FORBIDDEN,
      'FORBIDDEN',
      'Insufficient permissions',
    );
  }
}
