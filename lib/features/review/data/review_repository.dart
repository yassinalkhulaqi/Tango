import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/providers.dart';

class ReviewOption {
  const ReviewOption({
    required this.id,
    required this.label,
    this.isCorrect = false,
  });

  final String id;
  final String label;
  final bool isCorrect;

  factory ReviewOption.fromJson(Map<String, dynamic> json) {
    return ReviewOption(
      id: '${json['id'] ?? ''}',
      label: '${json['label'] ?? ''}',
      isCorrect: json['isCorrect'] == true,
    );
  }
}

class ReviewItem {
  const ReviewItem({
    required this.id,
    required this.prompt,
    this.explanation = '',
    this.quizTitle = '',
    this.options = const [],
    this.repetitions = 0,
  });

  final String id;
  final String prompt;
  final String explanation;
  final String quizTitle;
  final List<ReviewOption> options;
  final int repetitions;

  factory ReviewItem.fromJson(Map<String, dynamic> json) {
    final question = json['question'] is Map
        ? Map<String, dynamic>.from(json['question'] as Map)
        : const <String, dynamic>{};
    final quiz = json['quiz'] is Map
        ? Map<String, dynamic>.from(json['quiz'] as Map)
        : const <String, dynamic>{};
    final rawOptions = question['options'];
    return ReviewItem(
      id: '${json['id'] ?? ''}',
      prompt: '${question['prompt'] ?? ''}',
      explanation: '${question['explanation'] ?? ''}',
      quizTitle: '${quiz['title'] ?? ''}',
      repetitions: (json['repetitions'] as num?)?.toInt() ?? 0,
      options: rawOptions is List
          ? rawOptions
                .whereType<Map>()
                .map(
                  (row) =>
                      ReviewOption.fromJson(Map<String, dynamic>.from(row)),
                )
                .toList(growable: false)
          : const [],
    );
  }
}

class ReviewStats {
  const ReviewStats({this.due = 0, this.total = 0});

  final int due;
  final int total;

  factory ReviewStats.fromJson(Map<String, dynamic> json) {
    return ReviewStats(
      due: (json['due'] as num?)?.toInt() ?? 0,
      total: (json['total'] as num?)?.toInt() ?? 0,
    );
  }
}

abstract interface class ReviewRepository {
  Future<List<ReviewItem>> fetchDue({int limit = 20});
  Future<ReviewStats> stats();
  Future<void> answer(String id, {required bool correct});
}

Map<String, dynamic> _dataOf(Map<String, dynamic> body) {
  final raw = body['data'];
  if (raw is Map) return Map<String, dynamic>.from(raw);
  return body;
}

class ApiReviewRepository implements ReviewRepository {
  ApiReviewRepository(this._api);

  final ApiClient _api;

  @override
  Future<List<ReviewItem>> fetchDue({int limit = 20}) async {
    final body = await _api.get('/review', queryParameters: {'limit': limit});
    final raw = body['data'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((row) => ReviewItem.fromJson(Map<String, dynamic>.from(row)))
        .toList(growable: false);
  }

  @override
  Future<ReviewStats> stats() async {
    return ReviewStats.fromJson(_dataOf(await _api.get('/review/stats')));
  }

  @override
  Future<void> answer(String id, {required bool correct}) async {
    await _api.post('/review/$id/answer', data: {'correct': correct});
  }
}

final reviewRepositoryProvider = Provider<ReviewRepository>((ref) {
  return ApiReviewRepository(ref.watch(apiClientProvider));
});

final reviewStatsProvider = FutureProvider<ReviewStats>((ref) {
  return ref.watch(reviewRepositoryProvider).stats();
});
