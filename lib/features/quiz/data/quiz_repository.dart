import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/providers.dart';
import '../domain/quiz_model.dart';
import 'quiz_dto.dart';

class QuizRepository {
  QuizRepository(this._api);

  final ApiClient _api;

  Future<QuizDto?> fetchQuiz(String quizId) async {
    try {
      final body = await _api.get('/quizzes/$quizId');
      final data = body['data'];
      if (data is! Map) return null;
      return QuizDto.fromJson(Map<String, dynamic>.from(data));
    } on Object {
      return null;
    }
  }

  /// Submits selected options. Returns the server-graded result, or null when
  /// the request failed (network/validation) so the UI can offer a retry
  /// instead of navigating to a fake success screen.
  Future<QuizAttemptResult?> submitAttempt({
    required String quizId,
    required List<QuizAnswer> answers,
  }) async {
    try {
      final body = await _api.post(
        '/quizzes/$quizId/attempts',
        data: {'answers': answers.map((answer) => answer.toJson()).toList()},
      );
      return QuizAttemptResult.fromJson(body);
    } on Object {
      return null;
    }
  }
}

final quizRepositoryProvider = Provider<QuizRepository>((ref) {
  return QuizRepository(ref.watch(apiClientProvider));
});

final quizFutureProvider = FutureProvider.family<QuizDto?, String>((
  ref,
  quizId,
) async {
  return ref.watch(quizRepositoryProvider).fetchQuiz(quizId);
});
