import 'package:flutter_riverpod/legacy.dart';

import '../../../../core/network/api_exception.dart';
import '../../data/notifications_repository.dart';
import '../../domain/notification_preferences.dart';

class NotificationPreferencesState {
  const NotificationPreferencesState({
    this.preferences,
    this.loading = false,
    this.saving = false,
    this.errorCode,
  });

  final NotificationPreferences? preferences;
  final bool loading;
  final bool saving;
  final String? errorCode;

  NotificationPreferencesState copyWith({
    NotificationPreferences? preferences,
    bool? loading,
    bool? saving,
    String? errorCode,
    bool clearError = false,
  }) {
    return NotificationPreferencesState(
      preferences: preferences ?? this.preferences,
      loading: loading ?? this.loading,
      saving: saving ?? this.saving,
      errorCode: clearError ? null : errorCode ?? this.errorCode,
    );
  }
}

class NotificationPreferencesController
    extends StateNotifier<NotificationPreferencesState> {
  NotificationPreferencesController(this._repository)
    : super(const NotificationPreferencesState());

  final NotificationsRepository _repository;

  Future<void> load() async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final preferences = await _repository.fetchPreferences();
      if (!mounted) return;
      state = state.copyWith(loading: false, preferences: preferences);
    } on ApiException catch (error) {
      if (!mounted) return;
      state = state.copyWith(loading: false, errorCode: error.code);
    }
  }

  /// Optimistically flips one channel, then reconciles with the server.
  Future<bool> setChannel(String type, {bool? inApp, bool? push}) async {
    final current = state.preferences;
    if (current == null || state.saving) return false;
    state = state.copyWith(
      saving: true,
      preferences: current.withType(type, inApp: inApp, push: push),
      clearError: true,
    );
    try {
      final fresh = await _repository.updatePreference(
        type,
        inApp: inApp,
        push: push,
      );
      if (!mounted) return true;
      state = state.copyWith(saving: false, preferences: fresh);
      return true;
    } on ApiException catch (error) {
      if (!mounted) return false;
      state = state.copyWith(
        saving: false,
        preferences: current,
        errorCode: error.code,
      );
      return false;
    }
  }

  Future<bool> saveQuietHours({
    required bool enabled,
    int? startHour,
    int? endHour,
    String timezone = 'UTC',
  }) async {
    state = state.copyWith(saving: true, clearError: true);
    try {
      final quiet = await _repository.updateQuietHours(
        enabled: enabled,
        startHour: startHour,
        endHour: endHour,
        timezone: timezone,
      );
      if (!mounted) return true;
      state = state.copyWith(
        saving: false,
        preferences: state.preferences?.copyWith(quietHours: quiet),
      );
      return true;
    } on ApiException catch (error) {
      if (!mounted) return false;
      state = state.copyWith(saving: false, errorCode: error.code);
      return false;
    }
  }
}

final notificationPreferencesControllerProvider =
    StateNotifierProvider<
      NotificationPreferencesController,
      NotificationPreferencesState
    >((ref) {
      return NotificationPreferencesController(
        ref.watch(notificationsRepositoryProvider),
      );
    });
