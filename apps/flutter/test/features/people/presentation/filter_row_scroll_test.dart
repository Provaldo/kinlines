import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/a11y.dart';
import '../../../helpers/pump_circles_app.dart';

/// Bug (owner, 2026-11-23): on the emulator the circle chips couldn't be
/// scrolled with a mouse drag. Touch, mouse and trackpad must all scroll.
void main() {
  for (final kind in [
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.trackpad,
  ]) {
    testWidgets('the circle filter row scrolls with ${kind.name} drag', (
      tester,
    ) async {
      usePhoneViewport(tester);
      await pumpCirclesApp(tester);
      final row = find.byKey(const Key('filter-all'));
      final before = tester.getTopLeft(row).dx;
      await tester.drag(row, const Offset(-300, 0), kind: kind);
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(row).dx, lessThan(before - 100));
    });
  }
}
