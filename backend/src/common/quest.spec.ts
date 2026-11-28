import { QuestKind, XPReason } from '@prisma/client';
import { advanceDailyQuest } from './quest';

interface QuestState {
  progress: number;
  completedAt: Date | null;
  xpReward: number;
}

function buildStore(initial: QuestState | null = null) {
  let state = initial;
  const findUnique = jest.fn(async () => state);
  const upsert = jest.fn(async (args: { update: Partial<QuestState>; create: Partial<QuestState> }) => {
    state = {
      progress: args.update.progress ?? args.create.progress ?? 0,
      completedAt:
        args.update.completedAt ?? args.create.completedAt ?? null,
      xpReward: state?.xpReward ?? 30,
    };
    return state;
  });
  const award = jest.fn(async () => undefined);
  const advance = (kind: QuestKind, amount: number, now?: Date) =>
    advanceDailyQuest(
      { findUnique, upsert } as never,
      award as never,
      'user-1',
      kind,
      amount,
      now,
    );
  return { advance, findUnique, upsert, award, getState: () => state };
}

const now = new Date('2026-05-10T12:00:00.000Z');

describe('advanceDailyQuest', () => {
  it('completes the STREAK quest in one step and pays its reward once', async () => {
    const { advance, award } = buildStore();
    expect(await advance(QuestKind.STREAK, 1, now)).toBe(true);
    expect(await advance(QuestKind.STREAK, 1, now)).toBe(false);
    expect(award).toHaveBeenCalledTimes(1);
    expect(award).toHaveBeenCalledWith(30, XPReason.DAILY_QUEST, 'STREAK');
  });

  it('accumulates LESSONS progress up to the target', async () => {
    const { advance, award, getState } = buildStore();
    expect(await advance(QuestKind.LESSONS, 1, now)).toBe(false);
    expect(await advance(QuestKind.LESSONS, 1, now)).toBe(false);
    expect(await advance(QuestKind.LESSONS, 1, now)).toBe(true);
    expect(getState()).toMatchObject({ progress: 3, completedAt: now });
    expect(award).toHaveBeenCalledTimes(1);
  });

  it('caps progress at the target', async () => {
    const { advance, getState } = buildStore();
    await advance(QuestKind.QUIZZES, 5, now);
    expect(getState()?.progress).toBe(1);
  });

  it('uses the configured quest reward instead of the fallback', async () => {
    const { advance, award } = buildStore({
      progress: 0,
      completedAt: null,
      xpReward: 75,
    });
    await advance(QuestKind.STREAK, 1, now);
    expect(award).toHaveBeenCalledWith(75, XPReason.DAILY_QUEST, 'STREAK');
  });

  it('keys the quest by UTC day', async () => {
    const { advance, findUnique } = buildStore();
    await advance(QuestKind.XP, 100, now);
    expect(findUnique).toHaveBeenCalledWith({
      where: {
        userId_kind_date: {
          userId: 'user-1',
          kind: QuestKind.XP,
          date: new Date('2026-05-10T00:00:00.000Z'),
        },
      },
    });
  });
});
