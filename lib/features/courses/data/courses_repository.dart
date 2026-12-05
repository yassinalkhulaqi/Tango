import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/providers.dart';
import '../domain/course_model.dart';

class CoursesRepository {
  CoursesRepository(this._api);

  final ApiClient _api;

  Future<List<Course>> fetchCourses() async {
    final body = await _api.get('/courses', queryParameters: {'limit': 50});
    final raw = body['data'];
    final items = raw is List
        ? raw
        : (body['items'] is List ? body['items'] as List : const <dynamic>[]);
    return items.whereType<Map>().map(_courseFromJson).toList();
  }

  Course _courseFromJson(Map<dynamic, dynamic> json) {
    final lessons = (json['lessons'] is List)
        ? (json['lessons'] as List).whereType<Map>().map((lesson) {
            return Lesson(
              id: '${lesson['id'] ?? ''}',
              title: '${lesson['title'] ?? ''}',
              description: '${lesson['description'] ?? ''}',
            );
          }).toList()
        : <Lesson>[];
    final lessonCount =
        int.tryParse('${json['lessonCount'] ?? lessons.length}') ??
        lessons.length;
    return Course(
      id: '${json['id'] ?? ''}',
      title: '${json['title'] ?? 'Untitled course'}',
      subtitle: '${json['subtitle'] ?? json['description'] ?? ''}',
      category: '${json['category'] ?? 'General'}',
      thumbnail: '${json['thumbnail'] ?? 'flutter'}',
      lessonCount: lessonCount,
      progress: (json['progress'] is num)
          ? (json['progress'] as num).toDouble()
          : 0,
      isLocked: json['isLocked'] == true,
      unlockRequirement: '${json['unlockRequirement'] ?? ''}',
      lessons: lessons,
    );
  }
}

final coursesRepositoryProvider = Provider<CoursesRepository>((ref) {
  return CoursesRepository(ref.watch(apiClientProvider));
});
