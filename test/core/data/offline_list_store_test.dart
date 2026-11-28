import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/data/offline_repository.dart';
import 'package:tango/core/data/ttl_cache.dart';

Future<List<int>> offline() => Future<List<int>>.error('offline');

void main() {
  test('successful load is cached and reused', () async {
    var calls = 0;
    final store = OfflineListStore<int>();
    Future<List<int>> loader() async {
      calls++;
      return [1, 2, 3];
    }

    expect(await store.fetch('key', loader), [1, 2, 3]);
    expect(await store.fetch('key', loader), [1, 2, 3]);
    expect(calls, 1);
  });

  test('network failure returns the last good value', () async {
    final store = OfflineListStore<int>();
    await store.fetch('key', () async => [7]);
    expect(await store.fetch('key', offline), [7]);
  });

  test('network failure without a cache rethrows', () async {
    final store = OfflineListStore<int>();
    expect(store.fetch('key', offline), throwsA(isNotNull));
  });

  test('force refresh never hides a failure behind stale data', () async {
    final store = OfflineListStore<int>();
    await store.fetch('key', () async => [9]);
    expect(store.fetch('key', offline, forceRefresh: true), throwsA(isNotNull));
  });

  test('invalidate removes the cached value', () async {
    final store = OfflineListStore<int>();
    await store.fetch('key', () async => [4]);
    store.invalidate('key');
    expect(store.peek('key'), isNull);
  });

  test('expired entries still serve as an offline fallback', () async {
    var now = DateTime.utc(2026, 1, 1);
    final cache = TtlCache<List<int>>(clock: () => now);
    final store = OfflineListStore<int>(
      cache: cache,
      ttl: const Duration(seconds: 10),
    );
    await store.fetch('key', () async => [1]);

    now = now.add(const Duration(seconds: 11));

    expect(await store.fetch('key', offline), [1]);
  });

  test('invalidateWhere clears all keys with a prefix', () async {
    final store = OfflineListStore<int>();
    await store.fetch('leaderboard:weekly', () async => [1]);
    await store.fetch('leaderboard:monthly', () async => [2]);
    store.invalidateWhere((key) => key.startsWith('leaderboard:'));
    expect(store.peek('leaderboard:weekly'), isNull);
    expect(store.peek('leaderboard:monthly'), isNull);
  });
}
