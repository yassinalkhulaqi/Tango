import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/localization/app_localizations.dart';
import 'package:tango/core/network/api_client.dart';
import 'package:tango/core/network/api_exception.dart';
import 'package:tango/features/review/data/review_repository.dart';
import 'package:tango/features/review/presentation/controllers/review_session_controller.dart';
import 'package:tango/features/review/presentation/pages/review_page.dart';

class _RecordingAdapter implements HttpClientAdapter {
  _RecordingAdapter(this.responder);

  final Map<String, dynamic> Function(RequestOptions options) responder;
  final List<RequestOptions> requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      jsonEncode(responder(options)),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _FakeReviewRepository implements ReviewRepository {
  _FakeReviewRepository({List<ReviewItem>? items}) : items = [...?items];

  List<ReviewItem> items;
  String? failCode;
  final List<String> calls = <String>[];

  @override
  Future<List<ReviewItem>> fetchDue({int limit = 20}) async {
    calls.add('due');
    if (failCode != null) {
      throw ApiException(code: failCode!, message: 'failed', statusCode: 500);
    }
    return List.of(items);
  }

  @override
  Future<ReviewStats> stats() async =>
      ReviewStats(due: items.length, total: items.length);

  @override
  Future<void> answer(String id, {required bool correct}) async {
    calls.add('answer:$id:$correct');
    if (failCode != null) {
      throw ApiException(code: failCode!, message: 'failed', statusCode: 400);
    }
    items = items.where((item) => item.id != id).toList();
  }
}

ReviewItem _item(String id) => ReviewItem(
  id: id,
  prompt: 'Question $id?',
  explanation: 'Because $id.',
  quizTitle: 'Dart Basics',
  options: const [
    ReviewOption(id: 'o1', label: 'Right', isCorrect: true),
    ReviewOption(id: 'o2', label: 'Wrong'),
  ],
);

void main() {
  group('ApiReviewRepository', () {
    ({ApiReviewRepository repository, _RecordingAdapter adapter}) build(
      Map<String, dynamic> Function(RequestOptions options) responder,
    ) {
      final adapter = _RecordingAdapter(responder);
      final dio = Dio(BaseOptions(baseUrl: 'https://api.test/api/v1'))
        ..httpClientAdapter = adapter;
      return (
        repository: ApiReviewRepository(
          ApiClient(baseUrl: 'https://api.test/api/v1', dio: dio),
        ),
        adapter: adapter,
      );
    }

    test('parses due items with question and options', () async {
      final built = build(
        (_) => {
          'data': [
            {
              'id': 'item-1',
              'repetitions': 2,
              'quiz': {'title': 'Dart Basics'},
              'question': {
                'prompt': 'What is a widget?',
                'explanation': 'A UI building block.',
                'options': [
                  {
                    'id': 'o1',
                    'label': 'A UI building block',
                    'isCorrect': true,
                  },
                  {'id': 'o2', 'label': 'A database', 'isCorrect': false},
                ],
              },
            },
          ],
        },
      );

      final items = await built.repository.fetchDue();

      expect(built.adapter.requests.single.path, '/review');
      expect(built.adapter.requests.single.queryParameters, {'limit': 20});
      expect(items.single.prompt, 'What is a widget?');
      expect(items.single.quizTitle, 'Dart Basics');
      expect(items.single.options.first.isCorrect, isTrue);
      expect(items.single.repetitions, 2);
    });

    test('reads stats and posts answers', () async {
      final built = build((options) {
        if (options.path == '/review/stats') {
          return {
            'data': {'due': 3, 'total': 9},
          };
        }
        return {
          'data': {'id': 'item-1', 'intervalDays': 3},
        };
      });

      final stats = await built.repository.stats();
      expect(stats.due, 3);
      expect(stats.total, 9);

      await built.repository.answer('item-1', correct: false);
      final answer = built.adapter.requests.last;
      expect(answer.path, '/review/item-1/answer');
      expect(answer.data, {'correct': false});
    });
  });

  group('ReviewSessionController', () {
    test('loads the queue', () async {
      final repository = _FakeReviewRepository(items: [_item('a'), _item('b')]);
      final controller = ReviewSessionController(repository);
      addTearDown(controller.dispose);

      await controller.start();

      expect(controller.state.phase, ReviewPhase.answering);
      expect(controller.state.total, 2);
      expect(controller.state.current?.id, 'a');
    });

    test('reports an empty queue', () async {
      final controller = ReviewSessionController(_FakeReviewRepository());
      addTearDown(controller.dispose);

      await controller.start();

      expect(controller.state.phase, ReviewPhase.empty);
    });

    test('surfaces load failures', () async {
      final repository = _FakeReviewRepository()
        ..failCode = 'network_unreachable';
      final controller = ReviewSessionController(repository);
      addTearDown(controller.dispose);

      await controller.start();

      expect(controller.state.phase, ReviewPhase.failure);
      expect(controller.state.errorCode, 'network_unreachable');
    });

    test('reveals, grades and advances until the summary', () async {
      final repository = _FakeReviewRepository(items: [_item('a'), _item('b')]);
      final controller = ReviewSessionController(repository);
      addTearDown(controller.dispose);
      await controller.start();

      controller.reveal('o1');
      expect(controller.state.phase, ReviewPhase.revealed);
      await controller.next();
      expect(repository.calls, contains('answer:a:true'));
      expect(controller.state.current?.id, 'b');
      expect(controller.state.correctCount, 1);

      controller.reveal('o2');
      await controller.next();
      expect(repository.calls, contains('answer:b:false'));
      expect(controller.state.phase, ReviewPhase.finished);
      expect(controller.state.correctCount, 1);
    });

    test('ignores reveal before answering and next before revealing', () async {
      final repository = _FakeReviewRepository(items: [_item('a')]);
      final controller = ReviewSessionController(repository);
      addTearDown(controller.dispose);
      await controller.start();

      await controller.next();
      expect(repository.calls, isNot(contains(startsWith('answer'))));

      controller.reveal('o1');
      controller.reveal('o2');
      expect(controller.state.revealedOptionId, 'o1');
    });

    test('keeps the card when recording the grade fails', () async {
      final repository = _FakeReviewRepository(items: [_item('a')]);
      final controller = ReviewSessionController(repository);
      addTearDown(controller.dispose);
      await controller.start();
      controller.reveal('o1');
      repository.failCode = 'VALIDATION_ERROR';

      await controller.next();

      expect(controller.state.phase, ReviewPhase.failure);
      expect(controller.state.errorCode, 'VALIDATION_ERROR');
    });

    test('restarts the same queue', () async {
      final repository = _FakeReviewRepository(items: [_item('a')]);
      final controller = ReviewSessionController(repository);
      addTearDown(controller.dispose);
      await controller.start();
      controller.reveal('o1');
      await controller.next();
      expect(controller.state.phase, ReviewPhase.finished);

      controller.restart();

      expect(controller.state.phase, ReviewPhase.answering);
      expect(controller.state.index, 0);
      expect(controller.state.correctCount, 0);
    });
  });

  group('ReviewPage', () {
    Widget harness(_FakeReviewRepository repository) {
      return ProviderScope(
        overrides: [reviewRepositoryProvider.overrideWithValue(repository)],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.delegates,
          supportedLocales: [Locale('en')],
          home: ReviewPage(),
        ),
      );
    }

    testWidgets('answers a card and reaches the summary', (tester) async {
      final repository = _FakeReviewRepository(items: [_item('a')]);
      await tester.pumpWidget(harness(repository));
      await tester.pumpAndSettle();

      expect(find.text('Question a?'), findsOneWidget);
      expect(find.text('1 of 1'), findsOneWidget);

      await tester.tap(find.text('Right'));
      await tester.pumpAndSettle();
      expect(find.text('Correct!'), findsOneWidget);
      expect(find.text('Because a.'), findsOneWidget);

      await tester.tap(find.text('Finish'));
      await tester.pumpAndSettle();

      expect(find.text('Review complete'), findsOneWidget);
      expect(find.text('1 of 1 correct'), findsOneWidget);
      expect(repository.calls, contains('answer:a:true'));
    });

    testWidgets('shows the empty state', (tester) async {
      await tester.pumpWidget(harness(_FakeReviewRepository()));
      await tester.pumpAndSettle();

      expect(find.text('Nothing to review'), findsOneWidget);
    });
  });
}
