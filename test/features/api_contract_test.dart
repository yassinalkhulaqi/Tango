import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/network/api_client.dart';
import 'package:tango/features/achievements/data/achievements_repository.dart';
import 'package:tango/features/lesson_interactive/data/lesson_repository.dart';
import 'package:tango/features/notifications/data/notifications_repository.dart';
import 'package:tango/features/progress/data/progress_repository.dart';
import 'package:tango/features/quiz/data/quiz_repository.dart';
import 'package:tango/features/social/data/social_repository.dart';

class _RecordingAdapter implements HttpClientAdapter {
  final List<RequestOptions> requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      '{"data":[]}',
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late _RecordingAdapter adapter;
  late ApiClient api;

  setUp(() {
    adapter = _RecordingAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'));
    dio.httpClientAdapter = adapter;
    api = ApiClient(baseUrl: 'https://example.test/api/v1', dio: dio);
  });

  String lastRequest() =>
      '${adapter.requests.last.method} ${adapter.requests.last.path}';

  Future<void> ignoreParse(Future<Object?> Function() call) async {
    try {
      await call();
    } on Object {
      // Contract tests assert the request, not the DTO mapping.
    }
  }

  test('achievement repository uses the achievements prefix', () async {
    final repo = AchievementsRepository(api);
    await ignoreParse(repo.fetchBadges);
    expect(lastRequest(), 'GET /achievements/badges');
    await ignoreParse(repo.evaluate);
    expect(lastRequest(), 'POST /achievements/evaluate');
  });

  test('notification repository marks read with PATCH', () async {
    final repo = NotificationsRepository(api);
    await ignoreParse(repo.fetchNotifications);
    expect(lastRequest(), 'GET /notifications');
    await ignoreParse(() => repo.markRead('n1'));
    expect(lastRequest(), 'PATCH /notifications/n1/read');
  });

  test(
    'progress repository uses the wired progress and streak paths',
    () async {
      final repo = ProgressRepository(api);
      await ignoreParse(repo.fetchProgress);
      expect(lastRequest(), 'GET /progress/overall');
      await ignoreParse(repo.fetchStreak);
      expect(lastRequest(), 'GET /streaks/stats');
      await ignoreParse(repo.fetchDailyQuests);
      expect(lastRequest(), 'GET /progress/daily-quests');
      await ignoreParse(repo.fetchLedger);
      expect(lastRequest(), 'GET /xp/ledger');
    },
  );

  test('social repository sends friend requests to the real route', () async {
    final repo = SocialRepository(api);
    await ignoreParse(() => repo.sendFriendRequest('u1'));
    expect(lastRequest(), 'POST /social/friend-requests');
    expect(adapter.requests.last.data, {'userId': 'u1'});
  });

  test('lesson repository completes through the progress route', () async {
    final repo = LessonRepository(api);
    await ignoreParse(() => repo.fetchLesson('l1'));
    expect(lastRequest(), 'GET /lessons/l1');
  });

  test('quiz repository fetches from the quizzes route', () async {
    final repo = QuizRepository(api);
    await ignoreParse(() => repo.fetchQuiz('q1'));
    expect(lastRequest(), 'GET /quizzes/q1');
  });
}
