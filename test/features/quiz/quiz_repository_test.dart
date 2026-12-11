import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/network/api_client.dart';
import 'package:tango/features/quiz/data/quiz_repository.dart';

class _FakeApiClient extends ApiClient {
  _FakeApiClient() : super(baseUrl: 'http://test.local');

  Map<String, dynamic> response = const {};
  Object? error;

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    if (error != null) throw error!;
    return response;
  }

  @override
  Future<Map<String, dynamic>> post(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
  }) async {
    if (error != null) throw error!;
    return response;
  }
}

void main() {
  group('QuizRepository', () {
    test('fetchQuiz maps the payload', () async {
      final api = _FakeApiClient()
        ..response = {
          'data': {
            'id': 'z1',
            'title': 'Quiz One',
            'questions': [
              {
                'id': 'q1',
                'question': 'Q?',
                'options': ['a', 'b'],
                'correctIndex': 1,
              },
            ],
          },
        };
      final repository = QuizRepository(api);

      final quiz = await repository.fetchQuiz('z1');

      expect(quiz, isNotNull);
      expect(quiz!.id, 'z1');
      expect(quiz.title, 'Quiz One');
      expect(quiz.questions.single.options, ['a', 'b']);
      expect(quiz.questions.single.correctIndex, 1);
    });

    test('fetchQuiz returns null for a malformed payload', () async {
      final api = _FakeApiClient()..response = {'data': 'nope'};

      expect(await QuizRepository(api).fetchQuiz('z1'), isNull);
    });

    test('fetchQuiz returns null on network errors', () async {
      final api = _FakeApiClient()..error = StateError('offline');

      expect(await QuizRepository(api).fetchQuiz('z1'), isNull);
    });

    test('submitAttempt parses the result and its pass flag', () async {
      final api = _FakeApiClient()
        ..response = {
          'data': {
            'attemptId': 'att-1',
            'scorePercent': 0.5,
            'correctCount': 1,
            'totalQuestions': 2,
            'xpAwarded': 10,
          },
        };
      final repository = QuizRepository(api);

      final result = await repository.submitAttempt(
        quizId: 'z1',
        answers: [1, null],
      );

      expect(result, isNotNull);
      expect(result!.attemptId, 'att-1');
      expect(result.scorePercent, 0.5);
      expect(result.passed, isFalse);
    });

    test('submitAttempt returns null on network errors', () async {
      final api = _FakeApiClient()..error = StateError('offline');

      expect(
        await QuizRepository(api).submitAttempt(quizId: 'z1', answers: []),
        isNull,
      );
    });
  });
}
