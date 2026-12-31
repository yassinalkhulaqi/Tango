import { THROTTLER_LIMIT } from '@nestjs/throttler/dist/throttler.constants';
import { QuizController } from '../modules/quiz/quiz.controller';
import { ProgressController } from '../modules/progress/progress.controller';
import { StreaksController } from '../modules/streaks/streaks.controller';
import { SocialController } from '../modules/social/social.controller';
import { UsersController } from '../modules/users/users.controller';

// The default throttler bucket is the one active for non-auth routes; the
// @Throttle({ default: ... }) metadata is stored under LIMIT + throttler name.
const defaultLimitKey = `${THROTTLER_LIMIT}default`;

function limitOf(method: (...args: never[]) => unknown): number | undefined {
  return Reflect.getMetadata(defaultLimitKey, method) as number | undefined;
}

describe('write-endpoint rate-limit policy', () => {
  it('tightens the XP-farming and abuse-sensitive writes', () => {
    expect(limitOf(QuizController.prototype.submit)).toBe(20);
    expect(limitOf(ProgressController.prototype.completeLesson)).toBe(30);
    expect(limitOf(StreaksController.prototype.checkIn)).toBe(12);
    expect(limitOf(SocialController.prototype.sendRequest)).toBe(10);
    expect(limitOf(UsersController.prototype.uploadAvatar)).toBe(6);
  });
});
