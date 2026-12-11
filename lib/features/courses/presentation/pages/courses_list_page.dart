import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/ui/app_states.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/ui/responsive.dart';
import '../../data/course_filters.dart';
import '../state/course_catalog_notifier.dart';
import '../widgets/course_card.dart';

Widget _courseSkeleton(BuildContext context, int index) =>
    const CourseCardSkeleton();

class CoursesListPage extends ConsumerStatefulWidget {
  const CoursesListPage({super.key});

  @override
  ConsumerState<CoursesListPage> createState() => _CoursesListPageState();
}

class _CoursesListPageState extends ConsumerState<CoursesListPage> {
  final TextEditingController _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _search.addListener(_onSearchChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(courseCatalogProvider.notifier).load();
    });
  }

  @override
  void dispose() {
    _search.removeListener(_onSearchChanged);
    _search.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    ref.read(courseCatalogProvider.notifier).setSearch(_search.text);
  }

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(courseCatalogProvider);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(catalog),
            _buildCategoryChips(catalog),
            _buildProgressChips(catalog),
            Expanded(child: _buildCoursesGrid(catalog)),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(CourseCatalogState catalog) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppLocalizations.of(context).courses,
            style: AppTextStyles.displayMedium.copyWith(
              fontSize: 28,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            AppLocalizations.of(context).coursesSubtitle,
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _search,
            style: AppTextStyles.bodyMedium,
            decoration: InputDecoration(
              hintText: AppLocalizations.of(context).searchCourses,
              hintStyle: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textMuted,
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppColors.primaryBlue,
              ),
              suffixIcon: catalog.query.search.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () => _search.clear(),
                      icon: const Icon(Icons.close_rounded),
                      color: AppColors.textSecondary,
                      tooltip: AppLocalizations.of(context).clearSearch,
                    ),
              filled: true,
              fillColor: AppColors.surface,
              border: OutlineInputBorder(
                borderRadius: AppRadius.circular(AppRadius.lg),
                borderSide: const BorderSide(color: AppColors.cardBorder),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: AppRadius.circular(AppRadius.lg),
                borderSide: const BorderSide(color: AppColors.cardBorder),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryChips(CourseCatalogState catalog) {
    final categories = availableCategories(catalog.courses);
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        itemCount: categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (context, index) {
          final category = categories[index];
          return _chip(
            label: category,
            active: catalog.query.category == category,
            onTap: () =>
                ref.read(courseCatalogProvider.notifier).setCategory(category),
          );
        },
      ),
    );
  }

  Widget _buildProgressChips(CourseCatalogState catalog) {
    const options = <CourseProgressFilter>[
      CourseProgressFilter.all,
      CourseProgressFilter.inProgress,
      CourseProgressFilter.completed,
      CourseProgressFilter.locked,
    ];
    final l10n = AppLocalizations.of(context);
    final labels = <String>[
      l10n.all,
      l10n.inProgress,
      l10n.completed,
      l10n.locked,
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      child: Wrap(
        spacing: AppSpacing.sm,
        children: [
          for (var i = 0; i < options.length; i++)
            _chip(
              label: labels[i],
              active: catalog.query.progress == options[i],
              onTap: () => ref
                  .read(courseCatalogProvider.notifier)
                  .setProgress(options[i]),
            ),
        ],
      ),
    );
  }

  Widget _chip({
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return FilterChip(
      label: Text(
        label,
        style: AppTextStyles.labelMedium.copyWith(
          color: active ? Colors.white : AppColors.textSecondary,
          fontSize: 12,
        ),
      ),
      selected: active,
      onSelected: (_) => onTap(),
      backgroundColor: AppColors.surface,
      selectedColor: AppColors.primaryBlue,
      checkmarkColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.circular(AppRadius.xxl),
        side: BorderSide(
          color: active ? AppColors.primaryBlue : AppColors.cardBorder,
        ),
      ),
    );
  }

  Widget _buildCoursesGrid(CourseCatalogState catalog) {
    if (catalog.isLoading) {
      return const SkeletonList(itemBuilder: _courseSkeleton);
    }
    if (catalog.error != null) {
      return AppErrorView(
        message: catalog.error!,
        onRetry: () =>
            ref.read(courseCatalogProvider.notifier).load(refresh: true),
      );
    }
    if (catalog.visible.isEmpty) {
      return AppEmptyView(
        title: AppLocalizations.of(context).noCourses,
        message: AppLocalizations.of(context).noCoursesMessage,
      );
    }
    return RefreshIndicator(
      onRefresh: () =>
          ref.read(courseCatalogProvider.notifier).load(refresh: true),
      child: ResponsiveGrid.builder(
        padding: const EdgeInsets.all(AppSpacing.lg),
        itemCount: catalog.visible.length,
        childAspectRatio: 0.78,
        crossAxisSpacing: AppSpacing.md,
        mainAxisSpacing: AppSpacing.md,
        itemBuilder: (context, index) {
          final course = catalog.visible[index];
          return CourseCard(
            course: course,
            onTap: () => context.push('/courses/${course.id}', extra: course),
          );
        },
      ),
    );
  }
}
