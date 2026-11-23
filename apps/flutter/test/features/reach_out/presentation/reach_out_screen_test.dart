import 'package:circles/features/reach_out/presentation/reach_out_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

void main() {
  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('shows the placeholder in $mode', (tester) async {
      await tester.pumpApp(const ReachOutScreen(), themeMode: mode);

      expect(find.text('Circles'), findsOneWidget);
      expect(find.byKey(ReachOutScreen.placeholderKey), findsOneWidget);
    });
  }
}
