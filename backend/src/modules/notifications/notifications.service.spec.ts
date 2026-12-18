import { NotificationType } from '@prisma/client';
import { ApiError } from '../../common/api-error';
import { NotificationsService } from './notifications.service';

function buildService() {
  const notification = {
    id: 'notif-1',
    userId: 'user-1',
    type: NotificationType.ACHIEVEMENT_UNLOCKED,
    title: 'Badge unlocked',
    body: 'Nice work',
    read: false,
    createdAt: new Date('2026-01-01T00:00:00.000Z'),
  };
  const prisma = {
    notification: {
      findMany: jest.fn().mockResolvedValue([notification]),
      count: jest.fn().mockResolvedValue(3),
      updateMany: jest.fn().mockResolvedValue({ count: 1 }),
      create: jest.fn().mockResolvedValue(notification),
    },
    user: {
      findUnique: jest.fn().mockResolvedValue({
        quietHoursStart: null,
        quietHoursEnd: null,
        timezone: 'UTC',
      }),
      update: jest.fn().mockImplementation(async ({ data }: any) => ({
        quietHoursStart: data.quietHoursStart,
        quietHoursEnd: data.quietHoursEnd,
        timezone: data.timezone,
      })),
    },
    notificationPreference: {
      findUnique: jest.fn().mockResolvedValue(null),
      findMany: jest.fn().mockResolvedValue([]),
      upsert: jest.fn().mockImplementation(async ({ create }: any) => create),
    },
  };
  return {
    service: new NotificationsService(prisma as never),
    prisma,
    notification,
  };
}

describe('NotificationsService', () => {
  it('lists unread-first with an optional read filter and cursor', async () => {
    const { service, prisma } = buildService();
    const page = await service.list('user-1', {
      limit: 5,
      read: false,
      cursor: 'notif-0',
    });

    expect(prisma.notification.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: { userId: 'user-1', read: false },
        cursor: { id: 'notif-0' },
        skip: 1,
        orderBy: [{ read: 'asc' }, { createdAt: 'desc' }, { id: 'asc' }],
      }),
    );
    expect(page.data).toHaveLength(1);
    expect(page.meta.hasMore).toBe(false);
  });

  it('counts only unread notifications for the user', async () => {
    const { service, prisma } = buildService();
    expect(await service.unreadCount('user-1')).toEqual({ count: 3 });
    expect(prisma.notification.count).toHaveBeenCalledWith({
      where: { userId: 'user-1', read: false },
    });
  });

  it('marks one notification as read, scoped to the owner', async () => {
    const { service, prisma } = buildService();
    expect(await service.markRead('user-1', 'notif-1')).toEqual({
      id: 'notif-1',
      read: true,
    });
    expect(prisma.notification.updateMany).toHaveBeenCalledWith({
      where: { id: 'notif-1', userId: 'user-1' },
      data: { read: true },
    });
  });

  it('throws when the notification is not owned by the user', async () => {
    const { service, prisma } = buildService();
    prisma.notification.updateMany.mockResolvedValueOnce({ count: 0 });

    const error = await service.markRead('user-1', 'missing').catch((e) => e);
    expect(error).toBeInstanceOf(ApiError);
    expect(error.getResponse()).toMatchObject({ code: 'NOTIFICATION_NOT_FOUND' });
  });

  it('marks all unread notifications as read in one update', async () => {
    const { service, prisma } = buildService();
    prisma.notification.updateMany.mockResolvedValueOnce({ count: 3 });

    expect(await service.markAllRead('user-1')).toEqual({ updated: 3 });
    expect(prisma.notification.updateMany).toHaveBeenCalledWith({
      where: { userId: 'user-1', read: false },
      data: { read: true },
    });
  });

  it('creates a notification with optional body and data', async () => {
    const { service, prisma } = buildService();
    await service.create(
      'user-1',
      NotificationType.ACHIEVEMENT_UNLOCKED,
      'Badge unlocked',
      undefined,
      { badgeId: 'badge-1' },
    );

    expect(prisma.notification.create).toHaveBeenCalledWith({
      data: {
        userId: 'user-1',
        type: NotificationType.ACHIEVEMENT_UNLOCKED,
        title: 'Badge unlocked',
        data: { badgeId: 'badge-1' },
      },
    });
  });
});
