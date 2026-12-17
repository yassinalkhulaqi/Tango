import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/data/cache_persistence.dart';
import 'package:tango/core/data/offline_repository.dart';
import 'package:tango/core/data/ttl_cache.dart';

class FakePersistence implements CachePersistence {
  FakePersistence([Map<String, String>? seed]) : values = {...?seed};

  final Map<String, String> values;
  int writes = 0;
  int deletes = 0;

  @override
  Future<Map<String, String>> readAll() async => Map.of(values);

  @override
  Future<void> write(String key, String value) async {
    writes++;
    values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    deletes++;
    values.remove(key);
  }
}

OfflineListStore<int> storeWith(
  FakePersistence persistence, {
  Duration ttl = const Duration(minutes: 5),
}) {
  return OfflineListStore<int>(
    persistence: persistence,
    ttl: ttl,
    encode: (value) => {'v': value},
    decode: (json) => json['v'] as int,
  );
}

void main() {
  test('a successful load is persisted and hydrated by a new store', () async {
    final persistence = FakePersistence();
    final first = storeWith(persistence);
    await first.fetch('list', () async => [1, 2, 3]);
    expect(persistence.values, contains('list'));

    final second = storeWith(persistence);
    var loaderCalled = false;
    final restored = await second.fetch('list', () async {
      loaderCalled = true;
      return <int>[];
    });
    expect(restored, [1, 2, 3]);
    expect(loaderCalled, isFalse);
  });

  test('hydration keeps the original fetch time for the TTL', () async {
    final old = jsonEncode({
      'savedAt': DateTime.now()
          .subtract(const Duration(hours: 2))
          .toUtc()
          .toIso8601String(),
      'items': [
        {'v': 9},
      ],
    });
    final persistence = FakePersistence({'list': old});
    final store = storeWith(persistence, ttl: const Duration(minutes: 5));

    expect(await store.fetch('list', () async => [1]), [1]);
    expect(store.peek('list'), [1]);
  });

  test(
    'an expired persisted entry still serves as an offline fallback',
    () async {
      final old = jsonEncode({
        'savedAt': DateTime.now()
            .subtract(const Duration(hours: 2))
            .toUtc()
            .toIso8601String(),
        'items': [
          {'v': 7},
        ],
      });
      final store = storeWith(FakePersistence({'list': old}));

      final value = await store.fetch(
        'list',
        () => Future<List<int>>.error('offline'),
      );
      expect(value, [7]);
    },
  );

  test('invalidate removes the persisted entry', () async {
    final persistence = FakePersistence();
    final store = storeWith(persistence);
    await store.fetch('list', () async => [1]);
    store.invalidate('list');
    await Future<void>.delayed(Duration.zero);
    expect(persistence.values, isEmpty);
    expect(persistence.deletes, 1);
  });

  test('corrupt persisted data is ignored instead of crashing', () async {
    final store = storeWith(FakePersistence({'list': '{not json'}));
    expect(await store.fetch('list', () async => [5]), [5]);
  });

  test('without a codec nothing is persisted', () async {
    final persistence = FakePersistence();
    final store = OfflineListStore<int>(persistence: persistence);
    await store.fetch('list', () async => [1]);
    expect(persistence.values, isEmpty);
    expect(store.isPersistent, isFalse);
  });

  test('stale-while-revalidate returns stale data and refreshes', () async {
    var now = DateTime.utc(2026, 1, 1);
    final cache = TtlCache<List<int>>(clock: () => now);
    final store = OfflineListStore<int>(
      cache: cache,
      ttl: const Duration(seconds: 10),
    );
    await store.fetch('list', () async => [1]);

    now = now.add(const Duration(seconds: 30));
    final refresh = Completer<List<int>>();
    final returned = await store.fetchRevalidating(
      'list',
      () => refresh.future,
    );
    expect(returned, [1]);

    refresh.complete([2]);
    await Future<void>.delayed(Duration.zero);
    expect(store.peek('list'), [2]);
  });

  test('stale-while-revalidate awaits the loader without cache', () async {
    final store = OfflineListStore<int>();
    expect(await store.fetchRevalidating('list', () async => [3]), [3]);
  });

  test('concurrent fetches share one loader call', () async {
    var calls = 0;
    final store = OfflineListStore<int>();
    Future<List<int>> loader() async {
      calls++;
      await Future<void>.delayed(const Duration(milliseconds: 5));
      return [1];
    }

    await Future.wait([
      store.fetch('list', loader),
      store.fetch('list', loader),
    ]);
    expect(calls, 1);
  });
}
