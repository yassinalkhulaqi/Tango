import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/ui/app_states.dart';

void main() {
  testWidgets('SkeletonList renders the requested placeholder rows', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: SkeletonList(count: 3, itemBuilder: _row)),
      ),
    );

    expect(find.byType(ListRowSkeleton), findsNWidgets(3));
    expect(find.byType(SkeletonBlock), findsWidgets);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('CourseCardSkeleton matches the card shape', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: CourseCardSkeleton())),
    );
    expect(find.byType(CourseCardSkeleton), findsOneWidget);
    expect(find.byType(SkeletonBlock), findsWidgets);
  });
}

Widget _row(BuildContext context, int index) => const ListRowSkeleton();
