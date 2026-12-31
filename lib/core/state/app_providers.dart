import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../localization/app_locale.dart';
import '../localization/locale_controller.dart';

enum AuthStatus { unknown, authenticated, anonymous }

class AuthSession {
  const AuthSession({
    this.accessToken,
    this.refreshToken,
    this.userId,
    this.status = AuthStatus.unknown,
  });

  final String? accessToken;
  final String? refreshToken;
  final String? userId;
  final AuthStatus status;

  bool get isAuthenticated =>
      status == AuthStatus.authenticated &&
      accessToken != null &&
      accessToken!.isNotEmpty;

  static AuthStatus resolveStatus(AuthStatus current, String? accessToken) {
    if (accessToken != null && accessToken.isNotEmpty) {
      return AuthStatus.authenticated;
    }
    return current == AuthStatus.unknown
        ? AuthStatus.unknown
        : AuthStatus.anonymous;
  }

  AuthSession copyWith({
    String? accessToken,
    String? refreshToken,
    String? userId,
    AuthStatus? status,
    bool clear = false,
  }) {
    if (clear) return const AuthSession(status: AuthStatus.anonymous);
    final nextAccessToken = accessToken ?? this.accessToken;
    return AuthSession(
      accessToken: nextAccessToken,
      refreshToken: refreshToken ?? this.refreshToken,
      userId: userId ?? this.userId,
      status: status ?? resolveStatus(this.status, nextAccessToken),
    );
  }
}

typedef SessionRevoker =
    Future<void> Function(String accessToken, String? refreshToken);

final secureStorageProvider = Provider<FlutterSecureStorage>((ref) {
  // flutter_secure_storage 11 already uses AES-GCM with RSA-OAEP key wrapping
  // on Android; the old encryptedSharedPreferences flag no longer exists.
  return const FlutterSecureStorage();
});

