import { HttpStatus, Injectable } from '@nestjs/common';
import { Prisma, XPReason } from '@prisma/client';
import { ApiError } from '../../common/api-error';
import { paginate, Paginated, PaginationQueryDto } from '../../common/pagination';
import { PrismaService } from '../../prisma/prisma.service';
import { applyXp } from '../../common/xp';
import { LeaderboardService } from '../leaderboard/leaderboard.service';

export interface XpSummary {
  total: number;
  earnedThisWeek: number;
  transactions: number;
  level: number;
}

export interface XpAwardResult {
  xp: number;
  level: number;
  /** False when an identical (user, reason, reference) award already existed. */
  awarded: boolean;
}

/** Prisma/Postgres errors that mean a concurrent transaction won the race. */
function isRetryableTransactionError(error: unknown): boolean {
  if (
    error instanceof Prisma.PrismaClientKnownRequestError &&
    error.code === 'P2034'
  ) {
    return true;
  }
  const code = (error as { code?: string } | null)?.code;
  // 40001 serialization_failure, 40P01 deadlock_detected.
  return code === '40001' || code === '40P01';
}

function isUniqueViolation(error: unknown): boolean {
  return (
    error instanceof Prisma.PrismaClientKnownRequestError &&
    error.code === 'P2002'
  );
}

const MAX_AWARD_ATTEMPTS = 3;

@Injectable()
export class XpService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly leaderboard: LeaderboardService,
  ) {}

  async award(
    userId: string,
    amount: number,
    reason: XPReason,
    referenceId?: string,
    description?: string,
  ): Promise<XpAwardResult> {
    // Idempotency check, balance update and ledger insert run in one
    // Serializable transaction: two concurrent awards for the same reference
    // (double quiz submit, retried lesson completion) cannot both pass the
    // prior-transaction check and credit XP twice. A partial unique index on
    // XPTransaction is the database-level backstop; a losing transaction is
    // translated into awarded:false instead of surfacing as a 500.
    for (let attempt = 0; attempt < MAX_AWARD_ATTEMPTS; attempt += 1) {
      try {
        const outcome = await this.prisma.$transaction(
          async (tx) => {
            if (referenceId) {
              const prior = await tx.xPTransaction.findFirst({
                where: { userId, reason, referenceId },
                select: { id: true },
              });
              if (prior) {
                const current = await tx.user.findUnique({
                  where: { id: userId },
                  select: { xp: true, level: true },
                });
                return {
                  xp: current?.xp ?? 0,
                  level: current?.level ?? 1,
                  awarded: false,
                };
              }
            }

            const user = await tx.user.findUnique({
              where: { id: userId },
              select: { xp: true },
            });
            if (!user) {
              throw new ApiError(
                HttpStatus.NOT_FOUND,
                'USER_NOT_FOUND',
                'User not found',
              );
            }

            const computed = applyXp(user.xp, amount);
            await tx.user.update({
              where: { id: userId },
              data: { xp: computed.xp, level: computed.level },
            });
            await tx.xPTransaction.create({
              data: { userId, amount, reason, referenceId, description },
            });
            return { ...computed, awarded: true };
          },
          { isolationLevel: 'Serializable' },
        );

        if (outcome.awarded) {
          await this.leaderboard.applyXp(userId, amount).catch(() => undefined);
        }
        return { xp: outcome.xp, level: outcome.level, awarded: outcome.awarded };
      } catch (error) {
        // The unique index rejected a duplicate reference: another request
        // credited this exact award first. Read the committed balance and
        // report the award as a no-op rather than failing the user action.
        if (isUniqueViolation(error) && referenceId) {
          const current = await this.prisma.user.findUnique({
            where: { id: userId },
            select: { xp: true, level: true },
          });
          return {
            xp: current?.xp ?? 0,
            level: current?.level ?? 1,
            awarded: false,
          };
        }
        if (
          isRetryableTransactionError(error) &&
          attempt < MAX_AWARD_ATTEMPTS - 1
        ) {
          await new Promise((resolve) =>
            setTimeout(resolve, 10 * (attempt + 1)),
          );
          continue;
        }
        throw error;
      }
    }
    // Unreachable: the loop either returns or rethrows.
    throw new Error('XP award failed after retries');
  }

  async ledger(userId: string, query: PaginationQueryDto): Promise<Paginated<{
    id: string;
    amount: number;
    reason: XPReason;
    description: string | null;
    referenceId: string | null;
    createdAt: Date;
  }>> {
    const limit = query.limit ?? 20;
    const rows = await this.prisma.xPTransaction.findMany({
      where: { userId },
      take: limit + 1,
      ...(query.cursor ? { cursor: { id: query.cursor }, skip: 1 } : {}),
      orderBy: [{ createdAt: 'desc' }, { id: 'asc' }],
    });
    return paginate(rows, limit);
  }

  async summary(userId: string): Promise<XpSummary> {
    const weekStart = new Date(Date.now() - 7 * 24 * 60 * 60 * 1000);
    const [user, aggregate, weekly] = await Promise.all([
      this.prisma.user.findUnique({ where: { id: userId }, select: { xp: true, level: true } }),
      this.prisma.xPTransaction.aggregate({
        where: { userId },
        _count: { _all: true },
      }),
      this.prisma.xPTransaction.aggregate({
        where: { userId, createdAt: { gte: weekStart } },
        _sum: { amount: true },
      }),
    ]);
    return {
      total: user?.xp ?? 0,
      level: user?.level ?? 1,
      earnedThisWeek: weekly._sum.amount ?? 0,
      transactions: aggregate._count._all,
    };
  }
}
