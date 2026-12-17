import 'package:flutter_test/flutter_test.dart';
import 'package:tango/app/deep_links.dart';
import 'package:tango/app/router.dart';
import 'package:tango/core/state/app_providers.dart';

void main() {
  group('DeepLinkParser', () {
    test('maps custom-scheme links', () {
      expect(
        DeepLinkParser.fromString('tangocodebro://courses/course-1'),
        '/courses/course-1',
      );
      expect(DeepLinkParser.fromString('tangocodebro://profile'), '/profile');
      expect(
        DeepLinkParser.fromString('tangocodebro://lesson/flutter-basics'),
        '/lesson/flutter-basics',
      );
    });

    test('maps universal links from the known hosts', () {
      expect(
        DeepLinkParser.fromString('https://codebro.app/leaderboard'),
        '/leaderboard',
      );
      expect(
        DeepLinkParser.fromString('https://app.codebro.app/courses/abc'),
        '/courses/abc',
      );
    });

    test('rejects unknown hosts, schemes and sections', () {
      expect(
        DeepLinkParser.fromString('https://evil.example/courses/abc'),
        isNull,
      );
      expect(DeepLinkParser.fromString('https://codebro.app/nope'), isNull);
      expect(DeepLinkParser.fromString('mailto:a@b.co'), isNull);
      expect(DeepLinkParser.fromString(''), isNull);
    });

    test('drops extra segments and encodes the identifier', () {
      expect(
        DeepLinkParser.fromString('tangocodebro://courses/a/b/c'),
        '/courses/a',
      );
      expect(
        DeepLinkParser.fromString('tangocodebro://courses/a%20b'),
        '/courses/a%20b',
      );
    });

    test('keeps plain in-app paths untouched', () {
      expect(DeepLinkParser.normalize(Uri.parse('/courses/abc')), isNull);
    });
  });

  group('cold-start deep links and the auth guard', () {
    String? redirectFor(String link, AuthStatus status) {
      final uri = Uri.parse(link);
      final normalized = DeepLinkParser.normalize(uri) ?? uri.path;
      return AuthRedirect.resolve(
        status: status,
        location: normalized,
        from: uri.queryParameters['from'],
      );
    }

    test('anonymous users are sent to login and returned afterwards', () {
      expect(
        redirectFor('tangocodebro://courses/abc', AuthStatus.anonymous),
        '/login?from=%2Fcourses%2Fabc',
      );
    });

    test('authenticated users land on the deep-linked page', () {
      expect(
        redirectFor('tangocodebro://courses/abc', AuthStatus.authenticated),
        isNull,
      );
    });

    test('a malicious from parameter cannot escape the app', () {
      expect(AuthRedirect.safeReturnPath('https://evil.example'), isNull);
      expect(AuthRedirect.safeReturnPath('//evil.example'), isNull);
      expect(AuthRedirect.safeReturnPath('/courses/abc'), '/courses/abc');
    });
  });
}
