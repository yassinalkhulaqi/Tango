import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/state/app_providers.dart';

/// Recent search terms, most recent first, bounded and de-duplicated
/// case-insensitively.
abstract interface class SearchHistoryStore {
  List<String> read();
  Future<List<String>> add(String query);
  Future<void> clear();
}

class PrefsSearchHistory implements SearchHistoryStore {
  PrefsSearchHistory(this._prefs);

  static const String key = 'search_history';
  static const int maxEntries = 8;

  final SharedPreferences _prefs;

  @override
  List<String> read() =>
      List<String>.unmodifiable(_prefs.getStringList(key) ?? const <String>[]);

  @override
  Future<List<String>> add(String query) async {
    final term = query.trim();
    if (term.length < 2) return read();
    final next = <String>[
      term,
      ...read().where((entry) => entry.toLowerCase() != term.toLowerCase()),
    ].take(maxEntries).toList(growable: false);
    await _prefs.setStringList(key, next);
    return List<String>.unmodifiable(next);
  }

  @override
  Future<void> clear() async {
    await _prefs.remove(key);
  }
}

final searchHistoryStoreProvider = FutureProvider<SearchHistoryStore>((
  ref,
) async {
  final prefs = await ref.watch(preferencesProvider.future);
  return PrefsSearchHistory(prefs);
});
