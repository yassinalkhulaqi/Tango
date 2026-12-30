import { HttpStatus, Injectable } from '@nestjs/common';
import {
  FriendRequestStatus,
  NotificationType,
  Prisma,
  ReportStatus,
  ReportTargetType,
} from '@prisma/client';
import { ApiError } from '../../common/api-error';
import { paginate, Paginated } from '../../common/pagination';
import { PrismaService } from '../../prisma/prisma.service';
import { AuditService } from '../audit/audit.service';
import { LeaderboardService } from '../leaderboard/leaderboard.service';
import { NotificationsService } from '../notifications/notifications.service';
import {
  BlockUserDto,
  CreateCommentDto,
  CreateFriendRequestDto,
  CreatePostDto,
  CreateReportDto,
  ListCommentsDto,
  ListFriendRequestsDto,
  ListPostsDto,
  ListReportsDto,
  ResolveReportDto,
} from './dto/social.dto';

const PROFILE_SELECT = {
  id: true,
  displayName: true,
  avatarUrl: true,
  xp: true,
  level: true,
  streakCount: true,
} as const;

@Injectable()
export class SocialService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly leaderboard: LeaderboardService,
    private readonly audit: AuditService,
    private readonly notifications: NotificationsService,
  ) {}

  /// Users connected to [userId] by a block in either direction.
  private async relatedBlockIds(userId: string): Promise<string[]> {
    const rows = await this.prisma.userBlock.findMany({
      where: { OR: [{ blockerId: userId }, { blockedId: userId }] },
      select: { blockerId: true, blockedId: true },
    });
    const ids = new Set<string>();
    for (const row of rows) {
      ids.add(row.blockerId === userId ? row.blockedId : row.blockerId);
    }
    return [...ids];
  }

  private async assertNotBlocked(userId: string, otherId: string): Promise<void> {
    if (userId === otherId) return;
    const blocked = await this.prisma.userBlock.findFirst({
      where: {
        OR: [
          { blockerId: userId, blockedId: otherId },
          { blockerId: otherId, blockedId: userId },
        ],
      },
      select: { id: true },
    });
    if (blocked) {
      throw new ApiError(
        HttpStatus.FORBIDDEN,
        'BLOCKED',
        'This interaction is not available between these accounts',
      );
    }
  }

  async block(userId: string, dto: BlockUserDto) {
    const blockedId = dto.userId;
    if (blockedId === userId) {
      throw new ApiError(
        HttpStatus.BAD_REQUEST,
        'CANNOT_BLOCK_SELF',
        'You cannot block yourself',
      );
    }
    const target = await this.prisma.user.findUnique({
      where: { id: blockedId },
      select: { id: true },
    });
    if (!target) {
      throw new ApiError(HttpStatus.NOT_FOUND, 'USER_NOT_FOUND', 'User not found');
    }
    await this.prisma.$transaction([
      this.prisma.userBlock.upsert({
        where: { blockerId_blockedId: { blockerId: userId, blockedId } },
        create: { blockerId: userId, blockedId },
        update: {},
      }),
      this.prisma.friendship.deleteMany({
        where: {
          OR: [
            { userId, friendId: blockedId },
            { userId: blockedId, friendId: userId },
          ],
        },
      }),
      this.prisma.friendRequest.updateMany({
        where: {
          status: FriendRequestStatus.PENDING,
          OR: [
            { senderId: userId, receiverId: blockedId },
            { senderId: blockedId, receiverId: userId },
          ],
        },
        data: { status: FriendRequestStatus.CANCELLED },
      }),
    ]);
    await this.leaderboard.syncFriendLeaderboards(userId).catch(() => undefined);
    await this.leaderboard
      .syncFriendLeaderboards(blockedId)
      .catch(() => undefined);
    await this.audit.record({
      actorId: userId,
      action: 'social.user_blocked',
      targetType: 'user',
      targetId: blockedId,
    });
    return { blocked: true };
  }

  async unblock(userId: string, blockedId: string) {
    const result = await this.prisma.userBlock.deleteMany({
      where: { blockerId: userId, blockedId },
    });
    if (result.count > 0) {
      await this.audit.record({
        actorId: userId,
        action: 'social.user_unblocked',
        targetType: 'user',
        targetId: blockedId,
      });
    }
    return { unblocked: result.count > 0 };
  }

  async blockedUsers(userId: string): Promise<Paginated<any>> {
    const rows = await this.prisma.userBlock.findMany({
      where: { blockerId: userId },
      orderBy: [{ createdAt: 'desc' }, { id: 'asc' }],
      select: { id: true, createdAt: true, blocked: { select: PROFILE_SELECT } },
    });
    return paginate(rows, rows.length || 1);
  }

  async sendRequest(userId: string, dto: CreateFriendRequestDto) {
    if (userId === dto.receiverId) {
      throw new ApiError(HttpStatus.BAD_REQUEST, 'CANNOT_FRIEND_SELF', 'Cannot friend yourself');
    }
    await this.assertNotBlocked(userId, dto.receiverId);
    const receiver = await this.prisma.user.findUnique({
      where: { id: dto.receiverId },
      select: { id: true },
    });
    if (!receiver) {
      throw new ApiError(HttpStatus.NOT_FOUND, 'USER_NOT_FOUND', 'User not found');
    }
    const existingFriend = await this.prisma.friendship.findFirst({
      where: {
        OR: [
          { userId, friendId: dto.receiverId },
          { userId: dto.receiverId, friendId: userId },
        ],
      },
      select: { id: true },
    });
    if (existingFriend) {
      throw new ApiError(HttpStatus.CONFLICT, 'ALREADY_FRIENDS', 'Already friends');
    }
    const pending = await this.prisma.friendRequest.findFirst({
      where: {
        status: FriendRequestStatus.PENDING,
        OR: [
          { senderId: userId, receiverId: dto.receiverId },
          { senderId: dto.receiverId, receiverId: userId },
        ],
      },
      select: { id: true },
    });
    if (pending) {
      throw new ApiError(HttpStatus.CONFLICT, 'REQUEST_PENDING', 'A friend request is already pending');
    }
    let request;
    try {
      request = await this.prisma.friendRequest.create({
        data: {
          senderId: userId,
          receiverId: dto.receiverId,
          ...(dto.message ? { message: dto.message } : {}),
        },
      });
    } catch (error) {
      // Concurrent request for the same unordered pair won the unique
      // pending-pair index; report the conflict instead of a 500.
      if (
        error instanceof Prisma.PrismaClientKnownRequestError &&
        error.code === 'P2002'
      ) {
        throw new ApiError(
          HttpStatus.CONFLICT,
          'REQUEST_PENDING',
          'A friend request is already pending',
        );
      }
      throw error;
    }
    await this.notifications.create(
      dto.receiverId,
      NotificationType.FRIEND_REQUEST,
      'New friend request',
      dto.message ?? 'Someone wants to be your friend.',
      { requestId: request.id, senderId: userId },
    );
    return request;
  }

  async requests(
    userId: string,
    query: ListFriendRequestsDto,
  ): Promise<Paginated<any>> {
    const limit = query.limit ?? 20;
    const direction = query.direction ?? 'incoming';
    const rows = await this.prisma.friendRequest.findMany({
      where: {
        ...(direction === 'incoming' ? { receiverId: userId } : { senderId: userId }),
        ...(query.status ? { status: query.status } : {}),
      },
      take: limit + 1,
      ...(query.cursor ? { cursor: { id: query.cursor }, skip: 1 } : {}),
      orderBy: [{ createdAt: 'desc' }, { id: 'asc' }],
      include: {
        sender: { select: PROFILE_SELECT },
        receiver: { select: PROFILE_SELECT },
      },
    });
    return paginate(rows, limit);
  }

  async accept(userId: string, requestId: string) {
    const request = await this.prisma.friendRequest.findUnique({
      where: { id: requestId },
    });
    if (!request) {
      throw new ApiError(HttpStatus.NOT_FOUND, 'REQUEST_NOT_FOUND', 'Friend request not found');
    }
    if (request.receiverId !== userId) {
      throw new ApiError(HttpStatus.FORBIDDEN, 'FORBIDDEN', 'Only the receiver can accept');
    }
    if (request.status !== FriendRequestStatus.PENDING) {
      throw new ApiError(HttpStatus.CONFLICT, 'REQUEST_ALREADY_HANDLED', 'Request was already handled');
    }
    await this.assertNotBlocked(userId, request.senderId);
    await this.prisma.$transaction([
      this.prisma.friendRequest.update({
        where: { id: requestId },
        data: { status: FriendRequestStatus.ACCEPTED },
      }),
      this.prisma.friendship.upsert({
        where: {
          userId_friendId: { userId, friendId: request.senderId },
        },
        create: { userId, friendId: request.senderId },
        update: {},
      }),
      this.prisma.friendship.upsert({
        where: {
          userId_friendId: { userId: request.senderId, friendId: userId },
        },
        create: { userId: request.senderId, friendId: userId },
        update: {},
      }),
    ]);
    await this.notifications.create(
      request.senderId,
      NotificationType.FRIEND_ACCEPTED,
      'Friend request accepted',
      'You are now friends on CodeBro.',
      { userId },
    );
    await this.leaderboard.syncFriendLeaderboards(userId).catch(() => undefined);
    await this.leaderboard.syncFriendLeaderboards(request.senderId).catch(() => undefined);
    return { requestId, status: FriendRequestStatus.ACCEPTED, friendId: request.senderId };
  }

  async reject(userId: string, requestId: string) {
    const request = await this.prisma.friendRequest.findUnique({
      where: { id: requestId },
    });
    if (!request) {
      throw new ApiError(HttpStatus.NOT_FOUND, 'REQUEST_NOT_FOUND', 'Friend request not found');
    }
    if (request.receiverId !== userId) {
      throw new ApiError(HttpStatus.FORBIDDEN, 'FORBIDDEN', 'Only the receiver can reject');
    }
    if (request.status !== FriendRequestStatus.PENDING) {
      throw new ApiError(HttpStatus.CONFLICT, 'REQUEST_ALREADY_HANDLED', 'Request was already handled');
    }
    await this.prisma.friendRequest.update({
      where: { id: requestId },
      data: { status: FriendRequestStatus.REJECTED },
    });
    return { requestId, status: FriendRequestStatus.REJECTED };
  }

  async friends(userId: string, query: ListFriendRequestsDto): Promise<Paginated<any>> {
    const limit = query.limit ?? 20;
    const excluded = await this.relatedBlockIds(userId);
    const rows = await this.prisma.friendship.findMany({
      where: { userId, ...(excluded.length ? { friendId: { notIn: excluded } } : {}) },
      take: limit + 1,
      ...(query.cursor ? { cursor: { id: query.cursor }, skip: 1 } : {}),
      orderBy: [{ createdAt: 'desc' }, { id: 'asc' }],
      select: { friend: { select: PROFILE_SELECT } },
    });
    return paginate(
      rows.map((row) => ({ ...row.friend, id: row.friend.id })),
      limit,
    );
  }

  async removeFriend(userId: string, friendId: string) {
    const result = await this.prisma.friendship.deleteMany({
      where: {
        OR: [
          { userId, friendId },
          { userId: friendId, friendId: userId },
        ],
      },
    });
    await this.leaderboard.syncFriendLeaderboards(userId).catch(() => undefined);
    return { removed: result.count > 0 };
  }

  async createPost(userId: string, dto: CreatePostDto) {
    if (dto.courseId) {
      const course = await this.prisma.course.findUnique({
        where: { id: dto.courseId },
        select: { id: true },
      });
      if (!course) {
        throw new ApiError(HttpStatus.NOT_FOUND, 'COURSE_NOT_FOUND', 'Course not found');
      }
    }
    return this.prisma.socialPost.create({
      data: {
        authorId: userId,
        content: dto.content,
        ...(dto.imageUrl ? { imageUrl: dto.imageUrl } : {}),
        ...(dto.codeSnippet ? { codeSnippet: dto.codeSnippet } : {}),
        ...(dto.language ? { language: dto.language } : {}),
        ...(dto.courseId ? { courseId: dto.courseId } : {}),
      },
    });
  }

  async posts(userId: string, query: ListPostsDto): Promise<Paginated<any>> {
    const limit = query.limit ?? 20;
    const excluded = await this.relatedBlockIds(userId);
    const rows = await this.prisma.socialPost.findMany({
      where: {
        ...(excluded.length ? { authorId: { notIn: excluded } } : {}),
        ...(query.authorId ? { authorId: query.authorId } : {}),
        ...(query.courseId ? { courseId: query.courseId } : {}),
      },
      take: limit + 1,
      ...(query.cursor ? { cursor: { id: query.cursor }, skip: 1 } : {}),
      orderBy: [{ createdAt: 'desc' }, { id: 'asc' }],
      include: {
        author: { select: PROFILE_SELECT },
        _count: { select: { likes: true, comments: true } },
        likes: { where: { userId }, select: { id: true } },
      },
    });
    return paginate(
      rows.map((post) => ({
        id: post.id,
        author: post.author,
        content: post.content,
        codeSnippet: post.codeSnippet,
        language: post.language,
        imageUrl: post.imageUrl,
        courseId: post.courseId,
        createdAt: post.createdAt,
        likeCount: post._count.likes,
        commentCount: post._count.comments,
        likedByMe: post.likes.length > 0,
      })),
      limit,
    );
  }

  async post(userId: string, postId: string) {
    const post = await this.prisma.socialPost.findUnique({
      where: { id: postId },
      include: {
        author: { select: PROFILE_SELECT },
        _count: { select: { likes: true, comments: true } },
        likes: { where: { userId }, select: { id: true } },
      },
    });
    if (!post) {
      throw new ApiError(HttpStatus.NOT_FOUND, 'POST_NOT_FOUND', 'Post not found');
    }
    const excluded = await this.relatedBlockIds(userId);
    if (excluded.includes(post.authorId)) {
      throw new ApiError(HttpStatus.NOT_FOUND, 'POST_NOT_FOUND', 'Post not found');
    }
    return {
      id: post.id,
      author: post.author,
      content: post.content,
      codeSnippet: post.codeSnippet,
      language: post.language,
      imageUrl: post.imageUrl,
      courseId: post.courseId,
      createdAt: post.createdAt,
      likeCount: post._count.likes,
      commentCount: post._count.comments,
      likedByMe: post.likes.length > 0,
    };
  }

  async deletePost(userId: string, postId: string) {
    const post = await this.prisma.socialPost.findUnique({
      where: { id: postId },
      select: { authorId: true },
    });
    if (!post) {
      throw new ApiError(HttpStatus.NOT_FOUND, 'POST_NOT_FOUND', 'Post not found');
    }
    if (post.authorId !== userId) {
      throw new ApiError(HttpStatus.FORBIDDEN, 'FORBIDDEN', 'Only the author can delete a post');
    }
    await this.prisma.socialPost.delete({ where: { id: postId } });
    return { deleted: true };
  }

  async like(userId: string, postId: string) {
    const post = await this.prisma.socialPost.findUnique({
      where: { id: postId },
      select: { authorId: true },
    });
    if (!post) {
      throw new ApiError(HttpStatus.NOT_FOUND, 'POST_NOT_FOUND', 'Post not found');
    }
    await this.assertNotBlocked(userId, post.authorId);
    await this.prisma.postLike.upsert({
      where: { postId_userId: { postId, userId } },
      create: { postId, userId },
      update: {},
    });
    if (post.authorId !== userId) {
      await this.notifications.create(
        post.authorId,
        NotificationType.POST_LIKE,
        'Someone liked your post',
        undefined,
        { postId, userId },
      );
    }
    return { liked: true };
  }

  async unlike(userId: string, postId: string) {
    await this.prisma.postLike.deleteMany({ where: { postId, userId } });
    return { liked: false };
  }

  async comment(userId: string, postId: string, dto: CreateCommentDto) {
    const post = await this.prisma.socialPost.findUnique({
      where: { id: postId },
      select: { authorId: true },
    });
    if (!post) {
      throw new ApiError(HttpStatus.NOT_FOUND, 'POST_NOT_FOUND', 'Post not found');
    }
    await this.assertNotBlocked(userId, post.authorId);
    const comment = await this.prisma.postComment.create({
      data: { postId, authorId: userId, content: dto.content },
      include: { author: { select: PROFILE_SELECT } },
    });
    if (post.authorId !== userId) {
      await this.notifications.create(
        post.authorId,
        NotificationType.POST_COMMENT,
        'New comment on your post',
        dto.content,
        { postId, commentId: comment.id, userId },
      );
    }
    return comment;
  }

  async comments(
    userId: string,
    postId: string,
    query: ListCommentsDto,
  ): Promise<Paginated<any>> {
    const limit = query.limit ?? 20;
    const excluded = await this.relatedBlockIds(userId);
    const rows = await this.prisma.postComment.findMany({
      where: {
        postId,
        ...(excluded.length ? { authorId: { notIn: excluded } } : {}),
      },
      take: limit + 1,
      ...(query.cursor ? { cursor: { id: query.cursor }, skip: 1 } : {}),
      orderBy: [{ createdAt: 'asc' }, { id: 'asc' }],
      include: { author: { select: PROFILE_SELECT } },
    });
    return paginate(rows, limit);
  }

  async deleteComment(userId: string, commentId: string) {
    const comment = await this.prisma.postComment.findUnique({
      where: { id: commentId },
      select: { authorId: true },
    });
    if (!comment) {
      throw new ApiError(HttpStatus.NOT_FOUND, 'COMMENT_NOT_FOUND', 'Comment not found');
    }
    if (comment.authorId !== userId) {
      throw new ApiError(HttpStatus.FORBIDDEN, 'FORBIDDEN', 'Only the author can delete a comment');
    }
    await this.prisma.postComment.delete({ where: { id: commentId } });
    return { deleted: true };
  }

  async report(userId: string, dto: CreateReportDto) {
    const ownerId = await this.reportTargetOwner(dto.targetType, dto.targetId);
    if (!ownerId) {
      throw new ApiError(
        HttpStatus.NOT_FOUND,
        'TARGET_NOT_FOUND',
        'The reported content was not found',
      );
    }
    if (ownerId === userId) {
      throw new ApiError(
        HttpStatus.BAD_REQUEST,
        'CANNOT_REPORT_SELF',
        'You cannot report your own content',
      );
    }
    const existing = await this.prisma.contentReport.findFirst({
      where: {
        reporterId: userId,
        targetType: dto.targetType,
        targetId: dto.targetId,
        status: ReportStatus.OPEN,
      },
      select: { id: true },
    });
    if (existing) {
      return { id: existing.id, status: ReportStatus.OPEN, duplicate: true };
    }
    const created = await this.prisma.contentReport.create({
      data: {
        reporterId: userId,
        targetType: dto.targetType,
        targetId: dto.targetId,
        reason: dto.reason,
        ...(dto.details ? { details: dto.details } : {}),
      },
    });
    await this.audit.record({
      actorId: userId,
      action: 'moderation.report_created',
      targetType: dto.targetType.toLowerCase(),
      targetId: dto.targetId,
      metadata: { reportId: created.id, reason: dto.reason },
    });
    return { id: created.id, status: created.status, duplicate: false };
  }

  private async reportTargetOwner(
    type: ReportTargetType,
    id: string,
  ): Promise<string | null> {
    switch (type) {
      case ReportTargetType.USER: {
        const row = await this.prisma.user.findUnique({
          where: { id },
          select: { id: true },
        });
        return row?.id ?? null;
      }
      case ReportTargetType.POST: {
        const row = await this.prisma.socialPost.findUnique({
          where: { id },
          select: { authorId: true },
        });
        return row?.authorId ?? null;
      }
      case ReportTargetType.COMMENT: {
        const row = await this.prisma.postComment.findUnique({
          where: { id },
          select: { authorId: true },
        });
        return row?.authorId ?? null;
      }
    }
  }

  async reports(query: ListReportsDto): Promise<Paginated<any>> {
    const limit = query.limit ?? 20;
    const rows = await this.prisma.contentReport.findMany({
      where: {
        ...(query.status ? { status: query.status } : {}),
        ...(query.targetType ? { targetType: query.targetType } : {}),
      },
      take: limit + 1,
      ...(query.cursor ? { cursor: { id: query.cursor }, skip: 1 } : {}),
      orderBy: [{ createdAt: 'desc' }, { id: 'asc' }],
      include: {
        reporter: { select: PROFILE_SELECT },
        reviewedBy: { select: PROFILE_SELECT },
      },
    });
    return paginate(rows, limit);
  }

  async resolveReport(
    reviewerId: string,
    reportId: string,
    dto: ResolveReportDto,
  ) {
    const report = await this.prisma.contentReport.findUnique({
      where: { id: reportId },
    });
    if (!report) {
      throw new ApiError(
        HttpStatus.NOT_FOUND,
        'REPORT_NOT_FOUND',
        'Report not found',
      );
    }
    if (report.status !== ReportStatus.OPEN) {
      throw new ApiError(
        HttpStatus.CONFLICT,
        'REPORT_ALREADY_RESOLVED',
        'Report was already reviewed',
      );
    }
    const updated = await this.prisma.contentReport.update({
      where: { id: reportId },
      data: {
        status: dto.status,
        resolution: dto.resolution ?? null,
        reviewedById: reviewerId,
        reviewedAt: new Date(),
      },
    });
    await this.audit.record({
      actorId: reviewerId,
      action: 'moderation.report_resolved',
      targetType: report.targetType.toLowerCase(),
      targetId: report.targetId,
      metadata: { reportId, status: dto.status },
    });
    return { id: updated.id, status: updated.status };
  }
}
