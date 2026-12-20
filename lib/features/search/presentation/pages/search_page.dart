import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/string_keys.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/ui/design_system.dart';
import '../../data/search_repository.dart';
import '../controllers/search_controller.dart';

class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key});

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  final TextEditingController _query = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(searchControllerProvider.notifier).loadHistory();
      }
    });
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(searchControllerProvider);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        titleSpacing: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        title: Padding(
          padding: const EdgeInsetsDirectional.only(end: AppSpacing.lg),
          child: TextField(
            controller: _query,
            autofocus: true,
            textInputAction: TextInputAction.search,
            style: AppTextStyles.bodyLarge.copyWith(
              color: AppColors.textPrimary,
            ),
            onChanged: ref
                .read(searchControllerProvider.notifier)
                .onQueryChanged,
            onSubmitted: ref.read(searchControllerProvider.notifier).submit,
            decoration: InputDecoration(
              hintText: l10n.searchEverything,
              hintStyle: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textMuted,
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppColors.textMuted,
              ),
              suffixIcon: state.query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: l10n.close,
                      icon: const Icon(
                        Icons.close_rounded,
                        color: AppColors.textMuted,
                      ),
                      onPressed: () {
                        _query.clear();
                        ref
                            .read(searchControllerProvider.notifier)
                            .onQueryChanged('');
                      },
                    ),
              filled: true,
              fillColor: AppColors.surface,
              border: OutlineInputBorder(
                borderRadius: AppRadius.circular(AppRadius.lg),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: KeyedSubtree(
            key: ValueKey(state.phase),
            child: _buildBody(l10n, state),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(AppLocalizations l10n, SearchState state) {
    switch (state.phase) {
      case SearchPhase.idle:
        return _IdleView(
          l10n: l10n,
          history: state.history,
          onSelect: ref.read(searchControllerProvider.notifier).selectHistory,
          onClearHistory: ref
              .read(searchControllerProvider.notifier)
              .clearHistory,
        );
      case SearchPhase.debouncing:
      case SearchPhase.loading:
        return const Center(child: CircularProgressIndicator());
      case SearchPhase.failure:
        return AppErrorView(
          message: l10n.errorMessage,
          onRetry: ref.read(searchControllerProvider.notifier).retry,
        );
      case SearchPhase.empty:
        return AppEmptyView(
          title: l10n.searchNoResults,
          message: l10n.format(StringKeys.searchNoResultsMessage, [
            state.query,
          ]),
        );
      case SearchPhase.success:
        return _ResultsView(results: state.results!);
    }
  }
}

class _IdleView extends StatelessWidget {
  const _IdleView({
    required this.l10n,
    required this.history,
    required this.onSelect,
    required this.onClearHistory,
  });

  final AppLocalizations l10n;
  final List<String> history;
  final ValueChanged<String> onSelect;
  final VoidCallback onClearHistory;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (history.isNotEmpty) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(l10n.searchRecent, style: AppTextStyles.titleSmall),
                TextButton(
                  onPressed: onClearHistory,
                  child: Text(l10n.searchClearHistory),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final term in history)
                  ActionChip(
                    backgroundColor: AppColors.surface,
                    side: const BorderSide(color: AppColors.cardBorder),
                    avatar: const Icon(
                      Icons.history_rounded,
                      size: 16,
                      color: AppColors.textMuted,
                    ),
                    label: Text(
                      term,
                      style: AppTextStyles.labelMedium.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                    onPressed: () => onSelect(term),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
          ],
          Center(
            child: Column(
              children: [
                const Icon(
                  Icons.travel_explore_rounded,
                  size: 48,
                  color: AppColors.textMuted,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  l10n.searchStartTyping,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultsView extends StatelessWidget {
  const _ResultsView({required this.results});

  final SearchResults results;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      children: [
        if (results.courses.isNotEmpty) ...[
          _SectionTitle(l10n.courses),
          for (final course in results.courses)
            _ResultTile(
              icon: Icons.school_rounded,
              title: course.title,
              subtitle: course.category,
              onTap: () => context.go('/courses/${course.id}'),
            ),
        ],
        if (results.lessons.isNotEmpty) ...[
          _SectionTitle(l10n.lessons),
          for (final lesson in results.lessons)
            _ResultTile(
              icon: Icons.menu_book_rounded,
              title: lesson.title,
              subtitle: lesson.courseTitle,
              onTap: () => context.go('/lesson/${lesson.id}'),
            ),
        ],
        if (results.users.isNotEmpty) ...[
          _SectionTitle(l10n.searchPeople),
          for (final user in results.users)
            _ResultTile(
              icon: Icons.person_rounded,
              title: user.displayName,
              subtitle: l10n.format(StringKeys.levelXp, [user.level, user.xp]),
              leading: CircleAvatar(
                backgroundColor: AppColors.surfaceLight,
                child: Text(
                  user.initials,
                  style: AppTextStyles.labelMedium.copyWith(
                    color: AppColors.primaryBlue,
                  ),
                ),
              ),
            ),
        ],
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md, bottom: AppSpacing.xs),
      child: Text(title, style: AppTextStyles.titleSmall),
    );
  }
}

class _ResultTile extends StatelessWidget {
  const _ResultTile({
    required this.icon,
    required this.title,
    this.subtitle = '',
    this.onTap,
    this.leading,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.xs),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: AppRadius.circular(AppRadius.lg),
        child: ListTile(
          minTileHeight: 56,
          leading:
              leading ?? Icon(icon, color: AppColors.primaryBlue, size: 22),
          title: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodyLarge.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: subtitle.isEmpty
              ? null
              : Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
          trailing: onTap == null
              ? null
              : const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textMuted,
                ),
          onTap: onTap,
        ),
      ),
    );
  }
}
