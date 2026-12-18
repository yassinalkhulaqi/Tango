import { HttpStatus, Injectable } from '@nestjs/common';
import { NotificationType, Prisma } from '@prisma/client';
import { ApiError } from '../../common/api-error';
import {
  deliveryDecision,
  DeliveryDecision,
} from '../../common/notification-delivery';
import { paginate, Paginated } from '../../common/pagination';
import { PrismaService } from '../../prisma/prisma.service';
import {
  NotificationQueryDto,
  QuietHoursDto,
  UpdateNotificationPreferenceDto,
} from './dto/notifications.dto';

const QUIET_HOURS_SELECT = {
  quietHoursStart: true,
  quietHoursEnd: true,
  timezone: true,
} as const;

@Injectable()
export class NotificationsService {
  constructor(private readonly prisma: PrismaService) {}

  async list(userId: string, query: NotificationQueryDto): Promise<Paginated<any>> {
    const limit = query.limit ?? 20;
    const rows = await this.prisma.notification.findMany({
      where: {
        userId,
        ...(query.read !== undefined ? { read: query.read } : {}),
      },
      take: limit + 1,
      ...(query.cursor ? { cursor: { id: query.cursor }, skip: 1 } : {}),
      orderBy: [{ read: 'asc' }, { createdAt: 'desc' }, { id: 'asc' }],
    });
    return paginate(rows, limit);
  }

  async unreadCount(userId: string): Promise<{ count: number }> {
    const count = await this.prisma.notification.count({
      where: { userId, read: false },
    });
    return { count };
  }

  async markRead(userId: string, notificationId: string) {
    const result = await this.prisma.notification.updateMany({
      where: { id: notificationId, userId },
      data: { read: true },
    });
    if (result.count === 0) {
      throw new ApiError(HttpStatus.NOT_FOUND, 'NOTIFICATION_NOT_FOUND', 'Notification not found');
    }
    return { id: notificationId, read: true };
  }

  async markAllRead(userId: string) {
    const result = await this.prisma.notification.updateMany({
      where: { userId, read: false },
      data: { read: true },
    });
    return { updated: result.count };
  }

  /// Central dispatch: every producer goes through here so per-type
  /// preferences and quiet hours are honoured. Returns null when the user
  /// opted out of in-app delivery for this type.
  async create(
    userId: string,
    type: NotificationType,
    title: string,
    body?: string,
    data?: Prisma.InputJsonValue,
  ) {
    const decision = await this.deliveryFor(userId, type);
    if (!decision.inApp) return null;
    const notification = await this.prisma.notification.create({
      data: {
        userId,
        type,
        title,
        ...(body ? { body } : {}),
        ...(data ? { data } : {}),
      },
    });
    if (decision.push) await this.deliverPush(userId, title, body);
    return notification;
  }

  private async deliveryFor(
    userId: string,
    type: NotificationType,
  ): Promise<DeliveryDecision> {
    const [user, preference] = await Promise.all([
      this.prisma.user.findUnique({
        where: { id: userId },
        select: QUIET_HOURS_SELECT,
      }),
      this.prisma.notificationPreference.findUnique({
        where: { userId_type: { userId, type } },
      }),
    ]);
    return deliveryDecision({
      type,
      inApp: preference?.inApp ?? true,
      push: preference?.push ?? true,
      quietHours: user
        ? {
            start: user.quietHoursStart,
            end: user.quietHoursEnd,
            timezone: user.timezone,
          }
        : null,
    });
  }

  /// Push delivery hook. No push provider is bundled; keeping the call in one
  /// place means adding one later never touches the producers.
  protected async deliverPush(
    _userId: string,
    _title: string,
    _body?: string,
  ): Promise<void> {}

  async preferences(userId: string) {
    const [user, overrides] = await Promise.all([
      this.prisma.user.findUnique({
        where: { id: userId },
        select: QUIET_HOURS_SELECT,
      }),
      this.prisma.notificationPreference.findMany({ where: { userId } }),
    ]);
    if (!user) {
      throw new ApiError(HttpStatus.NOT_FOUND, 'USER_NOT_FOUND', 'User not found');
    }
    const byType = new Map(overrides.map((row) => [row.type, row]));
    return {
      types: Object.values(NotificationType).map((type) => ({
        type,
        inApp: byType.get(type)?.inApp ?? true,
        push: byType.get(type)?.push ?? true,
      })),
      quietHours: {
        enabled: user.quietHoursStart != null && user.quietHoursEnd != null,
        startHour: user.quietHoursStart,
        endHour: user.quietHoursEnd,
        timezone: user.timezone,
      },
    };
  }

  async updatePreference(
    userId: string,
    type: string,
    dto: UpdateNotificationPreferenceDto,
  ) {
    const known = Object.values(NotificationType) as string[];
    if (!known.includes(type)) {
      throw new ApiError(
        HttpStatus.BAD_REQUEST,
        'INVALID_NOTIFICATION_TYPE',
        'Unknown notification type',
      );
    }
    const notificationType = type as NotificationType;
    const changes = {
      ...(dto.inApp !== undefined ? { inApp: dto.inApp } : {}),
      ...(dto.push !== undefined ? { push: dto.push } : {}),
    };
    const preference = await this.prisma.notificationPreference.upsert({
      where: { userId_type: { userId, type: notificationType } },
      create: { userId, type: notificationType, ...changes },
      update: changes,
    });
    return {
      type: preference.type,
      inApp: preference.inApp,
      push: preference.push,
    };
  }

  async updateQuietHours(userId: string, dto: QuietHoursDto) {
    if (dto.enabled) {
      if (dto.startHour == null || dto.endHour == null) {
        throw new ApiError(
          HttpStatus.BAD_REQUEST,
          'QUIET_HOURS_INCOMPLETE',
          'startHour and endHour are required to enable quiet hours',
        );
      }
      if (dto.startHour === dto.endHour) {
        throw new ApiError(
          HttpStatus.BAD_REQUEST,
          'QUIET_HOURS_INVALID',
          'The quiet window must not be empty',
        );
      }
    }
    const timezone = dto.timezone?.trim() || 'UTC';
    try {
      new Intl.DateTimeFormat('en-US', { timeZone: timezone });
    } catch {
      throw new ApiError(
        HttpStatus.BAD_REQUEST,
        'INVALID_TIMEZONE',
        'timezone must be a valid IANA name',
      );
    }
    const user = await this.prisma.user.update({
      where: { id: userId },
      data: {
        quietHoursStart: dto.enabled ? dto.startHour : null,
        quietHoursEnd: dto.enabled ? dto.endHour : null,
        timezone,
      },
      select: QUIET_HOURS_SELECT,
    });
    return {
      enabled: user.quietHoursStart != null && user.quietHoursEnd != null,
      startHour: user.quietHoursStart,
      endHour: user.quietHoursEnd,
      timezone: user.timezone,
    };
  }
}
