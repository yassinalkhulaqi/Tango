class NotificationTypePreference {
  const NotificationTypePreference({
    required this.type,
    this.inApp = true,
    this.push = true,
  });

  final String type;
  final bool inApp;
  final bool push;

  factory NotificationTypePreference.fromJson(Map<String, dynamic> json) {
    return NotificationTypePreference(
      type: '${json['type'] ?? ''}',
      inApp: json['inApp'] != false,
      push: json['push'] != false,
    );
  }

  NotificationTypePreference copyWith({bool? inApp, bool? push}) {
    return NotificationTypePreference(
      type: type,
      inApp: inApp ?? this.inApp,
      push: push ?? this.push,
    );
  }
}

class QuietHours {
  const QuietHours({
    this.enabled = false,
    this.startHour,
    this.endHour,
    this.timezone = 'UTC',
  });

  final bool enabled;
  final int? startHour;
  final int? endHour;
  final String timezone;

  factory QuietHours.fromJson(Map<String, dynamic> json) {
    int? asHour(Object? value) =>
        value is num ? value.toInt().clamp(0, 23) : null;
    return QuietHours(
      enabled: json['enabled'] == true,
      startHour: asHour(json['startHour']),
      endHour: asHour(json['endHour']),
      timezone: '${json['timezone'] ?? 'UTC'}',
    );
  }
}

class NotificationPreferences {
  const NotificationPreferences({
    this.types = const [],
    this.quietHours = const QuietHours(),
  });

  final List<NotificationTypePreference> types;
  final QuietHours quietHours;

  factory NotificationPreferences.fromJson(Map<String, dynamic> json) {
    final rawTypes = json['types'];
    final rawQuiet = json['quietHours'];
    return NotificationPreferences(
      types: rawTypes is List
          ? rawTypes
                .whereType<Map>()
                .map(
                  (row) => NotificationTypePreference.fromJson(
                    Map<String, dynamic>.from(row),
                  ),
                )
                .toList(growable: false)
          : const [],
      quietHours: rawQuiet is Map
          ? QuietHours.fromJson(Map<String, dynamic>.from(rawQuiet))
          : const QuietHours(),
    );
  }

  NotificationPreferences copyWith({
    List<NotificationTypePreference>? types,
    QuietHours? quietHours,
  }) {
    return NotificationPreferences(
      types: types ?? this.types,
      quietHours: quietHours ?? this.quietHours,
    );
  }

  NotificationPreferences withType(String type, {bool? inApp, bool? push}) {
    return copyWith(
      types: types
          .map(
            (row) =>
                row.type == type ? row.copyWith(inApp: inApp, push: push) : row,
          )
          .toList(growable: false),
    );
  }
}
