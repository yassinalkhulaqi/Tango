import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/network/media_url.dart';

void main() {
  group('absoluteMediaUrl', () {
    const base = 'http://localhost:3000/api/v1';

    test('joins a server-relative path onto the API origin', () {
      expect(
        absoluteMediaUrl(base, '/api/v1/media/avatars/u1-a.png'),
        'http://localhost:3000/api/v1/media/avatars/u1-a.png',
      );
    });

    test('keeps absolute URLs unchanged', () {
      expect(
        absoluteMediaUrl(base, 'https://cdn.example.com/a.png'),
        'https://cdn.example.com/a.png',
      );
    });

    test('keeps empty and missing values', () {
      expect(absoluteMediaUrl(base, null), isNull);
      expect(absoluteMediaUrl(base, ''), '');
    });

    test('returns the input when the base URL is unusable', () {
      expect(absoluteMediaUrl('not a url', '/media/a.png'), '/media/a.png');
    });
  });
}
