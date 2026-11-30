import { FriendRequestStatus, NotificationType } from '@prisma/client';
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
    $transaction: jest.fn().mockResolvedValue([]),
  };
  const leaderboard = {
    syncFriendLeaderboards: jest.fn().mockResolvedValue(undefined),
  };
  return {
    service: new SocialService(prisma as never, leaderboard as never),
    prisma,
    leaderboard,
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
      const { service, prisma } = buildService();
      await service.sendRequest('user-1', {
        receiverId: 'user-2',
        message: 'Lets connect',
      });

      expect(prisma.friendRequest.create).toHaveBeenCalledWith({
        data: { senderId: 'user-1', receiverId: 'user-2', message: 'Lets connect' },
      });
      expect(prisma.notification.create).toHaveBeenCalledWith({
        data: expect.objectContaining({
          userId: 'user-2',
          type: NotificationType.FRIEND_REQUEST,
        }),
      });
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
      const { service, prisma } = buildService();
      prisma.socialPost.findUnique.mockResolvedValueOnce({
        id: 'post-1',
        authorId: 'user-1',
      });

      await service.like('user-1', 'post-1');
      expect(prisma.postLike.upsert).toHaveBeenCalled();
      expect(prisma.notification.create).not.toHaveBeenCalled();
    });

    it('notifies the author when another user likes or comments', async () => {
      const { service, prisma } = buildService();
      await service.like('user-1', 'post-1');
      expect(prisma.notification.create).toHaveBeenCalledWith({
        data: expect.objectContaining({ type: NotificationType.POST_LIKE }),
      });

      await service.comment('user-1', 'post-1', { content: 'nice' });
      expect(prisma.notification.create).toHaveBeenLastCalledWith({
        data: expect.objectContaining({
          type: NotificationType.POST_COMMENT,
          body: 'nice',
        }),
      });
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
});
