import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/data/paged_repository.dart';
import '../../data/course_catalog_repository.dart';
import '../../data/course_filters.dart';
import '../../domain/course_model.dart';

/// Holds the Courses screen's query, remote page and load status so the page
/// stays a pure view instead of mixing filters, fetching and rendering.
class CourseCatalogState {
  const CourseCatalogState({
    this.query = const CourseQuery(),
    this.courses = const <Course>[],
    this.isLoading = true,
    this.error,
  });

  final CourseQuery query;
  final List<Course> courses;
  final bool isLoading;
  final String? error;

  List<Course> get visible => filterCourses(courses, query);
}

class CourseCatalogNotifier extends Notifier<CourseCatalogState> {
  @override
  CourseCatalogState build() => const CourseCatalogState();

  void setSearch(String value) {
    if (state.query.search == value) return;
    state = CourseCatalogState(
      query: state.query.copyWith(search: value),
      courses: state.courses,
      isLoading: state.isLoading,
      error: state.error,
    );
  }

  void setCategory(String value) {
    if (state.query.category == value) return;
    state = CourseCatalogState(
      query: state.query.copyWith(category: value),
      courses: state.courses,
      isLoading: state.isLoading,
      error: state.error,
    );
  }

  void setProgress(CourseProgressFilter value) {
    if (state.query.progress == value) return;
    state = CourseCatalogState(
      query: state.query.copyWith(progress: value),
      courses: state.courses,
      isLoading: state.isLoading,
      error: state.error,
    );
  }

  Future<void> load({bool refresh = false}) async {
    state = CourseCatalogState(
      query: state.query,
      courses: state.courses,
      isLoading: true,
    );
    final controller = ref.read(coursesPagedControllerProvider.notifier);
    if (refresh) {
      await controller.refresh();
    } else {
      await controller.loadFirst();
    }
    final result = ref.read(coursesPagedControllerProvider);
    state = CourseCatalogState(
      query: state.query,
      courses: result.items,
      isLoading: false,
      error: result.status == PagedStatus.failure ? result.message : null,
    );
  }
}

final courseCatalogProvider =
    NotifierProvider<CourseCatalogNotifier, CourseCatalogState>(
      CourseCatalogNotifier.new,
    );
