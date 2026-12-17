import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/app_providers.dart';
import 'error_report.dart';

const String errorReportingPreferenceKey = 'errorReportingEnabled';

/// Opt-in error collection. When disabled (the default) nothing is recorded.
/// Reports stay in a bounded in-memory ring buffer, already redacted; a remote
/// uploader can be attached later without changing the call sites.
class ErrorReportingService extends ChangeNotifier {
  ErrorReportingService({int capacity = 50, bool enabled = false})
    : _buffer = RingBuffer<ErrorReport>(capacity),
      // ignore: prefer_initializing_formals
      _enabled = enabled;

  static const int defaultCapacity = 50;

  final RingBuffer<ErrorReport> _buffer;
  bool _enabled;

  bool get enabled => _enabled;
  List<ErrorReport> get reports => _buffer.items;
  int get capacity => _buffer.capacity;

  void setEnabled(bool value) {
    if (_enabled == value) return;
    _enabled = value;
    if (!value) _buffer.clear();
    notifyListeners();
  }

  void record(
    Object error,
    StackTrace? stackTrace, {
    String? context,
    ErrorSeverity severity = ErrorSeverity.error,
  }) {
    if (!_enabled) return;
    _buffer.add(
      ErrorReport.from(error, stackTrace, context: context, severity: severity),
    );
    notifyListeners();
  }

  void clear() {
    _buffer.clear();
    notifyListeners();
  }
}

final errorReportingProvider = Provider<ErrorReportingService>((ref) {
  final service = ErrorReportingService();
  ref
      .read(preferencesProvider.future)
      .then((store) {
        service.setEnabled(store.getBool(errorReportingPreferenceKey) ?? false);
      })
      .catchError((_) {});
  ref.onDispose(service.dispose);
  return service;
});

/// Installs the global error hooks and returns a function that restores the
/// previous handlers.
VoidCallback installErrorHooks(ErrorReportingService service) {
  final previousFlutterError = FlutterError.onError;
  FlutterError.onError = (details) {
    service.record(
      details.exception,
      details.stack,
      context: 'flutter',
      severity: details.exception is FlutterError
          ? ErrorSeverity.warning
          : ErrorSeverity.error,
    );
    previousFlutterError?.call(details);
  };

  final previousPlatformError = PlatformDispatcher.instance.onError;
  PlatformDispatcher.instance.onError = (error, stack) {
    service.record(
      error,
      stack,
      context: 'platform',
      severity: ErrorSeverity.fatal,
    );
    return previousPlatformError?.call(error, stack) ?? false;
  };

  return () {
    FlutterError.onError = previousFlutterError;
    PlatformDispatcher.instance.onError = previousPlatformError;
  };
}