/// Narrow storage contract so session lifecycle is testable without the
/// platform channel. Implemented by [SecureSessionStore] in the app.
abstract interface class SessionStore {
  Future<Map<String, String>> readAll();
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class SecureSessionStore implements SessionStore {
  const SecureSessionStore(this._storage);

  final FlutterSecureStorage _storage;

  @override
  Future<Map<String, String>> readAll() => _storage.readAll();

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

/// Web session store. `flutter_secure_storage` has no native keychain on the
/// web and its web implementation is not registered in every build, which
/// left the app without a usable session store (B-01). Browsers already
/// sandbox origin storage, so on web we persist tokens in SharedPreferences
/// (localStorage). Mobile/desktop keep the encrypted secure storage.
class WebSessionStore implements SessionStore {
  WebSessionStore({SharedPreferences? prefs}) : _prefsOverride = prefs;

  static const String _prefix = 'codebro.session.';
  final SharedPreferences? _prefsOverride;

  Future<SharedPreferences> get _prefs async =>
      _prefsOverride ?? SharedPreferences.getInstance();

  @override
  Future<Map<String, String>> readAll() async {
    final prefs = await _prefs;
    final result = <String, String>{};
    for (final key in prefs.getKeys()) {
      if (!key.startsWith(_prefix)) continue;
      final value = prefs.getString(key);
      if (value != null) result[key.substring(_prefix.length)] = value;
    }
    return result;
  }

  @override
  Future<void> write(String key, String value) async {
    final prefs = await _prefs;
    await prefs.setString('$_prefix$key', value);
  }

  @override
  Future<void> delete(String key) async {
    final prefs = await _prefs;
    await prefs.remove('$_prefix$key');
  }
}

final sessionStoreProvider = Provider<SessionStore>((ref) {
  if (kIsWeb) return WebSessionStore();
  return SecureSessionStore(ref.watch(secureStorageProvider));
});

final sessionProvider = StateNotifierProvider<SessionNotifier, AuthSession>((
  ref,
) {
  final notifier = SessionNotifier(ref.watch(sessionStoreProvider));
  unawaited(notifier.restore());
  return notifier;
});

class SessionNotifier extends StateNotifier<AuthSession> {
  SessionNotifier(this._storage, {this._revoker})
    : super(const AuthSession(status: AuthStatus.unknown));

  static const String accessTokenKey = 'accessToken';
  static const String refreshTokenKey = 'refreshToken';
  static const String userIdKey = 'userId';

  final SessionStore _storage;
  SessionRevoker? _revoker;
  Future<void>? _restoreFuture;
  bool _isRestoring = false;

  bool get isRestoring => _isRestoring;

  void setRevoker(SessionRevoker revoker) => _revoker = revoker;

  Future<void> restore() {
    final pending = _restoreFuture;
    if (pending != null) return pending;
    _isRestoring = true;
    final tracked = _readStoredSession().whenComplete(() {
      _isRestoring = false;
      _restoreFuture = null;
    });
    _restoreFuture = tracked;
    return tracked;
  }

  Future<void> _readStoredSession() async {
    try {
      final values = await _storage.readAll();
      final access = values[accessTokenKey];
      if (access != null && access.isNotEmpty) {
        state = AuthSession(
          accessToken: access,
          refreshToken: values[refreshTokenKey],
          userId: values[userIdKey],
          status: AuthStatus.authenticated,
        );
      } else {
        state = const AuthSession(status: AuthStatus.anonymous);
      }
    } catch (_) {
      state = const AuthSession(status: AuthStatus.anonymous);
    }
  }

  Future<void> updateTokens({
    required String accessToken,
    String? refreshToken,
    String? userId,
    bool persist = true,
  }) async {
    state = state.copyWith(
      accessToken: accessToken,
      refreshToken: refreshToken,
      userId: userId,
      status: AuthStatus.authenticated,
    );
    // "Remember me" off keeps the session in memory only: it works until the
    // app closes and nothing is written to secure storage.
    if (!persist) return;
    await _storage.write(accessTokenKey, accessToken);
    if (refreshToken != null) {
      await _storage.write(refreshTokenKey, refreshToken);
    }
    if (userId != null) {
      await _storage.write(userIdKey, userId);
    }
  }

  Future<void> signIn({
    required String accessToken,
    required String refreshToken,
    String? userId,
    bool persist = true,
  }) => updateTokens(
    accessToken: accessToken,
    refreshToken: refreshToken,
    userId: userId,
    persist: persist,
  );

  Future<void> signOut() async {
    final token = state.accessToken;
    final refreshToken = state.refreshToken;
    final revoker = _revoker;
    await _clearStorage();
    if (revoker != null && token != null && token.isNotEmpty) {
      try {
        await revoker(token, refreshToken);
      } catch (_) {
        // The local session is already gone; a failed server revocation must
        // never block sign-out (the refresh token expires server-side).
      }
    }
  }

  /// Drops the local session without contacting the server. Used when the
  /// refresh token is rejected: the family is already revoked server-side.
  Future<void> expire() => _clearStorage();

  Future<void> _clearStorage() async {
    state = const AuthSession(status: AuthStatus.anonymous);
    try {
      await Future.wait([
        _storage.delete(accessTokenKey),
        _storage.delete(refreshTokenKey),
        _storage.delete(userIdKey),
      ]);
    } catch (_) {
      state = const AuthSession(status: AuthStatus.anonymous);
    }
  }
}

final sessionRestoredProvider = FutureProvider<void>((ref) async {
  await ref.read(sessionProvider.notifier).restore();
});

final preferencesProvider = FutureProvider<SharedPreferences>((ref) async {
  return SharedPreferences.getInstance();
});

final localeControllerProvider = ChangeNotifierProvider<LocaleController>((
  ref,
) {
  final controller = LocaleController(AppLocale.en);
  final prefs = ref.read(preferencesProvider.future);
  prefs.then((store) {
    final saved = store.getString(localePreferenceKey);
    if (saved != null) controller.setLocale(AppLocale.fromCode(saved));
  });

  void persist() {
    prefs.then(
      (store) => store.setString(localePreferenceKey, controller.code),
    );
  }

  controller.addListener(persist);
  ref.onDispose(() => controller.removeListener(persist));
  return controller;
});

const String localePreferenceKey = 'locale';
