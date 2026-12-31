import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tango/core/network/api_client.dart';
import 'package:tango/core/network/api_exception.dart';
import 'package:tango/features/search/data/search_history.dart';
import 'package:tango/features/search/data/search_repository.dart';
import 'package:tango/features/search/presentation/controllers/search_controller.dart';

class _MemoryHistory implements SearchHistoryStore {
  _MemoryHistory([List<String>? seed]) : entries = [...?seed];

  List<String> entries;

  @override
  List<String> read() => List.unmodifiable(entries);

  @override
  Future<List<String>> add(String query) async {
    final term = query.trim();
    entries = [
      term,
      ...entries.where((entry) => entry.toLowerCase() != term.toLowerCase()),
    ].take(PrefsSearchHistory.maxEntries).toList();
    return read();
  }

  @override
  Future<void> clear() async => entries = [];
}

class _FakeRepository implements SearchRepository {
  _FakeRepository({this.failCode, this.handler});

  final String? failCode;
  Future<SearchResults> Function(String query)? handler;
  final List<String> queries = <String>[];

  @override
  Future<SearchResults> search(String query, {int limit = 5}) async {
    queries.add(query);
    if (handler != null) return handler!(query);
    if (failCode != null) {
      throw ApiException(code: failCode!, message: 'failed', statusCode: 500);
    }
    return SearchResults(
      query: query,
      courses: [SearchCourseHit(id: 'c1', title: 'Course for $query')],
    );
  }
}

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

