import {
  FriendRequestStatus,
  NotificationType,
  Prisma,
} from '@prisma/client';
import { SocialService } from './social.service';

function buildService() {
  const prisma = {
    user: { findUnique: jest.fn().mockResolvedValue({ id: 'user-2' }) },
    friendRequest: {
      findFirst: jest.fn().mockResolvedValue(null),
      create: jest.fn().mockResolvedValue({ id: 'req-1' }),
      findUnique: jest.fn().mockResolvedValue({
        id: 'req-1',
        senderId: 'user-2',
        receiverId: 'user-1',
        status: FriendRequestStatus.PENDING,
      }),
      findMany: jest.fn().mockResolvedValue([]),
      update: jest.fn().mockResolvedValue({}),
      updateMany: jest.fn().mockResolvedValue({ count: 2 }),
    },
    friendship: {
      findFirst: jest.fn().mockResolvedValue(null),
      findMany: jest.fn().mockResolvedValue([]),
      upsert: jest.fn().mockResolvedValue({}),
      deleteMany: jest.fn().mockResolvedValue({ count: 1 }),
    },
    notification: { create: jest.fn().mockResolvedValue({}) },
    course: { findUnique: jest.fn().mockResolvedValue({ id: 'course-1' }) },
    socialPost: {
      create: jest.fn().mockResolvedValue({ id: 'post-1' }),
      findMany: jest.fn().mockResolvedValue([]),
      findUnique: jest.fn().mockResolvedValue({
        id: 'post-1',
        authorId: 'user-2',
      }),
      delete: jest.fn().mockResolvedValue({}),
    },
    postLike: {
      upsert: jest.fn().mockResolvedValue({}),
      deleteMany: jest.fn().mockResolvedValue({ count: 1 }),
    },
    postComment: {
      create: jest.fn().mockResolvedValue({ id: 'comment-1', author: {} }),
      findMany: jest.fn().mockResolvedValue([]),
      findUnique: jest.fn().mockResolvedValue({ authorId: 'user-2' }),
      delete: jest.fn().mockResolvedValue({}),
    },
    userBlock: {
      findFirst: jest.fn().mockResolvedValue(null),
      findMany: jest.fn().mockResolvedValue([]),
      upsert: jest.fn().mockResolvedValue({ id: 'block-1' }),
      deleteMany: jest.fn().mockResolvedValue({ count: 1 }),
    },
    contentReport: {
      findFirst: jest.fn().mockResolvedValue(null),
      findUnique: jest.fn(),
      findMany: jest.fn().mockResolvedValue([]),
      create: jest.fn().mockResolvedValue({ id: 'report-1', status: 'OPEN' }),
      update: jest.fn().mockResolvedValue({ id: 'report-1', status: 'RESOLVED' }),
    },
    $transaction: jest.fn().mockResolvedValue([]),
  };
  const leaderboard = {
    syncFriendLeaderboards: jest.fn().mockResolvedValue(undefined),
  };
  const audit = { record: jest.fn().mockResolvedValue(undefined) };
  const notifications = { create: jest.fn().mockResolvedValue({}) };
  return {
    service: new SocialService(
      prisma as never,
      leaderboard as never,
      audit as never,
      notifications as never,
    ),
    prisma,
    leaderboard,
    audit,
    notifications,
  };
}

