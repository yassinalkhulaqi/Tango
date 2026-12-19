import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../data/admin_repository.dart';
import '../../domain/admin_models.dart';
import '../widgets/admin_widgets.dart';

class AdminUsersTab extends ConsumerStatefulWidget {
  const AdminUsersTab({super.key});

  @override
  ConsumerState<AdminUsersTab> createState() => _AdminUsersTabState();
}

class _AdminUsersTabState extends ConsumerState<AdminUsersTab> {
  List<AdminUserRow>? _users;
  String? _error;
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final users = await ref
          .read(adminRepositoryProvider)
          .users(status: _filter);
      if (mounted) setState(() => _users = users);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  void _setFilter(String filter) {
    if (_filter == filter) return;
    setState(() {
      _filter = filter;
      _users = null;
    });
    _load();
  }

  Future<void> _suspend(AdminUserRow user) async {
    final l10n = AppLocalizations.of(context);
    final reason = TextEditingController();
    final duration = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('${l10n.suspend} · ${user.displayName}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: reason,
              autofocus: true,
              maxLength: 500,
              decoration: InputDecoration(labelText: l10n.suspendReason),
            ),
            TextField(
              controller: duration,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: l10n.suspendDuration),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.suspend),
          ),
        ],
      ),
    );
    final reasonText = reason.text.trim();
    final hours = int.tryParse(duration.text.trim());
    reason.dispose();
    duration.dispose();
    if (confirmed != true || reasonText.length < 3 || !mounted) return;
    await _run(
      () => ref
          .read(adminRepositoryProvider)
          .suspendUser(user.id, reason: reasonText, durationHours: hours),
      AppLocalizations.of(context).suspensionApplied,
    );
  }

  Future<void> _unsuspend(AdminUserRow user) async {
    await _run(
      () => ref.read(adminRepositoryProvider).unsuspendUser(user.id),
      AppLocalizations.of(context).suspensionLifted,
    );
  }

  Future<void> _run(Future<void> Function() action, String success) async {
    try {
      await action();
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(success),
            backgroundColor: AppColors.primaryGreen,
          ),
        );
      }
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.message),
            backgroundColor: AppColors.primaryRed,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final users = _users;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            0,
          ),
          child: Row(
            children: [
              ChoiceChip(
                label: Text(l10n.all),
                selected: _filter == 'all',
                onSelected: (_) => _setFilter('all'),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: Text(l10n.suspendedAccounts),
                selected: _filter == 'suspended',
                onSelected: (_) => _setFilter('suspended'),
              ),
            ],
          ),
        ),
        Expanded(
          child: _error != null
              ? Center(child: Text(_error!))
              : users == null
              ? const Center(child: CircularProgressIndicator())
              : users.isEmpty
              ? AdminEmpty(message: l10n.noReports)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    itemCount: users.length,
                    itemBuilder: (context, index) => _UserCard(
                      user: users[index],
                      onSuspend: _suspend,
                      onUnsuspend: _unsuspend,
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}

class _UserCard extends StatelessWidget {
  const _UserCard({
    required this.user,
    required this.onSuspend,
    required this.onUnsuspend,
  });

  final AdminUserRow user;
  final ValueChanged<AdminUserRow> onSuspend;
  final ValueChanged<AdminUserRow> onUnsuspend;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AdminCard(
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: AppColors.surfaceLight,
            child: Text(
              user.displayName.isEmpty ? '?' : user.displayName[0],
              style: AppTextStyles.labelMedium.copyWith(
                color: AppColors.primaryBlue,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyLarge.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  user.email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
                if (user.isSuspended)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: AdminPill(
                      label: user.suspensionReason?.isNotEmpty == true
                          ? user.suspensionReason!
                          : l10n.suspendedAccounts,
                      color: AppColors.primaryRed,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          AdminPill(
            label: user.role,
            color: user.role == 'ADMIN'
                ? AppColors.primaryPurple
                : AppColors.textMuted,
          ),
          if (user.role != 'ADMIN')
            IconButton(
              tooltip: user.isSuspended ? l10n.reinstate : l10n.suspend,
              icon: Icon(
                user.isSuspended
                    ? Icons.lock_open_rounded
                    : Icons.block_rounded,
                color: user.isSuspended
                    ? AppColors.primaryGreen
                    : AppColors.primaryRed,
              ),
              onPressed: () =>
                  user.isSuspended ? onUnsuspend(user) : onSuspend(user),
            ),
        ],
      ),
    );
  }
}
