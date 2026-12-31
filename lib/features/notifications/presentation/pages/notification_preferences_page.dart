import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/notification_preferences.dart';
import '../controllers/notification_preferences_controller.dart';

class NotificationPreferencesPage extends ConsumerStatefulWidget {
  const NotificationPreferencesPage({super.key});

  @override
  ConsumerState<NotificationPreferencesPage> createState() =>
      _NotificationPreferencesPageState();
}

class _NotificationPreferencesPageState
    extends ConsumerState<NotificationPreferencesPage> {
  int _startHour = 22;
  int _endHour = 7;
  String _timezone = 'UTC';
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(notificationPreferencesControllerProvider.notifier).load();
      }
    });
  }

  void _syncFrom(QuietHours quiet) {
    if (_initialized) return;
    _initialized = true;
    _startHour = quiet.startHour ?? 22;
    _endHour = quiet.endHour ?? 7;
    _timezone = quiet.timezone;
  }

  void _snack(String message, {bool success = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: success
            ? AppColors.primaryGreen
            : AppColors.primaryRed,
      ),
    );
  }

  String _typeLabel(AppLocalizations l10n, String type) {
    return switch (type) {
      'ACHIEVEMENT_UNLOCKED' => l10n.badges,
      'FRIEND_REQUEST' || 'FRIEND_ACCEPTED' => l10n.friends,
      'POST_LIKE' => l10n.like,
      'POST_COMMENT' => l10n.comments,
      'LEVEL_UP' => l10n.level,
      'STREAK_MILESTONE' => l10n.streak,
      'COURSE_COMPLETED' => l10n.completed,
      'SYSTEM' => l10n.notifications,
      _ => type,
    };
  }

  Future<void> _saveQuietHours(bool enabled, QuietHours current) async {
    final ok = await ref
        .read(notificationPreferencesControllerProvider.notifier)
        .saveQuietHours(
          enabled: enabled,
          startHour: enabled ? _startHour : null,
          endHour: enabled ? _endHour : null,
          timezone: _timezone.trim().isEmpty ? 'UTC' : _timezone.trim(),
        );
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    _snack(
      ok ? l10n.preferencesSaved : l10n.preferencesSaveFailed,
      success: ok,
    );
    if (!ok) {
      // Restore the persisted values after a failed save.
      _initialized = false;
      _syncFrom(current);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(notificationPreferencesControllerProvider);
    final preferences = state.preferences;
    if (preferences != null) _syncFrom(preferences.quietHours);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        title: Text(
          l10n.notificationPreferences,
          style: AppTextStyles.titleLarge.copyWith(fontSize: 20),
        ),
      ),
      body: SafeArea(
        child: preferences == null
            ? Center(
                child: state.errorCode != null
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(l10n.errorMessage),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: () => ref
                                .read(
                                  notificationPreferencesControllerProvider
                                      .notifier,
                                )
                                .load(),
                            child: Text(l10n.retry),
                          ),
                        ],
                      )
                    : const CircularProgressIndicator(),
              )
            : ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  Text(
                    l10n.notificationPreferencesSubtitle,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(l10n.notificationTypes, style: AppTextStyles.titleSmall),
                  const SizedBox(height: AppSpacing.sm),
                  for (final type in preferences.types)
                    _TypeCard(
                      label: _typeLabel(l10n, type.type),
                      preference: type,
                      busy: state.saving,
                      onChanged: (inApp, push) => ref
                          .read(
                            notificationPreferencesControllerProvider.notifier,
                          )
                          .setChannel(type.type, inApp: inApp, push: push),
                    ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(l10n.quietHours, style: AppTextStyles.titleSmall),
                  const SizedBox(height: AppSpacing.sm),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: AppRadius.circular(AppRadius.lg),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                l10n.quietHoursSubtitle,
                                style: AppTextStyles.labelMedium.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                            Switch(
                              value: preferences.quietHours.enabled,
                              activeThumbColor: AppColors.primaryBlue,
                              onChanged: state.saving
                                  ? null
                                  : (value) => _saveQuietHours(
                                      value,
                                      preferences.quietHours,
                                    ),
                            ),
                          ],
                        ),
                        if (preferences.quietHours.enabled) ...[
                          const SizedBox(height: AppSpacing.sm),
                          Row(
                            children: [
                              Expanded(
                                child: _HourDropdown(
                                  label: l10n.quietHoursStart,
                                  value: _startHour,
                                  onChanged: (value) =>
                                      setState(() => _startHour = value),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: _HourDropdown(
                                  label: l10n.quietHoursEnd,
                                  value: _endHour,
                                  onChanged: (value) =>
                                      setState(() => _endHour = value),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          TextFormField(
                            initialValue: _timezone,
                            decoration: InputDecoration(
                              labelText: l10n.timezoneLabel,
                            ),
                            onChanged: (value) => _timezone = value,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton(
                              onPressed: state.saving
                                  ? null
                                  : () => _saveQuietHours(
                                      true,
                                      preferences.quietHours,
                                    ),
                              child: Text(l10n.save),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _TypeCard extends StatelessWidget {
  const _TypeCard({
    required this.label,
    required this.preference,
    required this.busy,
    required this.onChanged,
  });

  final String label;
  final NotificationTypePreference preference;
  final bool busy;
  final void Function(bool? inApp, bool? push) onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.xs),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.labelLarge.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          _ChannelToggle(
            label: l10n.inAppChannel,
            value: preference.inApp,
            onChanged: busy ? null : (value) => onChanged(value, null),
          ),
          const SizedBox(width: 8),
          _ChannelToggle(
            label: l10n.pushChannel,
            value: preference.push,
            onChanged: busy ? null : (value) => onChanged(null, value),
          ),
        ],
      ),
    );
  }
}

class _ChannelToggle extends StatelessWidget {
  const _ChannelToggle({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: AppTextStyles.labelSmall.copyWith(
            color: AppColors.textMuted,
            fontSize: 10,
          ),
        ),
        Switch(
          value: value,
          activeThumbColor: AppColors.primaryBlue,
          onChanged: onChanged == null ? null : (next) => onChanged!(next),
        ),
      ],
    );
  }
}

class _HourDropdown extends StatelessWidget {
  const _HourDropdown({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<int>(
      initialValue: value,
      decoration: InputDecoration(labelText: label),
      items: [
        for (var hour = 0; hour < 24; hour++)
          DropdownMenuItem(
            value: hour,
            child: Text('${hour.toString().padLeft(2, '0')}:00'),
          ),
      ],
      onChanged: (next) {
        if (next != null) onChanged(next);
      },
    );
  }
}
