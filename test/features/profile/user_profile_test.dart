import 'package:flutter_test/flutter_test.dart';
import 'package:tango/features/profile/data/user_repository.dart';

void main() {
  group('UserProfile', () {
    test('parses the public user payload', () {
      final profile = UserProfile.fromJson({
        'id': 'user-1',
        'displayName': 'Ada Lovelace',
        'email': 'ada@example.com',
        'xp': 1250,
        'level': 4,
        'streakCount': 7,
        'longestStreak': 12,
      });

      expect(profile.id, 'user-1');
      expect(profile.displayName, 'Ada Lovelace');
      expect(profile.xp, 1250);
      expect(profile.level, 4);
      expect(profile.streakCount, 7);
    });

    test('falls back to defaults for missing fields', () {
      final profile = UserProfile.fromJson({'id': 'user-2'});
      expect(profile.displayName, 'Learner');
      expect(profile.level, 1);
      expect(profile.xp, 0);
    });

    test('initials use at most two words', () {
      expect(
        const UserProfile(id: '1', displayName: 'Ada Lovelace').initials,
        'AL',
      );
      expect(
        const UserProfile(
          id: '1',
          displayName: 'grace brewster hopper',
        ).initials,
        'GB',
      );
      expect(const UserProfile(id: '1', displayName: 'Prince').initials, 'P');
      expect(const UserProfile(id: '1', displayName: '  ').initials, '?');
    });
  });
}
