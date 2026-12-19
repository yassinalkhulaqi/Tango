import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/localization/app_localizations.dart';
import 'package:tango/features/admin/data/admin_repository.dart';
import 'package:tango/features/admin/domain/admin_models.dart';
import 'package:tango/features/admin/presentation/pages/admin_page.dart';

class _FakeAdminRepository implements AdminRepository {
  _FakeAdminRepository({
    List<AdminReport>? reports,
    List<AdminUserRow>? users,
    List<AdminAuditEntry>? audit,
  }) : reportRows = [...?reports],
       userRows = [...?users],
       auditRows = [...?audit];

  List<AdminReport> reportRows;
  List<AdminUserRow> userRows;
  List<AdminAuditEntry> auditRows;
  final List<String> calls = <String>[];

  @override
  Future<List<AdminReport>> reports({String? status}) async {
    calls.add('reports:$status');
    return List.of(reportRows);
  }

  @override
  Future<void> resolveReport(
    String id, {
    required bool dismiss,
    String? resolution,
  }) async {
    calls.add('resolve:$id:${dismiss ? 'dismiss' : 'resolve'}');
    reportRows = reportRows.where((report) => report.id != id).toList();
  }

  @override
  Future<List<AdminUserRow>> users({String? status}) async {
    calls.add('users:$status');
    return List.of(userRows);
  }

  @override
  Future<void> suspendUser(
    String id, {
    required String reason,
    int? durationHours,
  }) async {
    calls.add('suspend:$id:$reason:${durationHours ?? '-'}');
  }

  @override
  Future<void> unsuspendUser(String id) async {
    calls.add('unsuspend:$id');
  }

  @override
  Future<List<AdminAuditEntry>> auditLogs({int limit = 20}) async {
    calls.add('audit');
    return List.of(auditRows);
  }
}

Widget _harness(_FakeAdminRepository repository) {
  return ProviderScope(
    overrides: [adminRepositoryProvider.overrideWithValue(repository)],
    child: const MaterialApp(
      localizationsDelegates: AppLocalizations.delegates,
      supportedLocales: [Locale('en')],
      home: AdminPage(),
    ),
  );
}

AdminReport _report(String id) => AdminReport(
  id: id,
  targetType: 'POST',
  targetId: 'p1',
  reason: 'SPAM',
  status: 'OPEN',
  details: 'Reported post $id',
  reporterName: 'Alice',
);

void main() {
  testWidgets('lists open reports and resolves one', (tester) async {
    final repository = _FakeAdminRepository(
      reports: [_report('r1'), _report('r2')],
    );
    await tester.pumpWidget(_harness(repository));
    await tester.pumpAndSettle();

    expect(repository.calls.first, 'reports:OPEN');
    expect(find.text('Reported post r1'), findsOneWidget);
    expect(find.text('Reported post r2'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Resolve').first);
    await tester.pumpAndSettle();

    expect(repository.calls, contains('resolve:r1:resolve'));
    expect(find.text('Reported post r1'), findsNothing);
    expect(find.text('Reported post r2'), findsOneWidget);
  });

  testWidgets('dismissing a report removes it from the queue', (tester) async {
    final repository = _FakeAdminRepository(reports: [_report('r1')]);
    await tester.pumpWidget(_harness(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(TextButton, 'Dismiss'));
    await tester.pumpAndSettle();

    expect(repository.calls, contains('resolve:r1:dismiss'));
    expect(find.text('No reports in this queue'), findsOneWidget);
  });

  testWidgets('users tab shows accounts and filters suspended ones', (
    tester,
  ) async {
    final repository = _FakeAdminRepository(
      users: [
        AdminUserRow(
          id: 'u1',
          email: 'a@b.co',
          displayName: 'Alice',
          role: 'USER',
          suspendedAt: DateTime.utc(2026, 12, 19),
          suspensionReason: 'spam',
        ),
      ],
    );
    await tester.pumpWidget(_harness(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Users'));
    await tester.pumpAndSettle();

    expect(repository.calls, contains('users:all'));
    expect(find.text('Alice'), findsOneWidget);
    expect(find.text('a@b.co'), findsOneWidget);
    expect(find.text('spam'), findsOneWidget);

    await tester.tap(find.text('Suspended'));
    await tester.pumpAndSettle();
    expect(repository.calls, contains('users:suspended'));
  });

  testWidgets('audit tab renders entries', (tester) async {
    final repository = _FakeAdminRepository(
      audit: [
        AdminAuditEntry(
          id: 'a1',
          action: 'admin.user_suspended',
          targetType: 'user',
          targetId: 'u1',
          createdAt: DateTime.utc(2026, 12, 19),
        ),
      ],
    );
    await tester.pumpWidget(_harness(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Audit log'));
    await tester.pumpAndSettle();

    expect(find.text('admin.user_suspended'), findsOneWidget);
    expect(find.text('user · u1'), findsOneWidget);
  });
}
