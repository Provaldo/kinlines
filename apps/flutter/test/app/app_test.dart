import 'package:circles/app/app.dart';
import 'package:circles/app/flavor.dart';
import 'package:circles/features/reach_out/presentation/reach_out_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('App boots into the home screen', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [flavorProvider.overrideWithValue(Flavor.dev)],
        child: const App(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(ReachOutScreen.placeholderKey), findsOneWidget);
  });
}
