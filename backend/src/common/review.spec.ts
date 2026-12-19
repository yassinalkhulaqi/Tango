import { MAX_EASE, MAX_INTERVAL_DAYS, MIN_EASE, scheduleReview } from './review';

const now = new Date('2026-12-19T12:00:00.000Z');
const fresh = { intervalDays: 0, ease: 2.5, repetitions: 0, lapses: 0 };

describe('scheduleReview', () => {
  it('schedules the first correct answer one day out', () => {
    const outcome = scheduleReview(fresh, true, now);
    expect(outcome).toMatchObject({ intervalDays: 1, repetitions: 1, lapses: 0 });
    expect(outcome.ease).toBe(2.6);
    expect(outcome.dueAt.toISOString()).toBe('2026-12-20T12:00:00.000Z');
  });

  it('schedules the second correct answer three days out', () => {
    const outcome = scheduleReview(
      { intervalDays: 1, ease: 2.6, repetitions: 1, lapses: 0 },
      true,
      now,
    );
    expect(outcome.intervalDays).toBe(3);
    expect(outcome.repetitions).toBe(2);
  });

  it('grows later intervals by the ease factor', () => {
    const outcome = scheduleReview(
      { intervalDays: 3, ease: 2.7, repetitions: 2, lapses: 0 },
      true,
      now,
    );
    expect(outcome.intervalDays).toBe(8); // round(3 * 2.8)
    expect(outcome.repetitions).toBe(3);
  });

  it('resets on a wrong answer and lowers the ease', () => {
    const outcome = scheduleReview(
      { intervalDays: 21, ease: 2.6, repetitions: 4, lapses: 1 },
      false,
      now,
    );
    expect(outcome).toMatchObject({
      intervalDays: 1,
      repetitions: 0,
      lapses: 2,
      ease: 2.4,
    });
    expect(outcome.dueAt.toISOString()).toBe('2026-12-20T12:00:00.000Z');
  });

  it('never drops the ease below the floor or raises it above the cap', () => {
    let low = { intervalDays: 1, ease: MIN_EASE, repetitions: 0, lapses: 0 };
    low = scheduleReview(low, false, now);
    expect(low.ease).toBe(MIN_EASE);

    let high = { intervalDays: 1, ease: MAX_EASE, repetitions: 0, lapses: 0 };
    high = scheduleReview(high, true, now);
    expect(high.ease).toBe(MAX_EASE);
  });

  it('caps very long intervals', () => {
    const outcome = scheduleReview(
      { intervalDays: 300, ease: 3, repetitions: 9, lapses: 0 },
      true,
      now,
    );
    expect(outcome.intervalDays).toBe(MAX_INTERVAL_DAYS);
  });
});
