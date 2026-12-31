import 'package:tango/core/network/api_client.dart';
import 'package:tango/core/network/api_exception.dart';
import 'package:tango/features/notifications/data/notifications_repository.dart';
import 'package:tango/features/notifications/domain/notification_preferences.dart';

class FakeNotificationsRepository extends NotificationsRepository {
  FakeNotificationsRepository()
    : super(ApiClient(baseUrl: 'https://api.test/api/v1'));

  NotificationPreferences preferences = const NotificationPreferences(
    types: [
      NotificationTypePreference(type: 'POST_LIKE', inApp: true, push: true),
      NotificationTypePreference(type: 'SYSTEM', inApp: true, push: false),
    ],
    quietHours: QuietHours(enabled: true, startHour: 22, endHour: 7),
  );
  String? failCode;
  final List<String> calls = <String>[];

  @override
  Future<NotificationPreferences> fetchPreferences() async {
    calls.add('fetch');
    if (failCode != null) {
      throw ApiException(code: failCode!, message: 'failed', statusCode: 500);
    }
    return preferences;
  }

  @override
  Future<NotificationPreferences> updatePreference(
    String type, {
    bool? inApp,
    bool? push,
  }) async {
    calls.add('update:$type:$inApp:$push');
    if (failCode != null) {
      throw ApiException(code: failCode!, message: 'failed', statusCode: 400);
    }
    preferences = preferences.withType(type, inApp: inApp, push: push);
    return preferences;
  }

  @override
  Future<QuietHours> updateQuietHours({
    required bool enabled,
    int? startHour,
    int? endHour,
    String timezone = 'UTC',
  }) async {
    calls.add('quiet:$enabled:$startHour:$endHour:$timezone');
    if (failCode != null) {
      throw ApiException(code: failCode!, message: 'failed', statusCode: 400);
    }
    final quiet = QuietHours(
      enabled: enabled,
      startHour: startHour,
      endHour: endHour,
      timezone: timezone,
    );
    preferences = preferences.copyWith(quietHours: quiet);
    return quiet;
  }
}
