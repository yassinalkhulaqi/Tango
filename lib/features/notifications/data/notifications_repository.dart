import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/offline_repository.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/providers.dart';
import '../domain/app_notification.dart';
import '../domain/notification_preferences.dart';

class NotificationsRepository {
  NotificationsRepository(this._api);

  final ApiClient _api;
  final OfflineListStore<AppNotification> _offline =
      OfflineListStore<AppNotification>();

  Future<List<AppNotification>> fetchNotifications() {
    return _offline.fetch('notifications', () async {
      final body = await _api.get('/notifications');
      final raw = body['data'];
      if (raw is! List) return const <AppNotification>[];
      return raw
          .whereType<Map>()
          .map(
            (row) => AppNotification.fromJson(Map<String, dynamic>.from(row)),
          )
          .toList();
    });
  }

  Future<bool> markRead(String id) async {
    try {
      await _api.patch('/notifications/$id/read');
      _offline.invalidate('notifications');
      return true;
    } on Object {
      return false;
    }
  }

  Future<NotificationPreferences> fetchPreferences() async {
    final body = await _api.get('/notifications/preferences');
    final data = body['data'];
    if (data is! Map) return const NotificationPreferences();
    return NotificationPreferences.fromJson(Map<String, dynamic>.from(data));
  }

  Future<NotificationPreferences> updatePreference(
    String type, {
    bool? inApp,
    bool? push,
  }) async {
    await _api.patch(
      '/notifications/preferences/$type',
      data: {'inApp': ?inApp, 'push': ?push},
    );
    return fetchPreferences();
  }

  Future<QuietHours> updateQuietHours({
    required bool enabled,
    int? startHour,
    int? endHour,
    String timezone = 'UTC',
  }) async {
    final body = await _api.put(
      '/notifications/quiet-hours',
      data: {
        'enabled': enabled,
        'startHour': ?startHour,
        'endHour': ?endHour,
        'timezone': timezone,
      },
    );
    final data = body['data'];
    if (data is! Map) return const QuietHours();
    return QuietHours.fromJson(Map<String, dynamic>.from(data));
  }

  void invalidate() => _offline.invalidate('notifications');
}

final notificationsRepositoryProvider = Provider<NotificationsRepository>((
  ref,
) {
  return NotificationsRepository(ref.watch(apiClientProvider));
});

final notificationsProvider = FutureProvider<List<AppNotification>>((
  ref,
) async {
  return ref.watch(notificationsRepositoryProvider).fetchNotifications();
});

final unreadCountProvider = FutureProvider<int>((ref) async {
  final notifications = await ref.watch(notificationsProvider.future);
  return notifications.where((item) => !item.read).length;
});
