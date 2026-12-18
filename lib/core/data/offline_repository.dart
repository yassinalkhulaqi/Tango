import 'dart:async';
import 'dart:convert';

import '../data/ttl_cache.dart';
import 'cache_persistence.dart';

/// Cache-first list loading with a stale-on-error fallback and optional
/// persistence across restarts.
///
/// A fresh cached value is returned without network I/O. On a cache miss the
/// loader runs and its result replaces the cached value. When the loader fails,
/// the last good value (even if expired) is returned so connected screens stay
/// usable offline; with no cached value the error is rethrown and the page shows
/// its retry state instead of silently presenting an empty list.
///
/// When [persistence] and [encode]/[decode] are provided, successful loads are
/// written to disk and hydrating the store on first use restores them with
/// their original timestamps (so the TTL keeps counting from the fetch time).
class OfflineListStore<T> {
  OfflineListStore({
    this.ttl = CachePolicy.medium,
    TtlCache<List<T>>? cache,
    CachePersistence? persistence,
    Map<String, Object?> Function(T value)? encode,
    T Function(Map<String, Object?> json)? decode,
  }) : _cache = cache ?? TtlCache<List<T>>(),
       // ignore: prefer_initializing_formals
       _persistence = persistence,
       // ignore: prefer_initializing_formals
       _encode = encode,
       // ignore: prefer_initializing_formals
       _decode = decode;

  final Duration ttl;
  final TtlCache<List<T>> _cache;
  final CachePersistence? _persistence;
  final Map<String, Object?> Function(T value)? _encode;
  final T Function(Map<String, Object?> json)? _decode;

  Future<void>? _hydration;
  final Map<String, Future<List<T>>> _inFlight = <String, Future<List<T>>>{};

  bool get isPersistent =>
      _persistence != null && _encode != null && _decode != null;

  /// One-time load of persisted entries into the in-memory cache.
  Future<void> hydrate() {
    return _hydration ??= _hydrate();
  }

  Future<void> _hydrate() async {
    if (!isPersistent) return;
    try {
      final stored = await _persistence!.readAll();
      for (final entry in stored.entries) {
        final decoded = jsonDecode(entry.value);
        if (decoded is! Map) continue;
        final items = decoded['items'];
        final savedAt = DateTime.tryParse('${decoded['savedAt']}');
        if (items is! List || savedAt == null) continue;
        final values = items
            .whereType<Map>()
            .map((item) => _decode!(Map<String, Object?>.from(item)))
            .toList();
        _cache.restore(entry.key, values, createdAt: savedAt, ttl: ttl);
      }
    } on Object {
      // A corrupt cache must never break the app: start cold instead.
    }
  }

  List<T>? peek(String key) => _cache.get(key);

  Future<List<T>> fetch(
    String key,
    Future<List<T>> Function() loader, {
    bool forceRefresh = false,
  }) async {
    await hydrate();
    final stale = _cache.peekStale(key);
    if (!forceRefresh) {
      final cached = _cache.get(key);
      if (cached != null) return cached;
    }
    final pending = _inFlight[key];
    if (pending != null) return pending;
    final tracked = _load(key, loader, stale: forceRefresh ? null : stale);
    _inFlight[key] = tracked;
    try {
      return await tracked;
    } finally {
      _inFlight.remove(key);
    }
  }

  /// Stale-while-revalidate: a cached value (fresh or stale) is returned
  /// immediately while a background refresh runs; without one the loader is
  /// awaited. The background refresh updates cache and persistence, so the
  /// next read sees it.
  Future<List<T>> fetchRevalidating(
    String key,
    Future<List<T>> Function() loader,
  ) async {
    await hydrate();
    final stale = _cache.peekStale(key);
    if (stale == null) return fetch(key, loader);
    final fresh = _cache.get(key);
    if (fresh == null) {
      unawaited(
        fetch(key, loader, forceRefresh: true).catchError((_) => stale),
      );
    }
    return fresh ?? stale;
  }

  Future<List<T>> _load(
    String key,
    Future<List<T>> Function() loader, {
    required List<T>? stale,
  }) async {
    try {
      final fresh = await loader();
      _cache.set(key, fresh, ttl: ttl);
      await _persist(key, fresh);
      return fresh;
    } on Object {
      if (stale != null) return stale;
      rethrow;
    }
  }

  Future<void> _persist(String key, List<T> value) async {
    if (!isPersistent) return;
    try {
      await _persistence!.write(
        key,
        jsonEncode({
          'savedAt': DateTime.now().toUtc().toIso8601String(),
          'items': value.map((item) => _encode!(item)).toList(),
        }),
      );
    } on Object {
      // Persistence is best effort; the in-memory cache still works.
    }
  }

  void invalidate(String key) {
    _cache.invalidate(key);
    if (isPersistent) unawaited(_persistence!.delete(key).catchError((_) {}));
  }

  void invalidateWhere(bool Function(String key) predicate) {
    final keys = <String>[];
    _cache.invalidateWhere((key) {
      final matches = predicate(key);
      if (matches) keys.add(key);
      return matches;
    });
    if (!isPersistent) return;
    for (final key in keys) {
      unawaited(_persistence!.delete(key).catchError((_) {}));
    }
  }

  void clear() {
    _cache.clear();
  }
}
