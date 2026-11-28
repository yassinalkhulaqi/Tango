import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/data/offline_repository.dart';
import '../../../../core/data/ttl_cache.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/providers.dart';
import '../domain/leaderboard_model.dart';
import 'leaderboard_dto.dart';

class LeaderboardRepository {
  LeaderboardRepository(this._api);

  final ApiClient _api;
  final OfflineListStore<LeaderboardEntry> _offline =
      OfflineListStore<LeaderboardEntry>(ttl: CachePolicy.short);

  Future<List<LeaderboardEntry>> fetch(LeaderboardPeriod period) {
    return _offline.fetch('leaderboard:${period.value}', () async {
      final body = await _api.get(
        '/leaderboard',
        queryParameters: {'period': period.value, 'limit': 50},
      );
      return LeaderboardDto.parse(body);
    });
  }

  void invalidate() =>
      _offline.invalidateWhere((key) => key.startsWith('leaderboard:'));
}

final leaderboardRepositoryProvider = Provider<LeaderboardRepository>((ref) {
  return LeaderboardRepository(ref.watch(apiClientProvider));
});

final leaderboardProvider =
    FutureProvider.family<List<LeaderboardEntry>, LeaderboardPeriod>((
      ref,
      period,
    ) async {
      return ref.watch(leaderboardRepositoryProvider).fetch(period);
    });
