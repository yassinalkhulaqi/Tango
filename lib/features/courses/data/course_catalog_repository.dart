import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../../core/data/paged_repository.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/providers.dart';
import '../domain/course_model.dart';
import 'course_dto.dart';

class CoursesApiDataSource implements PagedDataSource<Course> {
  CoursesApiDataSource(this._api);

  final ApiClient _api;

  @override
  Future<Page<Course>> load(PageRequest request) async {
    final envelope = await _api.getList<Course>(
      '/courses',
      queryParameters: request.toQueryParameters(),
      fromJson: (json) => CourseDto.fromJson(json).toDomain(),
    );
    return Page<Course>.fromEnvelope(envelope);
  }
}

final coursesPagedRepositoryProvider = Provider<PagedRepository<Course>>((ref) {
  final api = ref.watch(apiClientProvider);
  return PagedRepository<Course>(CoursesApiDataSource(api));
});

final coursesPagedControllerProvider =
    StateNotifierProvider<PagedListController<Course>, PagedListState<Course>>((
      ref,
    ) {
      return PagedListController<Course>(
        ref.watch(coursesPagedRepositoryProvider),
      );
    });

Future<Course?> fetchCourseById(ApiClient api, String id) async {
  try {
    final body = await api.get('/courses/$id');
    final data = body['data'];
    if (data is! Map) return null;
    return CourseDto.fromJson(Map<String, dynamic>.from(data)).toDomain();
  } on Object {
    return null;
  }
}

final courseByIdProvider = FutureProvider.family<Course?, String>((ref, id) {
  return fetchCourseById(ref.watch(apiClientProvider), id);
});

/// Fetches the ordered lesson list for a course via its slug (or id for
/// legacy payloads). The course detail endpoint only returns module counts,
/// so the curriculum is loaded separately.
Future<List<Lesson>> fetchCourseLessons(ApiClient api, String slugOrId) async {
  final body = await api.get(
    '/courses/$slugOrId/lessons',
    queryParameters: const {'limit': 100},
  );
  final raw = body['data'];
  if (raw is! List) return const <Lesson>[];
  return raw
      .whereType<Map>()
      .map((item) {
        final row = Map<String, dynamic>.from(item);
        return Lesson(
          id: '${row['id'] ?? ''}',
          title: '${row['title'] ?? ''}',
          description: '',
          xpReward: (row['xpReward'] as num?)?.toInt() ?? 20,
        );
      })
      .where((lesson) => lesson.id.isNotEmpty && lesson.title.isNotEmpty)
      .toList();
}

final courseLessonsProvider = FutureProvider.family<List<Lesson>, String>((
  ref,
  slugOrId,
) {
  return fetchCourseLessons(ref.watch(apiClientProvider), slugOrId);
});

class CourseCategory {
  const CourseCategory({
    required this.id,
    required this.name,
    this.courseCount = 0,
  });

  final String id;
  final String name;
  final int courseCount;
}

final courseCategoriesProvider = FutureProvider<List<CourseCategory>>((
  ref,
) async {
  final api = ref.watch(apiClientProvider);
  final body = await api.get(
    '/courses/categories',
    queryParameters: {'limit': 20},
  );
  final raw = body['data'];
  if (raw is! List) return const <CourseCategory>[];
  return raw.whereType<Map>().map((row) {
    final map = Map<String, dynamic>.from(row);
    final count = map['count'];
    return CourseCategory(
      id: '${map['id'] ?? map['slug'] ?? ''}',
      name: '${map['name'] ?? map['title'] ?? map['slug'] ?? ''}',
      courseCount: count is Map
          ? (count['courses'] as num?)?.toInt() ?? 0
          : (map['courseCount'] as num?)?.toInt() ?? 0,
    );
  }).toList();
});
