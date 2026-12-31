import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/providers.dart';

class SearchCourseHit {
  const SearchCourseHit({
    required this.id,
    required this.title,
    this.category = '',
    this.level = '',
    this.moduleCount = 0,
  });

  final String id;
  final String title;
  final String category;
  final String level;
  final int moduleCount;

  factory SearchCourseHit.fromJson(Map<String, dynamic> json) {
    return SearchCourseHit(
      id: '${json['id'] ?? ''}',
      title: '${json['title'] ?? ''}',
      category: '${json['category'] ?? ''}',
      level: '${json['level'] ?? ''}',
      moduleCount: (json['moduleCount'] as num?)?.toInt() ?? 0,
    );
  }
}

class SearchLessonHit {
  const SearchLessonHit({
    required this.id,
    required this.title,
    this.courseId = '',
    this.courseTitle = '',
    this.estimatedMinutes = 0,
    this.xpReward = 0,
  });

  final String id;
  final String title;
  final String courseId;
  final String courseTitle;
  final int estimatedMinutes;
  final int xpReward;

  factory SearchLessonHit.fromJson(Map<String, dynamic> json) {
    return SearchLessonHit(
      id: '${json['id'] ?? ''}',
      title: '${json['title'] ?? ''}',
      courseId: '${json['courseId'] ?? ''}',
      courseTitle: '${json['courseTitle'] ?? ''}',
      estimatedMinutes: (json['estimatedMinutes'] as num?)?.toInt() ?? 0,
      xpReward: (json['xpReward'] as num?)?.toInt() ?? 0,
    );
  }
}

class SearchUserHit {
  const SearchUserHit({
    required this.id,
    required this.displayName,
    this.level = 1,
    this.xp = 0,
  });

  final String id;
  final String displayName;
  final int level;
  final int xp;

  String get initials {
    final words = displayName
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .take(2);
    if (words.isEmpty) return '?';
    return words.map((word) => word[0].toUpperCase()).join();
  }

  factory SearchUserHit.fromJson(Map<String, dynamic> json) {
    return SearchUserHit(
      id: '${json['id'] ?? ''}',
      displayName: '${json['displayName'] ?? ''}',
      level: (json['level'] as num?)?.toInt() ?? 1,
      xp: (json['xp'] as num?)?.toInt() ?? 0,
    );
  }
}

class SearchResults {
  const SearchResults({
    required this.query,
    this.courses = const [],
    this.lessons = const [],
    this.users = const [],
  });

  final String query;
  final List<SearchCourseHit> courses;
  final List<SearchLessonHit> lessons;
  final List<SearchUserHit> users;

  bool get isEmpty => courses.isEmpty && lessons.isEmpty && users.isEmpty;

  int get total => courses.length + lessons.length + users.length;

  factory SearchResults.fromJson(Map<String, dynamic> json) {
    List<T> section<T>(String key, T Function(Map<String, dynamic>) parse) {
      final raw = json[key];
      if (raw is! List) return const [];
      return raw
          .whereType<Map>()
          .map((row) => parse(Map<String, dynamic>.from(row)))
          .toList(growable: false);
    }

    return SearchResults(
      query: '${json['query'] ?? ''}',
      courses: section('courses', SearchCourseHit.fromJson),
      lessons: section('lessons', SearchLessonHit.fromJson),
      users: section('users', SearchUserHit.fromJson),
    );
  }
}

abstract interface class SearchRepository {
  Future<SearchResults> search(String query, {int limit = 5});
}

class ApiSearchRepository implements SearchRepository {
  ApiSearchRepository(this._api);

  final ApiClient _api;

  @override
  Future<SearchResults> search(String query, {int limit = 5}) async {
    final body = await _api.get(
      '/search',
      queryParameters: {'q': query, 'limit': limit},
    );
    final data = body['data'];
    if (data is! Map) {
      return SearchResults(query: query);
    }
    return SearchResults.fromJson(Map<String, dynamic>.from(data));
  }
}

final searchRepositoryProvider = Provider<SearchRepository>((ref) {
  return ApiSearchRepository(ref.watch(apiClientProvider));
});