describe('SocialService', () => {
  describe('friend requests', () => {
    it('rejects a request to yourself', async () => {
      const { service, prisma } = buildService();
      await expect(
        service.sendRequest('user-1', { receiverId: 'user-1' }),
      ).rejects.toMatchObject({ code: 'CANNOT_FRIEND_SELF' });
      expect(prisma.user.findUnique).not.toHaveBeenCalled();
    });

    it('rejects duplicates and pending requests', async () => {
      const { service, prisma } = buildService();
      prisma.friendship.findFirst.mockResolvedValueOnce({ id: 'friend-1' });
      await expect(
        service.sendRequest('user-1', { receiverId: 'user-2' }),
      ).rejects.toMatchObject({ code: 'ALREADY_FRIENDS' });

      prisma.friendRequest.findFirst.mockResolvedValueOnce({ id: 'req-0' });
      await expect(
        service.sendRequest('user-1', { receiverId: 'user-2' }),
      ).rejects.toMatchObject({ code: 'REQUEST_PENDING' });
    });

    it('creates a request and notifies the receiver', async () => {
      const { service, prisma, notifications } = buildService();
      await service.sendRequest('user-1', {
        receiverId: 'user-2',
        message: 'Lets connect',
      });

      expect(prisma.friendRequest.create).toHaveBeenCalledWith({
        data: { senderId: 'user-1', receiverId: 'user-2', message: 'Lets connect' },
      });
      expect(notifications.create).toHaveBeenCalledWith(
        'user-2',
        NotificationType.FRIEND_REQUEST,
        expect.any(String),
        'Lets connect',
        expect.objectContaining({ senderId: 'user-1' }),
      );
    });

    it('maps a concurrent pending-pair unique violation to a 409', async () => {
      const { service, prisma } = buildService();
      prisma.friendRequest.create.mockRejectedValueOnce(
        new Prisma.PrismaClientKnownRequestError('duplicate', {
          code: 'P2002',
          clientVersion: '5.22.0',
        }),
      );

      await expect(
        service.sendRequest('user-1', { receiverId: 'user-2' }),
      ).rejects.toMatchObject({ code: 'REQUEST_PENDING', status: 409 });
    });

    it('only lets the receiver accept and syncs both leaderboards', async () => {
      const { service, prisma, leaderboard } = buildService();
      await expect(
        service.accept('user-3', 'req-1'),
      ).rejects.toMatchObject({ code: 'FORBIDDEN' });

      const result = await service.accept('user-1', 'req-1');
      expect(result).toEqual({
        requestId: 'req-1',
        status: FriendRequestStatus.ACCEPTED,
        friendId: 'user-2',
      });
      expect(prisma.$transaction).toHaveBeenCalledTimes(1);
      expect(leaderboard.syncFriendLeaderboards).toHaveBeenCalledTimes(2);
    });

    it('lists incoming requests by default and outgoing on demand', async () => {
      const { service, prisma } = buildService();
      await service.requests('user-1', { limit: 10 });
      expect(prisma.friendRequest.findMany).toHaveBeenCalledWith(
        expect.objectContaining({ where: { receiverId: 'user-1' } }),
      );

      await service.requests('user-1', { limit: 10, direction: 'outgoing' });
      expect(prisma.friendRequest.findMany).toHaveBeenLastCalledWith(
        expect.objectContaining({ where: { senderId: 'user-1' } }),
      );
    });

    it('removes a friendship in either direction', async () => {
      const { service, prisma } = buildService();
      expect(await service.removeFriend('user-1', 'user-2')).toEqual({
        removed: true,
      });
      expect(prisma.friendship.deleteMany).toHaveBeenCalledWith({
        where: {
          OR: [
            { userId: 'user-1', friendId: 'user-2' },
            { userId: 'user-2', friendId: 'user-1' },
          ],
        },
      });
    });
  });

  describe('posts', () => {
    it('validates the linked course before creating a post', async () => {
      const { service, prisma } = buildService();
      prisma.course.findUnique.mockResolvedValueOnce(null);
      await expect(
        service.createPost('user-1', { content: 'hi', courseId: 'missing' }),
      ).rejects.toMatchObject({ code: 'COURSE_NOT_FOUND' });

      prisma.course.findUnique.mockResolvedValueOnce({ id: 'course-1' });
      await service.createPost('user-1', {
        content: 'hi',
        courseId: 'course-1',
        language: 'dart',
      });
      expect(prisma.socialPost.create).toHaveBeenCalledWith({
        data: {
          authorId: 'user-1',
          content: 'hi',
          language: 'dart',
          courseId: 'course-1',
        },
      });
    });

    it('maps like counts and likedByMe when listing posts', async () => {
      const { service, prisma } = buildService();
      prisma.socialPost.findMany.mockResolvedValueOnce([
        {
          id: 'post-1',
          author: { id: 'user-2', displayName: 'Lin', xp: 10, level: 1 },
          content: 'hello',
          codeSnippet: null,
          language: null,
          imageUrl: null,
          courseId: null,
          createdAt: new Date(),
          _count: { likes: 3, comments: 2 },
          likes: [{ id: 'like-1' }],
        },
      ]);

      const page = await service.posts('user-1', { limit: 10 });
      expect(page.data[0]).toMatchObject({
        likeCount: 3,
        commentCount: 2,
        likedByMe: true,
      });
    });

    it('does not notify the author for their own like', async () => {
      const { service, prisma, notifications } = buildService();
      prisma.socialPost.findUnique.mockResolvedValueOnce({
        id: 'post-1',
        authorId: 'user-1',
      });

      await service.like('user-1', 'post-1');
      expect(prisma.postLike.upsert).toHaveBeenCalled();
      expect(notifications.create).not.toHaveBeenCalled();
    });

    it('notifies the author when another user likes or comments', async () => {
      const { service, notifications } = buildService();
      await service.like('user-1', 'post-1');
      expect(notifications.create).toHaveBeenCalledWith(
        'user-2',
        NotificationType.POST_LIKE,
        expect.any(String),
        undefined,
        expect.objectContaining({ postId: 'post-1' }),
      );

      await service.comment('user-1', 'post-1', { content: 'nice' });
      expect(notifications.create).toHaveBeenLastCalledWith(
        'user-2',
        NotificationType.POST_COMMENT,
        expect.any(String),
        'nice',
        expect.objectContaining({ postId: 'post-1' }),
      );
    });

    it('only lets the author delete a post', async () => {
      const { service, prisma } = buildService();
      await expect(service.deletePost('user-1', 'post-1')).rejects.toMatchObject({
        code: 'FORBIDDEN',
      });

      prisma.socialPost.findUnique.mockResolvedValueOnce({
        id: 'post-1',
        authorId: 'user-1',
      });
      expect(await service.deletePost('user-1', 'post-1')).toEqual({
        deleted: true,
      });
      expect(prisma.socialPost.delete).toHaveBeenCalledWith({
        where: { id: 'post-1' },
      });
    });

    it('unlikes by deleting the post/user like row', async () => {
      const { service, prisma } = buildService();
      expect(await service.unlike('user-1', 'post-1')).toEqual({ liked: false });
      expect(prisma.postLike.deleteMany).toHaveBeenCalledWith({
        where: { postId: 'post-1', userId: 'user-1' },
      });
    });
  });

  describe('moderation', () => {
    it('blocks a user, drops the friendship and cancels pending requests', async () => {
      const { service, prisma, audit } = buildService();

      expect(await service.block('user-1', { userId: 'user-2' })).toEqual({
        blocked: true,
      });

      expect(prisma.userBlock.upsert).toHaveBeenCalledWith(
        expect.objectContaining({
          where: { blockerId_blockedId: { blockerId: 'user-1', blockedId: 'user-2' } },
        }),
      );
      expect(prisma.friendship.deleteMany).toHaveBeenCalled();
      expect(prisma.friendRequest.updateMany).toHaveBeenCalledWith(
        expect.objectContaining({ data: { status: 'CANCELLED' } }),
      );
      expect(audit.record).toHaveBeenCalledWith(
        expect.objectContaining({ action: 'social.user_blocked' }),
      );
    });

    it('refuses to block yourself', async () => {
      const { service } = buildService();
      await expect(
        service.block('user-1', { userId: 'user-1' }),
      ).rejects.toMatchObject({ code: 'CANNOT_BLOCK_SELF' });
    });

    it('hides a blocked author\'s posts from the feed', async () => {
      const { service, prisma } = buildService();
      prisma.userBlock.findMany.mockResolvedValueOnce([
        { blockerId: 'user-1', blockedId: 'user-9' },
      ]);

      await service.posts('user-1', { limit: 20 });

      expect(prisma.socialPost.findMany).toHaveBeenCalledWith(
        expect.objectContaining({
          where: expect.objectContaining({ authorId: { notIn: ['user-9'] } }),
        }),
      );
    });

    it('hides a single post from a blocked author as not found', async () => {
      const { service, prisma } = buildService();
      prisma.socialPost.findUnique.mockResolvedValueOnce({
        id: 'post-1',
        authorId: 'user-9',
      });
      prisma.userBlock.findMany.mockResolvedValueOnce([
        { blockerId: 'user-9', blockedId: 'user-1' },
      ]);

      await expect(service.post('user-1', 'post-1')).rejects.toMatchObject({
        code: 'POST_NOT_FOUND',
      });
    });

    it('prevents blocked users from liking or commenting', async () => {
      const { service, prisma } = buildService();
      prisma.userBlock.findFirst.mockResolvedValue({ id: 'block-1' });

      await expect(service.like('user-1', 'post-1')).rejects.toMatchObject({
        code: 'BLOCKED',
      });
      await expect(
        service.comment('user-1', 'post-1', { content: 'hi' }),
      ).rejects.toMatchObject({ code: 'BLOCKED' });
    });

    it('prevents friend requests across a block', async () => {
      const { service, prisma } = buildService();
      prisma.userBlock.findFirst.mockResolvedValue({ id: 'block-1' });

      await expect(
        service.sendRequest('user-1', { receiverId: 'user-2' }),
      ).rejects.toMatchObject({ code: 'BLOCKED' });
    });

    it('creates a report, deduplicates open ones and audits it', async () => {
      const { service, prisma, audit } = buildService();

      const created = await service.report('user-1', {
        targetType: 'USER' as never,
        targetId: 'user-2',
        reason: 'SPAM' as never,
      });
      expect(created).toMatchObject({ id: 'report-1', duplicate: false });
      expect(audit.record).toHaveBeenCalledWith(
        expect.objectContaining({ action: 'moderation.report_created' }),
      );

      prisma.contentReport.findFirst.mockResolvedValueOnce({ id: 'report-0' });
      const duplicate = await service.report('user-1', {
        targetType: 'USER' as never,
        targetId: 'user-2',
        reason: 'SPAM' as never,
      });
      expect(duplicate).toMatchObject({ id: 'report-0', duplicate: true });
      expect(prisma.contentReport.create).toHaveBeenCalledTimes(1);
    });

    it('rejects reports for missing targets and self-reports', async () => {
      const { service, prisma } = buildService();
      prisma.user.findUnique.mockResolvedValueOnce(null);
      await expect(
        service.report('user-1', {
          targetType: 'USER' as never,
          targetId: 'ghost',
          reason: 'SPAM' as never,
        }),
      ).rejects.toMatchObject({ code: 'TARGET_NOT_FOUND' });

      prisma.user.findUnique.mockResolvedValueOnce({ id: 'user-1' });
      await expect(
        service.report('user-1', {
          targetType: 'USER' as never,
          targetId: 'user-1',
          reason: 'SPAM' as never,
        }),
      ).rejects.toMatchObject({ code: 'CANNOT_REPORT_SELF' });
    });

    it('resolves an open report once', async () => {
      const { service, prisma, audit } = buildService();
      prisma.contentReport.findUnique.mockResolvedValueOnce({
        id: 'report-1',
        status: 'OPEN',
        targetType: 'POST',
        targetId: 'post-1',
      });

      const resolved = await service.resolveReport('mod-1', 'report-1', {
        status: 'RESOLVED' as never,
        resolution: 'Content removed',
      });
      expect(resolved).toEqual({ id: 'report-1', status: 'RESOLVED' });
      expect(audit.record).toHaveBeenCalledWith(
        expect.objectContaining({ action: 'moderation.report_resolved' }),
      );

      prisma.contentReport.findUnique.mockResolvedValueOnce({
        id: 'report-1',
        status: 'RESOLVED',
      });
      await expect(
        service.resolveReport('mod-1', 'report-1', { status: 'DISMISSED' as never }),
      ).rejects.toMatchObject({ code: 'REPORT_ALREADY_RESOLVED' });
    });
  });
});
