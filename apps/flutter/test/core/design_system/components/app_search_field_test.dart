import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/a11y.dart';

/// Search boxes (owner, 2026-12-13): debounced, with a ✕ that clears.
void main() {
  late List<String> searches;

  setUp(() => searches = []);

  /// The real wait (no SearchDebounce scope), unlike the app's widget tests.
  Future<void> pump(WidgetTester tester, {TextEditingController? controller}) =>
      tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: AppSearchField(
              testId: 'field-test-search',
              label: 'Search',
              controller: controller,
              onChanged: searches.add,
            ),
          ),
        ),
      );

  final field = find.descendant(
    of: find.byKey(const Key('field-test-search')),
    matching: find.byType(EditableText),
  );

  final clear = find.byKey(const Key('field-test-search-clear'));

  testWidgets('searches once typing pauses for 300 ms, with the last text', (
    tester,
  ) async {
    await pump(tester);
    await tester.enterText(field, 'M');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(field, 'Ma');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(field, 'Mar');
    await tester.pump(const Duration(milliseconds: 299));
    expect(searches, isEmpty, reason: 'still typing');
    await tester.pump(const Duration(milliseconds: 1));
    expect(searches, ['Mar']);
    await tester.pump(const Duration(seconds: 1));
    expect(searches, ['Mar'], reason: 'once');
  });

  testWidgets('the keyboard search key searches at once', (tester) async {
    await pump(tester);
    await tester.enterText(field, 'Ann');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    expect(searches, ['Ann']);
    await tester.pump(const Duration(seconds: 1));
    expect(searches, ['Ann'], reason: 'the pending wait was cancelled');
  });

  testWidgets('the ✕ shows only with text, clears it and searches for ""', (
    tester,
  ) async {
    await pump(tester);
    expect(clear, findsNothing);
    await tester.enterText(field, 'Bob');
    await tester.pump();
    expect(clear, findsOneWidget);
    expect(find.bySemanticsLabel('Clear search'), findsOneWidget);

    await tester.tap(clear);
    await tester.pump();
    expect(tester.widget<EditableText>(field).controller.text, isEmpty);
    expect(searches, ['']);
    expect(clear, findsNothing);
    await tester.pump(const Duration(seconds: 1));
    expect(searches, [''], reason: "the typed 'Bob' never searched");
  });

  testWidgets('text set by the screen shows the ✕ too', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await pump(tester, controller: controller);
    controller.text = 'Eva';
    await tester.pump();
    expect(clear, findsOneWidget);
  });

  testWidgets('meets a11y guidelines with the ✕ showing', (tester) async {
    await pump(tester);
    await tester.enterText(field, 'Ann');
    await tester.pump(const Duration(seconds: 1));
    await expectMeetsA11yGuidelines(tester);
  });

  testWidgets('a SearchDebounce of zero searches on every change', (
    tester,
  ) async {
    await tester.pumpWidget(
      SearchDebounce(
        duration: Duration.zero,
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: AppSearchField(
              testId: 'field-test-search',
              label: 'Search',
              onChanged: searches.add,
            ),
          ),
        ),
      ),
    );
    await tester.enterText(field, 'A');
    await tester.enterText(field, 'An');
    expect(searches, ['A', 'An']);
  });
}
