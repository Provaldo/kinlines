import 'package:flutter_test/flutter_test.dart';

/// Lets async work that pumpAndSettle doesn't wait for finish (e.g. saving an
/// interaction, which then looks up due follow-ups, BR-REM-04), then settles.
Future<void> settleAsync(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 50)),
  );
  await tester.pumpAndSettle();
}