void main() {
  group('SearchResults parsing', () {
    test('reads every section and tolerates missing ones', () {
      final results = SearchResults.fromJson({
        'query': 'flutter',
        'courses': [
          {
            'id': 'c1',
            'title': 'Flutter Basics',
            'category': 'Flutter',
            'moduleCount': 3,
          },
        ],
        'lessons': [
          {
            'id': 'l1',
            'title': 'Widgets',
            'courseId': 'c1',
            'courseTitle': 'Flutter Basics',
          },
        ],
        'users': [
          {'id': 'u1', 'displayName': 'Flutter Fan', 'level': 4, 'xp': 900},
        ],
      });

      expect(results.query, 'flutter');
      expect(results.courses.single.title, 'Flutter Basics');
      expect(results.courses.single.moduleCount, 3);
      expect(results.lessons.single.courseTitle, 'Flutter Basics');
      expect(results.users.single.initials, 'FF');
      expect(results.total, 3);
      expect(results.isEmpty, isFalse);

      final partial = SearchResults.fromJson({'query': 'x'});
      expect(partial.isEmpty, isTrue);
    });
  });

  group('ApiSearchRepository', () {
    test('sends the query and parses the envelope', () async {
      final adapter = _RecordingAdapter(
        (_) => {
          'data': {
            'query': 'dart',
            'courses': [
              {'id': 'c1', 'title': 'Dart Basics'},
            ],
          },
        },
      );
      final dio = Dio(BaseOptions(baseUrl: 'https://api.test/api/v1'))
        ..httpClientAdapter = adapter;
      final repository = ApiSearchRepository(
        ApiClient(baseUrl: 'https://api.test/api/v1', dio: dio),
      );

      final results = await repository.search('dart', limit: 7);

      final request = adapter.requests.single;
      expect(request.path, '/search');
      expect(request.queryParameters, {'q': 'dart', 'limit': 7});
      expect(results.courses.single.id, 'c1');
    });
  });

  group('PrefsSearchHistory', () {
    late PrefsSearchHistory history;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      history = PrefsSearchHistory(await SharedPreferences.getInstance());
    });

    test(
      'keeps the newest term first and de-duplicates case-insensitively',
      () async {
        await history.add('Flutter');
        await history.add('dart');
        await history.add('flutter');

        expect(history.read(), ['flutter', 'dart']);
      },
    );

    test('caps the history and ignores short terms', () async {
      for (var i = 0; i < PrefsSearchHistory.maxEntries + 3; i++) {
        await history.add('term $i');
      }
      await history.add('x');

      expect(history.read(), hasLength(PrefsSearchHistory.maxEntries));
      expect(history.read().first, 'term ${PrefsSearchHistory.maxEntries + 2}');
      expect(history.read(), isNot(contains('x')));
    });

    test('clears', () async {
      await history.add('flutter');
      await history.clear();
      expect(history.read(), isEmpty);
    });
  });

  group('SearchController', () {
    test('debounces rapid typing into a single request', () async {
      final repository = _FakeRepository();
      final controller = SearchController(
        repository,
        () async => _MemoryHistory(),
        debounce: const Duration(milliseconds: 20),
      );
      addTearDown(controller.dispose);

      controller.onQueryChanged('fl');
      controller.onQueryChanged('flu');
      controller.onQueryChanged('flut');
      await Future<void>.delayed(const Duration(milliseconds: 60));

      expect(repository.queries, ['flut']);
      expect(controller.state.phase, SearchPhase.success);
    });

    test('a short query resets to idle and drops results', () async {
      final repository = _FakeRepository();
      final controller = SearchController(
        repository,
        () async => _MemoryHistory(),
        debounce: Duration.zero,
      );
      addTearDown(controller.dispose);

      controller.onQueryChanged('flutter');
      await Future<void>.delayed(Duration.zero);
      expect(controller.state.results, isNotNull);

      controller.onQueryChanged('f');
      expect(controller.state.phase, SearchPhase.idle);
      expect(controller.state.results, isNull);
    });

    test('late responses from older queries are ignored', () async {
      final first = Completer<SearchResults>();
      final second = Completer<SearchResults>();
      final repository = _FakeRepository(
        handler: (query) => query == 'first' ? first.future : second.future,
      );
      final controller = SearchController(
        repository,
        () async => _MemoryHistory(),
        debounce: Duration.zero,
      );
      addTearDown(controller.dispose);

      unawaited(controller.submit('first'));
      await Future<void>.delayed(Duration.zero);
      unawaited(controller.submit('second'));
      await Future<void>.delayed(Duration.zero);

      second.complete(
        const SearchResults(
          query: 'second',
          users: [SearchUserHit(id: 'u2', displayName: 'Second')],
        ),
      );
      await Future<void>.delayed(Duration.zero);
      first.complete(const SearchResults(query: 'first'));

      expect(controller.state.query, 'second');
      expect(controller.state.results?.users.single.displayName, 'Second');
    });

    test('records submitted terms in the history', () async {
      final history = _MemoryHistory(['old']);
      final controller = SearchController(
        _FakeRepository(),
        () async => history,
        debounce: Duration.zero,
      );
      addTearDown(controller.dispose);

      await controller.submit('flutter');

      expect(controller.state.history, ['flutter', 'old']);
      expect(history.entries.first, 'flutter');
    });

    test('loads and clears history', () async {
      final history = _MemoryHistory(['dart', 'flutter']);
      final controller = SearchController(
        _FakeRepository(),
        () async => history,
        debounce: Duration.zero,
      );
      addTearDown(controller.dispose);

      await controller.loadHistory();
      expect(controller.state.history, ['dart', 'flutter']);

      await controller.clearHistory();
      expect(controller.state.history, isEmpty);
      expect(history.entries, isEmpty);
    });

    test('failures keep the error code and retry re-runs the query', () async {
      final repository = _FakeRepository(failCode: 'network_unreachable');
      final controller = SearchController(
        repository,
        () async => _MemoryHistory(),
        debounce: Duration.zero,
      );
      addTearDown(controller.dispose);

      await controller.submit('flutter');
      expect(controller.state.phase, SearchPhase.failure);
      expect(controller.state.errorCode, 'network_unreachable');

      repository.handler = (query) async => SearchResults(query: query);
      await controller.retry();
      expect(controller.state.phase, SearchPhase.empty);
      expect(repository.queries, ['flutter', 'flutter']);
    });
  });
}
