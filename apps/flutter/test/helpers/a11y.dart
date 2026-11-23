import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Accessibility checks every component and screen test runs (ADR-0013).
Future<void> expectMeetsA11yGuidelines(WidgetTester tester) async {
  final handle = tester.ensureSemantics();
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(textContrastGuideline));
  handle.dispose();
}

/// Use a real phone viewport (Pixel 8, 412×915 dp) instead of the default
/// 800×600 test window. The contrast check samples pixels, so text that only
/// sits under the bottom navigation in a short landscape window would be
/// measured against the bar instead of its own background.
void usePhoneViewport(WidgetTester tester) {
  tester.view
    ..physicalSize = const Size(412 * 3, 915 * 3)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}
