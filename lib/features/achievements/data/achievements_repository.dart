import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/offline_repository.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/providers.dart';
import '../domain/achievement_model.dart';
import 'achievement_dto.dart';

class AchievementsRepository {
  AchievementsRepository(this._api);

  final ApiClient _api;
  final OfflineListStore<Achievement> _offline =
      OfflineListStore<Achievement>();

  Future<List<Achievement>> fetchBadges() {
    return _offline.fetch('badges', () async {
      final body = await _api.get('/achievements/badges');
      return AchievementDto.parse(body);
    });
  }

  Future<bool> evaluate() async {
    try {
      await _api.post('/achievements/evaluate');
      _offline.invalidate('badges');
      return true;
    } on Object {
      return false;
    }
  }

  void invalidate() => _offline.invalidate('badges');
}

final achievementsRepositoryProvider = Provider<AchievementsRepository>((ref) {
  return AchievementsRepository(ref.watch(apiClientProvider));
});

final badgesProvider = FutureProvider<List<Achievement>>((ref) async {
  return ref.watch(achievementsRepositoryProvider).fetchBadges();
});
