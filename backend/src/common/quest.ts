import { QuestKind, XPReason } from '@prisma/client';
import { startOfUtcDay } from './streak';

export const QUEST_TARGETS: Record<QuestKind, number> = {
  LESSONS: 3,
  QUIZZES: 1,
  XP: 100,
  STREAK: 1,
};

const DEFAULT_QUEST_REWARD = 30;

interface QuestRecord {
  progress: number;
  completedAt: Date | null;
  xpReward: number;
}

interface QuestStore {
  findUnique(args: {
    where: {
      userId_kind_date: { userId: string; kind: QuestKind; date: Date };
    };
  }): Promise<QuestRecord | null>;
  upsert(args: {
    where: {
      userId_kind_date: { userId: string; kind: QuestKind; date: Date };
    };
    create: {
      userId: string;
      kind: QuestKind;
      date: Date;
      target: number;
      progress: number;
      completedAt?: Date;
    };
    update: { progress: number; completedAt?: Date };
  }): Promise<unknown>;
}

/** Shared daily-quest progression used by lessons, quizzes and streaks.
 * Returns true exactly once, on the transition to completed, so the reward
 * is never paid twice. */
export async function advanceDailyQuest(
  dailyQuest: QuestStore,
  award: (
    amount: number,
    reason: XPReason,
    referenceId: string,
  ) => Promise<unknown>,
  userId: string,
  kind: QuestKind,
  amount: number,
  now: Date = new Date(),
): Promise<boolean> {
  const date = startOfUtcDay(now);
  const target = QUEST_TARGETS[kind];
  const where = { userId_kind_date: { userId, kind, date } };
  const quest = await dailyQuest.findUnique({ where });

  if (quest?.completedAt) return false;

  const progress = (quest?.progress ?? 0) + amount;
  const completed = progress >= target;
  await dailyQuest.upsert({
    where,
    create: {
      userId,
      kind,
      date,
      target,
      progress: Math.min(progress, target),
      ...(completed ? { completedAt: now } : {}),
    },
    update: {
      progress: Math.min(progress, target),
      ...(completed ? { completedAt: now } : {}),
    },
  });

  if (completed) {
    // The XP ledger dedupes on (user, reason, referenceId). The key MUST be
    // scoped to the UTC day (and kind): a bare kind would make the first
    // quest completion of that kind the only one ever paid, because every
    // later day's reward would look like the same award.
    const dayKey = date.toISOString().slice(0, 10);
    await award(
      quest?.xpReward ?? DEFAULT_QUEST_REWARD,
      XPReason.DAILY_QUEST,
      `quest:${kind}:${dayKey}`,
    );
  }
  return completed;
}
