import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/network/api_client.dart';
import 'package:tango/features/leaderboard/data/leaderboard_dto.dart';
import 'package:tango/features/leaderboard/data/leaderboard_repository.dart';

class _FakeApiClient extends ApiClient {
  _FakeApiClient() : super(baseUrl: 'http://test.local');

  final List<String> calls = [];
  Map<String, dynamic> response = const {};
  Object? error;

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    calls.add('GET $path $queryParameters');
    if (error != null) throw error!;
    return response;
  }
}

void main() {
  group('LeaderboardRepository', () {
    test('fetches the period leaderboard and sorts by rank', () async {
      final api = _FakeApiClient()
        ..response = {
          'data': [
            {
              'id': 'u2',
              'rank': 2,
              'xp': 50,
              'user': {'id': 'u2', 'displayName': 'Sara Ali', 'level': 2},
            },
            {
              'id': 'u1',
              'rank': 1,
              'xp': 100,
              'user': {'id': 'u1', 'displayName': 'Ada Lovelace', 'level': 3},
              'isCurrentUser': true,
            },
          ],
        };
      final repository = LeaderboardRepository(api);

      final entries = await repository.fetch(LeaderboardPeriod.weekly);

      expect(entries.map((e) => e.name), ['Ada Lovelace', 'Sara Ali']);
      expect(entries.first.rank, 1);
      expect(entries.first.isCurrentUser, isTrue);
      expect(api.calls.single, contains('/leaderboard'));
      expect(api.calls.single, contains('weekly'));
      expect(api.calls.single, contains('50'));
    });

    test('serves a cached list without hitting the API again', () async {
      final api = _FakeApiClient()
        ..response = {
          'data': [
            {'id': 'u1', 'rank': 1, 'xp': 10},
          ],
        };
      final repository = LeaderboardRepository(api);

      await repository.fetch(LeaderboardPeriod.allTime);
      await repository.fetch(LeaderboardPeriod.allTime);

      expect(api.calls, hasLength(1));
    });

    test('caches each period separately', () async {
      final api = _FakeApiClient();
      final repository = LeaderboardRepository(api);

      await repository.fetch(LeaderboardPeriod.weekly);
      await repository.fetch(LeaderboardPeriod.monthly);

      expect(api.calls, hasLength(2));
    });

    test('invalidate clears leaderboard entries only', () async {
      final api = _FakeApiClient();
      final repository = LeaderboardRepository(api);

      await repository.fetch(LeaderboardPeriod.weekly);
      repository.invalidate();
      await repository.fetch(LeaderboardPeriod.weekly);

      expect(api.calls, hasLength(2));
    });

    test('rethrows loader errors when nothing is cached', () async {
      final api = _FakeApiClient()..error = StateError('offline');
      final repository = LeaderboardRepository(api);

      expect(
        repository.fetch(LeaderboardPeriod.friends),
        throwsA(isA<StateError>()),
      );
    });
  });

  group('LeaderboardDto.parse', () {
    test('returns an empty list for non-list payloads', () {
      expect(LeaderboardDto.parse(null), isEmpty);
      expect(LeaderboardDto.parse('nope'), isEmpty);
      expect(LeaderboardDto.parse({'data': 'nope'}), isEmpty);
    });

    test('derives initials and defaults for sparse rows', () {
      final entries = LeaderboardDto.parse({
        'entries': [
          {'displayName': 'Omar Hassan', 'score': '75', 'position': '3'},
        ],
      });

      expect(entries.single.name, 'Omar Hassan');
      expect(entries.single.avatar, 'OH');
      expect(entries.single.xp, 75);
      expect(entries.single.rank, 3);
      expect(entries.single.level, 0);
    });
  });
}
