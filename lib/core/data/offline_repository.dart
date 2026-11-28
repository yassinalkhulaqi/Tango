import '../data/ttl_cache.dart';

/// Cache-first list loading with a stale-on-error fallback.
///
/// A fresh cached value is returned without network I/O. On a cache miss the
/// loader runs and its result replaces the cached value. When the loader fails,
/// the last good value (even if expired) is returned so connected screens stay
/// usable offline; with no cached value the error is rethrown and the page shows
/// its retry state instead of silently presenting an empty list.
class OfflineListStore<T> {
  OfflineListStore({this.ttl = CachePolicy.medium, TtlCache<List<T>>? cache})
    : _cache = cache ?? TtlCache<List<T>>();

  final Duration ttl;
  final TtlCache<List<T>> _cache;

  List<T>? peek(String key) => _cache.get(key);

  Future<List<T>> fetch(
    String key,
    Future<List<T>> Function() loader, {
    bool forceRefresh = false,
  }) async {
    final stale = _cache.peekStale(key);
    if (!forceRefresh) {
      final cached = _cache.get(key);
      if (cached != null) return cached;
    }
    try {
      final fresh = await loader();
      _cache.set(key, fresh, ttl: ttl);
      return fresh;
    } on Object {
      if (!forceRefresh && stale != null) return stale;
      rethrow;
    }
  }

  void invalidate(String key) => _cache.invalidate(key);

  void invalidateWhere(bool Function(String key) predicate) =>
      _cache.invalidateWhere(predicate);

  void clear() => _cache.clear();
}
