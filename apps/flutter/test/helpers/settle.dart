import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Lets async work that pumpAndSettle doesn't wait for finish (e.g. saving an
/// interaction, which then looks up due follow-ups, BR-REM-04), then settles.
Future<void> settleAsync(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 50)),
  );
  await tester.pumpAndSettle();
}

/// Taps the app bar's back button. Replaces `tester.pageBack()`, which finds
/// it by its semantics tooltip: the app's tooltips are visual only
/// (ISSUE-015).
Future<void> pageBack(WidgetTester tester) async {
  final back = find.byType(BackButton);
  expect(back, findsOneWidget, reason: 'One back button expected on screen');
  await tester.tap(back);
}
