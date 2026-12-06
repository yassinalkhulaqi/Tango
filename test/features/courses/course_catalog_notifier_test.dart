import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/data/paged_repository.dart';
import 'package:tango/features/courses/data/course_catalog_repository.dart';
import 'package:tango/features/courses/data/course_filters.dart';
import 'package:tango/features/courses/domain/course_model.dart';
import 'package:tango/features/courses/presentation/state/course_catalog_notifier.dart';

class _FakeSource implements PagedDataSource<Course> {
  _FakeSource(this.courses);

  final List<Course> courses;

  @override
  Future<Page<Course>> load(PageRequest request) async =>
      Page<Course>(items: courses, hasMore: false);
}

const _flutter = Course(
  id: 'flutter',
  title: 'Flutter Fundamentals',
  subtitle: 'Build apps',
  category: 'Flutter',
  thumbnail: 'flutter',
  lessonCount: 10,
  progress: 3,
);
const _python = Course(
  id: 'python',
  title: 'Python 101',
  subtitle: 'Scripts',
  category: 'Python',
  thumbnail: 'python',
  lessonCount: 8,
  progress: 8,
);

ProviderContainer _container() => ProviderContainer(
  overrides: [
    coursesPagedRepositoryProvider.overrideWithValue(
      PagedRepository<Course>(_FakeSource(const [_flutter, _python])),
    ),
  ],
);

void main() {
  test('load fills the catalogue from the paged controller', () async {
    final container = _container();
    addTearDown(container.dispose);

    await container.read(courseCatalogProvider.notifier).load();

    final state = container.read(courseCatalogProvider);
    expect(state.isLoading, isFalse);
    expect(state.error, isNull);
    expect(state.courses, hasLength(2));
  });

  test('search filters the visible courses', () async {
    final container = _container();
    addTearDown(container.dispose);

    await container.read(courseCatalogProvider.notifier).load();
    container.read(courseCatalogProvider.notifier).setSearch('python');

    expect(container.read(courseCatalogProvider).visible.map((c) => c.id), [
      'python',
    ]);
  });

  test('category and progress filters narrow the list', () async {
    final container = _container();
    addTearDown(container.dispose);

    await container.read(courseCatalogProvider.notifier).load();
    final notifier = container.read(courseCatalogProvider.notifier);

    notifier.setCategory('Flutter');
    expect(container.read(courseCatalogProvider).visible, hasLength(1));

    notifier.setCategory('All');
    notifier.setProgress(CourseProgressFilter.completed);
    expect(container.read(courseCatalogProvider).visible.map((c) => c.id), [
      'python',
    ]);
  });

  test('a failing source surfaces an error instead of empty data', () async {
    final container = ProviderContainer(
      overrides: [
        coursesPagedRepositoryProvider.overrideWithValue(
          PagedRepository<Course>(_FailingSource()),
        ),
      ],
    );
    addTearDown(container.dispose);

    await container.read(courseCatalogProvider.notifier).load();

    final state = container.read(courseCatalogProvider);
    expect(state.isLoading, isFalse);
    expect(state.error, isNotNull);
    expect(state.courses, isEmpty);
  });
}

class _FailingSource implements PagedDataSource<Course> {
  @override
  Future<Page<Course>> load(PageRequest request) async =>
      throw Exception('offline');
}
