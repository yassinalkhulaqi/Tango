import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/network/api_client.dart';
import 'package:tango/features/progress/data/progress_repository.dart';

class _FakeApiClient extends ApiClient {
  _FakeApiClient() : super(baseUrl: 'http://test.local');

  final Map<String, Map<String, dynamic>> responses = {};
  final List<String> calls = [];
  Object? postError;

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    calls.add('GET $path');
    return responses[path] ?? const {};
  }

  @override
  Future<Map<String, dynamic>> post(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
  }) async {
    calls.add('POST $path');
    if (postError != null) throw postError!;
    return const {};
  }
}

void main() {
  group('ProgressRepository', () {
    test('fetchProgress reads nested user stats', () async {
      final api = _FakeApiClient()
        ..responses['/progress/overall'] = {
          'user': {'xp': 120, 'level': 3, 'streakCount': 5},
          'lessonsCompleted': 2,
          'quizzesPassed': 1,
          'rank': 7,
        };
      final progress = await ProgressRepository(api).fetchProgress();

      expect(progress.xp, 120);
      expect(progress.level, 3);
      expect(progress.streak, 5);
      expect(progress.lessonsCompleted, 2);
      expect(progress.rank, 7);
    });

    test('fetchStreak reads the data envelope', () async {
      final api = _FakeApiClient()
        ..responses['/streaks/stats'] = {
          'data': {
            'current': 4,
            'longest': 9,
            'freezes': 1,
            'activeToday': true,
          },
        };
      final streak = await ProgressRepository(api).fetchStreak();

      expect(streak.current, 4);
      expect(streak.longest, 9);
      expect(streak.frozen, 1);
      expect(streak.activeToday, isTrue);
    });

    test('fetchLedger parses rows and skips malformed ones', () async {
      final api = _FakeApiClient()
        ..responses['/xp/ledger'] = {
          'data': [
            {
              'id': 't1',
              'amount': 10,
              'reason': 'quiz',
              'createdAt': '2026-01-01T00:00:00Z',
            },
            'nope',
          ],
        };
      final ledger = await ProgressRepository(api).fetchLedger();

      expect(ledger, hasLength(1));
      expect(ledger.single.amount, 10);
      expect(ledger.single.reason, 'quiz');
    });

    test('fetchLedger returns empty for malformed payloads', () async {
      final api = _FakeApiClient()..responses['/xp/ledger'] = {'data': 'nope'};

      expect(await ProgressRepository(api).fetchLedger(), isEmpty);
    });

    test('fetchDailyQuests parses quests', () async {
      final api = _FakeApiClient()
        ..responses['/progress/daily-quests'] = {
          'data': [
            {
              'id': 'q1',
              'title': 'Learn',
              'target': 5,
              'progress': 2,
              'xpReward': 15,
            },
          ],
        };
      final quests = await ProgressRepository(api).fetchDailyQuests();

      expect(quests.single.title, 'Learn');
      expect(quests.single.percent, 0.4);
      expect(quests.single.isComplete, isFalse);
    });

    test('fetchDailyQuests returns empty for malformed payloads', () async {
      final api = _FakeApiClient()
        ..responses['/progress/daily-quests'] = {'data': 5};

      expect(await ProgressRepository(api).fetchDailyQuests(), isEmpty);
    });

    test('completeLesson posts to the lesson endpoint', () async {
      final api = _FakeApiClient();

      expect(await ProgressRepository(api).completeLesson('l1'), isTrue);
      expect(api.calls.single, 'POST /progress/lessons/l1/complete');
    });

    test('checkIn reports success and failure', () async {
      final api = _FakeApiClient();
      final repository = ProgressRepository(api);

      expect(await repository.checkIn(), isTrue);
      expect(api.calls.single, 'POST /streaks/check-in');

      api.postError = StateError('offline');
      expect(await repository.checkIn(), isFalse);
    });
  });
}
