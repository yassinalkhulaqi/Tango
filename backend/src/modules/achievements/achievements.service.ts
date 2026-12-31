import { HttpStatus, Injectable } from '@nestjs/common';
import {
  Badge,
  BadgeCriteriaType,
  EnrollmentStatus,
  NotificationType,
  Prisma,
  XPReason,
} from '@prisma/client';
import { ApiError } from '../../common/api-error';
import { paginate } from '../../common/pagination';
import { PrismaService } from '../../prisma/prisma.service';
import { NotificationsService } from '../notifications/notifications.service';
import { XpService } from '../xp/xp.service';
import { AchievementsQueryDto } from './dto/achievements.dto';

@Injectable()
export class AchievementsService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly xp: XpService,
    private readonly notifications: NotificationsService,
  ) {}

  async listBadges(query: AchievementsQueryDto) {
    const limit = query.limit ?? 20;
    const rows = await this.prisma.badge.findMany({
      take: limit + 1,
      ...(query.cursor ? { cursor: { id: query.cursor }, skip: 1 } : {}),
      orderBy: [{ rarity: 'asc' }, { code: 'asc' }],
    });
    return paginate(rows, limit);
  }

  async myBadges(userId: string, query: AchievementsQueryDto) {
    const limit = query.limit ?? 20;
    const rows = await this.prisma.userBadge.findMany({
      where: { userId },
      take: limit + 1,
      ...(query.cursor ? { cursor: { id: query.cursor }, skip: 1 } : {}),
      orderBy: [{ unlockedAt: 'desc' }, { id: 'asc' }],
      include: { badge: true },
    });
    return paginate(rows, limit);
  }

  async evaluate(userId: string): Promise<{ evaluated: number; unlocked: Badge[] }> {
    const [user, badges, unlocked] = await Promise.all([
      this.prisma.user.findUnique({
        where: { id: userId },
        select: { xp: true, longestStreak: true },
      }),
      this.prisma.badge.findMany(),
      this.prisma.userBadge.findMany({ where: { userId }, select: { badgeId: true } }),
    ]);
    if (!user) {
      throw new ApiError(HttpStatus.NOT_FOUND, 'USER_NOT_FOUND', 'User not found');
    }

    const alreadyUnlocked = new Set(unlocked.map((item) => item.badgeId));
    const newlyUnlocked: Badge[] = [];
    const locked = badges.filter((badge) => !alreadyUnlocked.has(badge.id));
    // One round of counts for the whole evaluation instead of one query per
    // badge (the counts do not change while badges are being unlocked).
    const counters = await this.counters(userId);

    for (const badge of locked) {
      if (!this.qualifies(badge, counters, user.xp, user.longestStreak)) continue;

      try {
        await this.prisma.userBadge.create({
          data: { userId, badgeId: badge.id },
        });
      } catch (error) {
        // A concurrent evaluation unlocked the same badge first (unique
        // user/badge constraint). Skip the duplicate award/notification.
        if (
          error instanceof Prisma.PrismaClientKnownRequestError &&
          error.code === 'P2002'
        ) {
          continue;
        }
        throw error;
      }
      await this.xp.award(
        userId,
        badge.xpReward,
        XPReason.BADGE_UNLOCK,
        badge.id,
        `Badge unlocked: ${badge.name}`,
      );
      await this.notifications.create(
        userId,
        NotificationType.ACHIEVEMENT_UNLOCKED,
        `Badge unlocked: ${badge.name}`,
        badge.description,
        { badgeId: badge.id, code: badge.code },
      );
      newlyUnlocked.push(badge);
    }

    return { evaluated: badges.length, unlocked: newlyUnlocked };
  }

  private async counters(userId: string) {
    const [lessons, quizzes, courses, friends, posts] = await Promise.all([
      this.prisma.lessonProgress.count({ where: { userId, completed: true } }),
      this.prisma.quizAttempt.count({ where: { userId, passed: true } }),
      this.prisma.enrollment.count({
        where: { userId, status: EnrollmentStatus.COMPLETED },
      }),
      this.prisma.friendship.count({ where: { userId } }),
      this.prisma.socialPost.count({ where: { authorId: userId } }),
    ]);
    return { lessons, quizzes, courses, friends, posts };
  }

  private qualifies(
    badge: Badge,
    counters: Awaited<ReturnType<AchievementsService['counters']>>,
    xp: number,
    longestStreak: number,
  ): boolean {
    switch (badge.criteriaType) {
      case BadgeCriteriaType.XP_THRESHOLD:
        return xp >= badge.criteriaValue;
      case BadgeCriteriaType.STREAK_DAYS:
        return longestStreak >= badge.criteriaValue;
      case BadgeCriteriaType.LESSON_COUNT:
        return counters.lessons >= badge.criteriaValue;
      case BadgeCriteriaType.QUIZ_COUNT:
        return counters.quizzes >= badge.criteriaValue;
      case BadgeCriteriaType.COURSE_COUNT:
        return counters.courses >= badge.criteriaValue;
      case BadgeCriteriaType.FRIEND_COUNT:
        return counters.friends >= badge.criteriaValue;
      case BadgeCriteriaType.POST_COUNT:
        return counters.posts >= badge.criteriaValue;
      default:
        return false;
    }
  }
}
