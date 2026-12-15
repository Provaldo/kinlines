import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/a11y.dart';
import '../../../helpers/pump_app.dart';

/// "Discard changes?" (owner, 2026-12-13): the two buttons side by side,
/// even with the long Greek label on a small phone and at 200% text.
void main() {
  Future<void> open(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
  }) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpApp(
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => askDiscardChanges(context),
              child: const Text('open'),
            ),
          ),
        ),
      ),
      locale: locale,
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Rect rectOf(WidgetTester tester, String key) =>
      tester.getRect(find.byKey(Key(key)));

  for (final locale in const [Locale('en'), Locale('el')]) {
    testWidgets('side by side in ${locale.languageCode}', (tester) async {
      await open(tester, locale: locale);
      final keep = rectOf(tester, 'btn-keep-editing');
      final discard = rectOf(tester, 'btn-discard');
      expect(keep.center.dy, discard.center.dy);
      expect(keep.right, lessThan(discard.left));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('200% Greek text: still one row, nothing overflows', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await open(tester, locale: const Locale('el'));
    final keep = rectOf(tester, 'btn-keep-editing');
    final discard = rectOf(tester, 'btn-discard');
    expect(keep.right, lessThan(discard.left));
    expect(tester.takeException(), isNull);
    await expectMeetsA11yGuidelines(tester);
  });

  testWidgets('Keep editing returns false, Discard true', (tester) async {
    for (final (key, expected) in [
      ('btn-keep-editing', false),
      ('btn-discard', true),
    ]) {
      bool? result;
      await tester.pumpApp(
        Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () async =>
                    result = await askDiscardChanges(context),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
      expect(result, expected);
    }
  });
}
