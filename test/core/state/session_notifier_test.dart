import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/state/app_providers.dart';

class InMemorySessionStore implements SessionStore {
  InMemorySessionStore([Map<String, String>? initial]) : values = {...?initial};

  final Map<String, String> values;
  bool failReads = false;
  bool failDeletes = false;

  @override
  Future<Map<String, String>> readAll() async {
    if (failReads) throw Exception('storage unavailable');
    return Map<String, String>.unmodifiable(values);
  }

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    if (failDeletes) throw Exception('storage unavailable');
    values.remove(key);
  }
}

void main() {
  group('SessionNotifier', () {
    test('restores a stored session', () async {
      final store = InMemorySessionStore({
        SessionNotifier.accessTokenKey: 'a1',
        SessionNotifier.refreshTokenKey: 'r1',
        SessionNotifier.userIdKey: 'u1',
      });
      final notifier = SessionNotifier(store);

      await notifier.restore();

      expect(notifier.state.status, AuthStatus.authenticated);
      expect(notifier.state.accessToken, 'a1');
      expect(notifier.state.refreshToken, 'r1');
      expect(notifier.state.userId, 'u1');
    });

    test('starts anonymous when nothing is stored', () async {
      final notifier = SessionNotifier(InMemorySessionStore());
      await notifier.restore();
      expect(notifier.state.status, AuthStatus.anonymous);
    });

    test('falls back to anonymous when storage throws', () async {
      final store = InMemorySessionStore()..failReads = true;
      final notifier = SessionNotifier(store);
      await notifier.restore();
      expect(notifier.state.status, AuthStatus.anonymous);
    });

    test('persists tokens on update', () async {
      final store = InMemorySessionStore();
      final notifier = SessionNotifier(store);

      await notifier.updateTokens(
        accessToken: 'a2',
        refreshToken: 'r2',
        userId: 'u2',
      );

      expect(notifier.state.isAuthenticated, isTrue);
      expect(store.values, {
        SessionNotifier.accessTokenKey: 'a2',
        SessionNotifier.refreshTokenKey: 'r2',
        SessionNotifier.userIdKey: 'u2',
      });
    });

    test('signOut clears storage and revokes the refresh token', () async {
      final store = InMemorySessionStore({
        SessionNotifier.accessTokenKey: 'a1',
        SessionNotifier.refreshTokenKey: 'r1',
      });
      final notifier = SessionNotifier(store);
      await notifier.restore();
      String? revokedAccess;
      String? revokedRefresh;
      notifier.setRevoker((access, refresh) async {
        revokedAccess = access;
        revokedRefresh = refresh;
      });

      await notifier.signOut();

      expect(notifier.state.status, AuthStatus.anonymous);
      expect(store.values, isEmpty);
      expect(revokedAccess, 'a1');
      expect(revokedRefresh, 'r1');
    });

    test('signOut never fails because the server revocation failed', () async {
      final store = InMemorySessionStore({
        SessionNotifier.accessTokenKey: 'a1',
      });
      final notifier = SessionNotifier(store);
      await notifier.restore();
      notifier.setRevoker((_, _) async => throw Exception('offline'));

      await expectLater(notifier.signOut(), completes);
      expect(notifier.state.status, AuthStatus.anonymous);
      expect(store.values, isEmpty);
    });

    test('expire clears locally without calling the revoker', () async {
      final store = InMemorySessionStore({
        SessionNotifier.accessTokenKey: 'a1',
        SessionNotifier.refreshTokenKey: 'r1',
      });
      final notifier = SessionNotifier(store);
      await notifier.restore();
      var revoked = false;
      notifier.setRevoker((_, _) async => revoked = true);

      await notifier.expire();

      expect(revoked, isFalse);
      expect(notifier.state.status, AuthStatus.anonymous);
      expect(store.values, isEmpty);
    });

    test('expire still clears state when storage deletion fails', () async {
      final store = InMemorySessionStore({SessionNotifier.accessTokenKey: 'a1'})
        ..failDeletes = true;
      final notifier = SessionNotifier(store);
      await notifier.restore();

      await notifier.expire();

      expect(notifier.state.status, AuthStatus.anonymous);
      expect(notifier.state.accessToken, isNull);
    });
  });
}
