import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/observability/error_report.dart';
import 'package:tango/core/observability/error_reporting.dart';

void main() {
  group('RingBuffer', () {
    test('keeps only the newest items once full', () {
      final buffer = RingBuffer<int>(3);
      for (var i = 1; i <= 5; i++) {
        buffer.add(i);
      }
      expect(buffer.items, [3, 4, 5]);
      expect(buffer.isFull, isTrue);
      expect(buffer.length, 3);
    });

    test('clears', () {
      final buffer = RingBuffer<int>(2)..add(1);
      buffer.clear();
      expect(buffer.isEmpty, isTrue);
    });
  });

  group('ErrorReportingService', () {
    test('records nothing while disabled (opt-in)', () {
      final service = ErrorReportingService();
      service.record(Exception('boom'), StackTrace.current);
      expect(service.reports, isEmpty);
    });

    test('records redacted reports when enabled', () {
      final service = ErrorReportingService(enabled: true);
      service.record(
        Exception('login failed for learner@codebro.app with Bearer abc.def'),
        StackTrace.current,
        context: 'test',
      );
      expect(service.reports, hasLength(1));
      final report = service.reports.single;
      expect(report.message, contains('[REDACTED_EMAIL]'));
      expect(report.message, isNot(contains('abc.def')));
      expect(report.context, 'test');
      expect(report.stack, isNotNull);
    });

    test('caps the buffer and drops the oldest report', () {
      final service = ErrorReportingService(capacity: 2, enabled: true);
      service.record(Exception('one'), null);
      service.record(Exception('two'), null);
      service.record(Exception('three'), null);
      expect(service.reports.map((report) => report.message), [
        'Exception: two',
        'Exception: three',
      ]);
    });

    test('disabling clears stored reports', () {
      final service = ErrorReportingService(enabled: true);
      service.record(Exception('boom'), null);
      service.setEnabled(false);
      expect(service.reports, isEmpty);
    });

    test('serializes no sensitive fields', () {
      final report = ErrorReport.from(
        Exception('token=abc123 for a@b.co'),
        StackTrace.fromString('at login (Bearer x.y.z)'),
      );
      final json = report.toJson();
      expect(json['message'], isNot(contains('abc123')));
      expect(json['message'], isNot(contains('a@b.co')));
      expect(json['stack'], isNot(contains('x.y.z')));
      expect(json.keys, containsAll(['message', 'severity', 'timestamp']));
    });
  });

  group('installErrorHooks', () {
    testWidgets('captures Flutter errors and restores the handler', (
      tester,
    ) async {
      final service = ErrorReportingService(enabled: true);
      final frameworkHandler = FlutterError.onError;
      // Swap the test framework's failing handler for a sink so the
      // intentionally reported error does not fail this test.
      FlutterError.onError = (_) {};
      final installed = FlutterError.onError;
      final restore = installErrorHooks(service);
      try {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: Exception('widget exploded'),
            stack: StackTrace.current,
          ),
        );
        expect(service.reports, hasLength(1));
        expect(service.reports.single.context, 'flutter');
      } finally {
        restore();
        FlutterError.onError = frameworkHandler;
      }
      expect(installed, isNotNull);
    });
  });
}
