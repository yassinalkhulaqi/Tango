import { Injectable, Logger } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { Paginated, paginate } from '../../common/pagination';
import { currentRequestId } from '../../common/request-context';
import { PrismaService } from '../../prisma/prisma.service';
import { AuditQueryDto } from './dto/audit-query.dto';

export interface AuditEvent {
  actorId?: string | null;
  action: string;
  targetType?: string | null;
  targetId?: string | null;
  metadata?: Prisma.InputJsonValue;
}

export interface AuditEntry {
  id: string;
  actorId: string | null;
  action: string;
  targetType: string | null;
  targetId: string | null;
  metadata: Prisma.JsonValue;
  requestId: string | null;
  createdAt: Date;
}

/**
 * Append-only security event trail. Writes are best effort: an audit failure is
 * logged but must never break the user's request (the security decision has
 * already been made at that point).
 */
@Injectable()
export class AuditService {
  private readonly logger = new Logger(AuditService.name);

  constructor(private readonly prisma: PrismaService) {}

  async record(event: AuditEvent): Promise<void> {
    try {
      await this.prisma.auditLog.create({
        data: {
          actorId: event.actorId ?? null,
          action: event.action,
          targetType: event.targetType ?? null,
          targetId: event.targetId ?? null,
          metadata: event.metadata ?? {},
          requestId: currentRequestId() ?? null,
        },
      });
    } catch {
      this.logger.warn(`Failed to persist audit event: ${event.action}`);
    }
  }

  async list(query: AuditQueryDto): Promise<Paginated<AuditEntry>> {
    const { limit = 20, cursor, actorId, action, from, to } = query;
    const where: Prisma.AuditLogWhereInput = {
      ...(actorId ? { actorId } : {}),
      ...(action ? { action } : {}),
      ...(from || to
        ? {
            createdAt: {
              ...(from ? { gte: new Date(from) } : {}),
              ...(to ? { lte: new Date(to) } : {}),
            },
          }
        : {}),
    };
    const rows = await this.prisma.auditLog.findMany({
      where,
      orderBy: [{ createdAt: 'desc' }, { id: 'desc' }],
      take: limit + 1,
      ...(cursor ? { cursor: { id: cursor }, skip: 1 } : {}),
    });
    return paginate(rows, limit);
  }
}
