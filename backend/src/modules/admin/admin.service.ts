import { HttpStatus, Injectable } from '@nestjs/common';
import { Role } from '@prisma/client';
import { ApiError } from '../../common/api-error';
import { paginate, Paginated } from '../../common/pagination';
import { isSuspended } from '../../common/suspension';
import { PrismaService } from '../../prisma/prisma.service';
import { AuditActions } from '../audit/audit.constants';
import { AuditService } from '../audit/audit.service';
import { ListAdminUsersDto, SuspendUserDto } from './dto/admin.dto';

const HOUR_MS = 3_600_000;

@Injectable()
export class AdminService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly audit: AuditService,
  ) {}

  async users(query: ListAdminUsersDto): Promise<Paginated<any>> {
    const limit = query.limit ?? 20;
    const status = query.status ?? 'all';
    const rows = await this.prisma.user.findMany({
      where:
        status === 'suspended'
          ? { suspendedAt: { not: null } }
          : status === 'active'
            ? { suspendedAt: null }
            : {},
      take: limit + 1,
      ...(query.cursor ? { cursor: { id: query.cursor }, skip: 1 } : {}),
      orderBy: [{ createdAt: 'desc' }, { id: 'asc' }],
      select: {
        id: true,
        email: true,
        displayName: true,
        role: true,
        suspendedAt: true,
        suspendedUntil: true,
        suspensionReason: true,
        createdAt: true,
      },
    });
    return paginate(rows, limit);
  }

  async suspend(actorId: string, userId: string, dto: SuspendUserDto) {
    if (actorId === userId) {
      throw new ApiError(
        HttpStatus.BAD_REQUEST,
        'CANNOT_SUSPEND_SELF',
        'You cannot suspend your own account',
      );
    }
    const target = await this.prisma.user.findUnique({
      where: { id: userId },
      select: {
        id: true,
        role: true,
        suspendedAt: true,
        suspendedUntil: true,
      },
    });
    if (!target) {
      throw new ApiError(HttpStatus.NOT_FOUND, 'USER_NOT_FOUND', 'User not found');
    }
    if (target.role === Role.ADMIN) {
      throw new ApiError(
        HttpStatus.FORBIDDEN,
        'CANNOT_SUSPEND_ADMIN',
        'Administrator accounts cannot be suspended',
      );
    }
    if (isSuspended(target)) {
      throw new ApiError(
        HttpStatus.CONFLICT,
        'ALREADY_SUSPENDED',
        'The account is already suspended',
      );
    }

    const now = new Date();
    const suspendedUntil = dto.durationHours
      ? new Date(now.getTime() + dto.durationHours * HOUR_MS)
      : null;
    await this.prisma.$transaction([
      this.prisma.user.update({
        where: { id: userId },
        data: {
          suspendedAt: now,
          suspendedUntil,
          suspensionReason: dto.reason,
        },
      }),
      this.prisma.refreshToken.updateMany({
        where: { userId, revokedAt: null },
        data: { revokedAt: now },
      }),
    ]);
    await this.audit.record({
      actorId,
      action: AuditActions.adminUserSuspended,
      targetType: 'user',
      targetId: userId,
      metadata: {
        reason: dto.reason,
        durationHours: dto.durationHours ?? null,
      },
    });
    return { id: userId, suspended: true, suspendedUntil };
  }

  async unsuspend(actorId: string, userId: string) {
    const target = await this.prisma.user.findUnique({
      where: { id: userId },
      select: { id: true, suspendedAt: true },
    });
    if (!target) {
      throw new ApiError(HttpStatus.NOT_FOUND, 'USER_NOT_FOUND', 'User not found');
    }
    if (!target.suspendedAt) {
      throw new ApiError(
        HttpStatus.CONFLICT,
        'NOT_SUSPENDED',
        'The account is not suspended',
      );
    }
    await this.prisma.user.update({
      where: { id: userId },
      data: {
        suspendedAt: null,
        suspendedUntil: null,
        suspensionReason: null,
      },
    });
    await this.audit.record({
      actorId,
      action: AuditActions.adminUserUnsuspended,
      targetType: 'user',
      targetId: userId,
    });
    return { id: userId, suspended: false };
  }
}
