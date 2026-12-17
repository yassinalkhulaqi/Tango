import 'dart:collection';

import 'redaction.dart';

/// Fixed-capacity buffer that drops the oldest item first.
class RingBuffer<T> {
  RingBuffer(this.capacity) : assert(capacity > 0);

  final int capacity;
  final ListQueue<T> _items = ListQueue<T>();

  int get length => _items.length;
  bool get isEmpty => _items.isEmpty;
  bool get isFull => _items.length >= capacity;

  void add(T item) {
    if (_items.length >= capacity) _items.removeFirst();
    _items.addLast(item);
  }

  List<T> get items => List<T>.unmodifiable(_items);

  void clear() => _items.clear();
}

enum ErrorSeverity { warning, error, fatal }

class ErrorReport {
  const ErrorReport({
    required this.message,
    required this.timestamp,
    this.stack,
    this.context,
    this.severity = ErrorSeverity.error,
  });

  final String message;
  final String? stack;
  final String? context;
  final DateTime timestamp;
  final ErrorSeverity severity;

  /// Builds an already-redacted report: nothing sensitive is ever stored.
  factory ErrorReport.from(
    Object error,
    StackTrace? stackTrace, {
    String? context,
    ErrorSeverity severity = ErrorSeverity.error,
    DateTime? now,
  }) {
    return ErrorReport(
      message: redactText(error.toString()),
      stack: stackTrace == null ? null : redactText(stackTrace.toString()),
      context: context,
      severity: severity,
      timestamp: now ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    'message': message,
    if (stack != null) 'stack': stack,
    if (context != null) 'context': context,
    'severity': severity.name,
    'timestamp': timestamp.toUtc().toIso8601String(),
  };
}
