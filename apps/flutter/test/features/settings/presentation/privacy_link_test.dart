import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/router/route_names.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/a11y.dart';
import '../../../helpers/fake_launcher.dart';
import '../../../helpers/fake_settings_repository.dart';
import '../../../helpers/pump_circles_app.dart';
import '../../../helpers/settle.dart';

/// M9: Settings → Privacy policy opens the published page in the browser.
void main() {
  Future<void> openPolicy(WidgetTester tester) async {
    final row = find.byKey(const Key('settings-privacy'));
    await tester.scrollUntilVisible(
      row,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(row);
    await tester.pumpAndSettle();
    await settleAsync(tester);
  }

  testWidgets('opens the English page', (tester) async {
    usePhoneViewport(tester);
    final launcher = FakeLauncher();
    await pumpCirclesApp(
      tester,
      launcher: launcher,
      initialLocation: RoutePaths.settings,
    );
    await settleAsync(tester);
    await openPolicy(tester);
    expect(launcher.opened.map((u) => u.toString()), [
      'https://provaldo.github.io/kinlines/privacy/',
    ]);
  });

  testWidgets('in Greek, the Greek page', (tester) async {
    usePhoneViewport(tester);
    final launcher = FakeLauncher();
    await pumpCirclesApp(
      tester,
      launcher: launcher,
      settings: FakeSettingsRepository()..language = 'el',
      initialLocation: RoutePaths.settings,
    );
    await settleAsync(tester);
    await openPolicy(tester);
    expect(
      launcher.opened.single.toString(),
      endsWith('/kinlines/el/privacy/'),
    );
  });

  testWidgets('no browser: says where the policy is', (tester) async {
    usePhoneViewport(tester);
    await pumpCirclesApp(
      tester,
      launcher: FakeLauncher(opens: false),
      initialLocation: RoutePaths.settings,
    );
    await settleAsync(tester);
    await openPolicy(tester);
    expect(
      find.textContaining('https://provaldo.github.io/kinlines/privacy/'),
      findsOneWidget,
    );
  });
}
