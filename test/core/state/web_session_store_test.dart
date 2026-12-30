import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tango/core/state/app_providers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('writes and reads session keys with the prefix stripped', () async {
    final store = WebSessionStore();
    await store.write(SessionNotifier.accessTokenKey, 'access-123');
    await store.write(SessionNotifier.refreshTokenKey, 'refresh-456');

    final all = await store.readAll();
    expect(all[SessionNotifier.accessTokenKey], 'access-123');
    expect(all[SessionNotifier.refreshTokenKey], 'refresh-456');
  });

  test('delete removes only the requested key', () async {
    final store = WebSessionStore();
    await store.write(SessionNotifier.accessTokenKey, 'a');
    await store.write(SessionNotifier.userIdKey, 'u1');
    await store.delete(SessionNotifier.accessTokenKey);

    final all = await store.readAll();
    expect(all.containsKey(SessionNotifier.accessTokenKey), isFalse);
    expect(all[SessionNotifier.userIdKey], 'u1');
  });

  test('ignores unrelated preferences keys', () async {
    SharedPreferences.setMockInitialValues({
      'unrelated.key': 'x',
      'codebro.session.accessToken': 'token',
    });
    final store = WebSessionStore();
    final all = await store.readAll();
    expect(all, {SessionNotifier.accessTokenKey: 'token'});
  });
}
