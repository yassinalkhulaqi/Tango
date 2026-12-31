import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/localization/app_localizations.dart';
import 'package:tango/features/search/data/search_history.dart';
import 'package:tango/features/search/data/search_repository.dart';
import 'package:tango/features/search/presentation/pages/search_page.dart';

class _MemoryHistory implements SearchHistoryStore {
  _MemoryHistory([List<String>? seed]) : entries = [...?seed];

  List<String> entries;

  @override
  List<String> read() => List.unmodifiable(entries);

  @override
  Future<List<String>> add(String query) async {
    entries = [query, ...entries.where((entry) => entry != query)];
    return read();
  }

  @override
  Future<void> clear() async => entries = [];
}

class _FakeRepository implements SearchRepository {
  _FakeRepository(this.results);

  SearchResults results;

  @override
  Future<SearchResults> search(String query, {int limit = 5}) async {
    return results;
  }
}

Widget _harness({
  required SearchRepository repository,
  SearchHistoryStore? history,
}) {
  return ProviderScope(
    overrides: [
      searchRepositoryProvider.overrideWithValue(repository),
      searchHistoryStoreProvider.overrideWith(
        (ref) async => history ?? _MemoryHistory(),
      ),
    ],
    child: const MaterialApp(
      localizationsDelegates: AppLocalizations.delegates,
      supportedLocales: [Locale('en')],
      home: SearchPage(),
    ),
  );
}

void main() {
  testWidgets('shows the hint and the recent searches while idle', (
    tester,
  ) async {
    await tester.pumpWidget(
      _harness(
        repository: _FakeRepository(const SearchResults(query: '')),
        history: _MemoryHistory(['flutter', 'dart']),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Search courses, lessons and people'), findsOneWidget);
    expect(find.text('Recent searches'), findsOneWidget);
    expect(find.text('flutter'), findsOneWidget);
    expect(find.text('dart'), findsOneWidget);
  });

  testWidgets('typing searches after the debounce and renders sections', (
    tester,
  ) async {
    await tester.pumpWidget(
      _harness(
        repository: _FakeRepository(
          const SearchResults(
            query: 'flutter',
            courses: [SearchCourseHit(id: 'c1', title: 'Flutter Basics')],
            lessons: [SearchLessonHit(id: 'l1', title: 'Widgets 101')],
            users: [SearchUserHit(id: 'u1', displayName: 'Flutter Fan')],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'flutter');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(find.text('Flutter Basics'), findsOneWidget);
    expect(find.text('Widgets 101'), findsOneWidget);
    expect(find.text('Flutter Fan'), findsOneWidget);
    expect(find.text('People'), findsOneWidget);
  });

  testWidgets('an empty response shows the no-results state', (tester) async {
    await tester.pumpWidget(
      _harness(repository: _FakeRepository(const SearchResults(query: 'zzz'))),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(find.text('No results'), findsOneWidget);
    expect(
      find.text('Nothing matched "zzz". Try a different word.'),
      findsOneWidget,
    );
  });
}
