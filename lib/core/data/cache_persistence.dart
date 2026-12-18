import 'package:shared_preferences/shared_preferences.dart';

/// Key/value persistence for the offline cache. Kept behind an interface so
/// tests run without the platform channel and another backend (database,
/// encrypted storage) can replace shared preferences later.
abstract interface class CachePersistence {
  Future<Map<String, String>> readAll();
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class SharedPreferencesCachePersistence implements CachePersistence {
  SharedPreferencesCachePersistence(this._prefs);

  static const String keyPrefix = 'offline_cache:';

  final SharedPreferences _prefs;

  @override
  Future<Map<String, String>> readAll() async {
    final result = <String, String>{};
    for (final key in _prefs.getKeys().where((k) => k.startsWith(keyPrefix))) {
      final value = _prefs.getString(key);
      if (value != null) result[key.substring(keyPrefix.length)] = value;
    }
    return result;
  }

  @override
  Future<void> write(String key, String value) async {
    await _prefs.setString('$keyPrefix$key', value);
  }

  @override
  Future<void> delete(String key) async {
    await _prefs.remove('$keyPrefix$key');
  }
}
