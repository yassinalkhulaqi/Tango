export interface ReviewSchedule {
  intervalDays: number;
  ease: number;
  repetitions: number;
  lapses: number;
}

export interface ReviewOutcome extends ReviewSchedule {
  dueAt: Date;
}

export const MIN_EASE = 1.3;
export const MAX_EASE = 3.0;
export const MAX_INTERVAL_DAYS = 365;

const DAY_MS = 86_400_000;

function round2(value: number): number {
  return Math.round(value * 100) / 100;
}

/// SM-2-style scheduler: a wrong answer resets the streak and lowers the ease,
/// a right answer grows the interval (1 day, 3 days, then interval x ease).
/// Pure so the policy is testable with a fixed clock.
export function scheduleReview(
  schedule: ReviewSchedule,
  correct: boolean,
  now: Date = new Date(),
): ReviewOutcome {
  if (!correct) {
    return {
      intervalDays: 1,
      ease: Math.max(MIN_EASE, round2(schedule.ease - 0.2)),
      repetitions: 0,
      lapses: schedule.lapses + 1,
      dueAt: new Date(now.getTime() + DAY_MS),
    };
  }
  const repetitions = schedule.repetitions + 1;
  const ease = Math.min(MAX_EASE, round2(schedule.ease + 0.1));
  const intervalDays =
    repetitions === 1
      ? 1
      : repetitions === 2
        ? 3
        : Math.min(
            MAX_INTERVAL_DAYS,
            Math.max(
              1,
              Math.round(Math.max(1, schedule.intervalDays) * ease),
            ),
          );
  return {
    intervalDays,
    ease,
    repetitions,
    lapses: schedule.lapses,
    dueAt: new Date(now.getTime() + intervalDays * DAY_MS),
  };
}
