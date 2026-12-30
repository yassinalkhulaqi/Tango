import { HttpStatus, Injectable } from '@nestjs/common';
import { ApiError } from '../../common/api-error';
import { paginate, Paginated } from '../../common/pagination';
import { scheduleReview } from '../../common/review';
import { PrismaService } from '../../prisma/prisma.service';
import { AnswerReviewDto, ReviewQueryDto } from './dto/review.dto';

@Injectable()
export class ReviewService {
  constructor(private readonly prisma: PrismaService) {}

  /// Called after a quiz submission: a missed question joins the queue (or is
  /// rescheduled), a correct one only moves an existing entry forward.
  async recordAnswer(
    userId: string,
    quizId: string,
    questionId: string,
    correct: boolean,
  ) {
    const existing = await this.prisma.reviewItem.findUnique({
      where: { userId_questionId: { userId, questionId } },
    });
    if (!existing && correct) return null;

    const outcome = scheduleReview(
      {
        intervalDays: existing?.intervalDays ?? 0,
        ease: existing?.ease ?? 2.5,
        repetitions: existing?.repetitions ?? 0,
        lapses: existing?.lapses ?? 0,
      },
      correct,
    );
    const data = { ...outcome, lastReviewedAt: new Date() };
    return this.prisma.reviewItem.upsert({
      where: { userId_questionId: { userId, questionId } },
      create: { userId, quizId, questionId, ...data },
      update: data,
    });
  }

  async due(userId: string, query: ReviewQueryDto): Promise<Paginated<any>> {
    const limit = query.limit ?? 20;
    const rows = await this.prisma.reviewItem.findMany({
      where: { userId, dueAt: { lte: new Date() } },
      take: limit + 1,
      ...(query.cursor ? { cursor: { id: query.cursor }, skip: 1 } : {}),
      orderBy: [{ dueAt: 'asc' }, { id: 'asc' }],
      include: {
        quiz: { select: { id: true, title: true, slug: true } },
        question: {
          select: {
            id: true,
            prompt: true,
            explanation: true,
            options: {
              select: { id: true, label: true, isCorrect: true, order: true },
              orderBy: { order: 'asc' },
            },
          },
        },
      },
    });
    return paginate(rows, limit);
  }

  async stats(userId: string) {
    const now = new Date();
    const [due, total] = await Promise.all([
      this.prisma.reviewItem.count({
        where: { userId, dueAt: { lte: now } },
      }),
      this.prisma.reviewItem.count({ where: { userId } }),
    ]);
    return { due, total };
  }

  async answer(userId: string, itemId: string, dto: AnswerReviewDto) {
    const item = await this.prisma.reviewItem.findFirst({
      where: { id: itemId, userId },
    });
    if (!item) {
      throw new ApiError(
        HttpStatus.NOT_FOUND,
        'REVIEW_ITEM_NOT_FOUND',
        'Review item not found',
      );
    }
    const outcome = scheduleReview(item, dto.correct);
    const updated = await this.prisma.reviewItem.update({
      where: { id: item.id },
      data: { ...outcome, lastReviewedAt: new Date() },
    });
    return {
      id: updated.id,
      dueAt: updated.dueAt,
      intervalDays: updated.intervalDays,
      repetitions: updated.repetitions,
      lapses: updated.lapses,
      ease: updated.ease,
    };
  }
}
