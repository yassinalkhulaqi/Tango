import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/ui/security_tokens.dart';

void main() {
  group('SecurityDigits.normalize', () {
    test('keeps western digits unchanged', () {
      expect(SecurityDigits.normalize('123456'), '123456');
    });

    test('maps Arabic-Indic digits', () {
      expect(SecurityDigits.normalize('١٢٣٤٥٦'), '123456');
    });

    test('maps extended Arabic-Indic digits', () {
      expect(SecurityDigits.normalize('۱۲۳۴۵۶'), '123456');
    });

    test('drops separators and non-digit characters', () {
      expect(SecurityDigits.normalize('12-34 ab٥6'), '123456');
    });

    test('returns empty for empty input', () {
      expect(SecurityDigits.normalize(''), isEmpty);
    });
  });

  group('SecurityDigits.grouped', () {
    test('groups six digits into two chunks', () {
      expect(SecurityDigits.grouped('123456'), '123-456');
    });

    test('normalizes before grouping', () {
      expect(SecurityDigits.grouped('١٢٣٤٥٦'), '123-456');
    });

    test('leaves short codes untouched', () {
      expect(SecurityDigits.grouped('12'), '12');
    });
  });
}
