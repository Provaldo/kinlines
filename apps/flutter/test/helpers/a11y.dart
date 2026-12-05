import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Accessibility checks every component and screen test runs (ADR-0013).
Future<void> expectMeetsA11yGuidelines(WidgetTester tester) async {
  final handle = tester.ensureSemantics();
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(textContrastGuideline));
  await expectLater(tester, meetsGuideline(noSpokenTooltipsGuideline));
  handle.dispose();
}

/// ISSUE-015: Android reads a tooltip in the phone's language, whatever the
/// app's language is. App tooltips are visual only; a button's spoken name
/// comes from its label (an icon's `semanticLabel`). Flutter's own date and
/// time pickers are the exception (`keepTooltipSemantics`).
final AccessibilityGuideline noSpokenTooltipsGuideline =
    _NoSpokenTooltipsGuideline();

class _NoSpokenTooltipsGuideline extends AccessibilityGuideline {
  @override
  String get description => 'Tooltips are visual only (ISSUE-015)';

  @override
  FutureOr<Evaluation> evaluate(WidgetTester tester) {
    var result = const Evaluation.pass();
    for (final view in tester.binding.renderViews) {
      final root = view.owner?.semanticsOwner?.rootSemanticsNode;
      if (root == null) continue;
      bool visit(SemanticsNode node) {
        final tooltip = node.getSemanticsData().tooltip;
        if (tooltip.isNotEmpty) {
          result += Evaluation.fail(
            '$node: has the spoken tooltip "$tooltip"; give the icon a '
            'semanticLabel instead.\n',
          );
        }
        node.visitChildren(visit);
        return true;
      }

      visit(root);
    }
    return result;
  }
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
