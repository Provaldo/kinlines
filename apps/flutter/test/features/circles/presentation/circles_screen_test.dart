import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/features/circles/data/circles_providers.dart';
import 'package:kinlines/features/circles/domain/circle.dart';
import 'package:kinlines/features/circles/presentation/circles_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/a11y.dart';
import '../../../helpers/fake_circles_repository.dart';
import '../../../helpers/pump_app.dart';

void main() {
  late FakeCirclesRepository repo;

  setUp(() => repo = FakeCirclesRepository());

  Future<void> pumpScreen(
    WidgetTester tester, {
    ThemeMode themeMode = ThemeMode.light,
  }) => tester.pumpApp(
    const CirclesScreen(),
    overrides: [circlesRepositoryProvider.overrideWithValue(repo)],
    themeMode: themeMode,
  );

  List<String> visibleNames(WidgetTester tester) => tester
      .widgetList<CircleChip>(find.byType(CircleChip))
      .map((c) => c.label)
      .toList();

  Future<void> openMenu(WidgetTester tester, String circleId) async {
    await tester.tap(find.byKey(Key('circle-menu-$circleId')));
    await tester.pumpAndSettle();
  }

  Future<void> fillEditor(
    WidgetTester tester, {
    String? name,
    CircleColor? color,
  }) async {
    if (name != null) {
      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('field-circle-name')),
          matching: find.byType(EditableText),
        ),
        name,
      );
      await tester.pump();
    }
    if (color != null) {
      await tester.tap(find.byKey(Key('color-${color.name}')));
      await tester.pump();
    }
  }

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('btn-save-circle')));
    await tester.pumpAndSettle();
  }

  testWidgets('AC1 shows the 7 default circles in order with counts', (
    tester,
  ) async {
    repo.addPeople('family', 2);
    await pumpScreen(tester);

    expect(visibleNames(tester), [
      'Close Friends',
      'Friends',
      'Family',
      'Romantic',
      'Flirts',
      'Business',
      'Acquaintances',
    ]);
    expect(find.text('2 people'), findsOneWidget);
    expect(find.text('No people'), findsNWidgets(6));
  });

  testWidgets('AC3 creating a circle adds it last with the chosen color', (
    tester,
  ) async {
    await pumpScreen(tester);
    await tester.tap(find.byKey(const Key('btn-new-circle')));
    await tester.pumpAndSettle();
    await fillEditor(tester, name: '  Dance crew ', color: CircleColor.mint);
    await save(tester);
    await tester.scrollUntilVisible(
      find.text('Dance crew'),
      200,
      scrollable: find.byType(Scrollable).first,
    );

    expect(visibleNames(tester).last, 'Dance crew');
    final chip = tester.widget<CircleChip>(find.byType(CircleChip).last);
    expect(chip.hue, AccentHue.mint);
  });

  testWidgets('AC4 empty and duplicate names cannot be saved', (tester) async {
    await pumpScreen(tester);
    await tester.tap(find.byKey(const Key('btn-new-circle')));
    await tester.pumpAndSettle();

    AppButton saveButton() => tester.widget<AppButton>(
      find.ancestor(
        of: find.byKey(const Key('btn-save-circle')),
        matching: find.byType(AppButton),
      ),
    );

    expect(saveButton().onPressed, isNull, reason: 'empty name');

    await fillEditor(tester, name: '   ');
    expect(saveButton().onPressed, isNull, reason: 'only spaces');

    await fillEditor(tester, name: ' friends ');
    expect(saveButton().onPressed, isNull, reason: 'duplicate');
    expect(find.text('A circle with this name already exists'), findsOneWidget);

    await fillEditor(tester, name: 'Dance');
    expect(saveButton().onPressed, isNotNull);
  });

  testWidgets('AC5 renaming a default circle shows the new name', (
    tester,
  ) async {
    await pumpScreen(tester);
    await openMenu(tester, 'family');
    await tester.tap(find.text('Rename'));
    await tester.pumpAndSettle();
    await fillEditor(tester, name: 'Οικογένεια');
    await save(tester);

    expect(visibleNames(tester)[2], 'Οικογένεια');
    expect(repo.active[2].name, 'Οικογένεια');
  });

  testWidgets('AC6 changing the color updates the chip', (tester) async {
    await pumpScreen(tester);
    await openMenu(tester, 'business');
    await tester.tap(find.text('Change color'));
    await tester.pumpAndSettle();
    await fillEditor(tester, color: CircleColor.teal);
    await save(tester);

    final chip = tester.widget<CircleChip>(
      find.descendant(
        of: find.byKey(const Key('circle-business')),
        matching: find.byType(CircleChip),
      ),
    );
    expect(chip.hue, AccentHue.teal);
  });

  testWidgets('AC7 moving a circle (accessible alternative to dragging) '
      'saves the new order', (tester) async {
    await pumpScreen(tester);
    await openMenu(tester, 'close_friends');
    await tester.tap(find.text('Move down'));
    await tester.pumpAndSettle();

    expect(visibleNames(tester).take(2), ['Friends', 'Close Friends']);
    expect(repo.active.take(2).map((c) => c.id), ['friends', 'close_friends']);
  });

  testWidgets('AC8 deleting an empty circle can be undone', (tester) async {
    await pumpScreen(tester);
    await openMenu(tester, 'romantic');
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(visibleNames(tester), isNot(contains('Romantic')));
    expect(find.text('“Romantic” deleted'), findsOneWidget);

    await tester.tap(find.byKey(const Key('btn-undo')));
    await tester.pumpAndSettle();
    expect(visibleNames(tester)[3], 'Romantic');
  });

  testWidgets('AC9 deleting a circle with people moves them to the chosen '
      'circle, and undo moves them back', (tester) async {
    repo.addPeople('family', 3);
    await pumpScreen(tester);
    await openMenu(tester, 'family');
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Delete “Family”?'), findsOneWidget);
    expect(find.text('Move its 3 people to:'), findsOneWidget);
    await tester.tap(find.byKey(const Key('move-target-business')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('btn-delete-circle')));
    await tester.pumpAndSettle();

    expect(visibleNames(tester), isNot(contains('Family')));
    expect(repo.people.values.where((c) => c == 'business'), hasLength(3));

    await tester.tap(find.byKey(const Key('btn-undo')));
    await tester.pumpAndSettle();
    expect(repo.people.values.where((c) => c == 'family'), hasLength(3));
  });

  testWidgets('AC10 the last circle cannot be deleted', (tester) async {
    repo = FakeCirclesRepository(seedDefaults: false);
    await repo.create(name: 'Only', color: CircleColor.sky);
    await pumpScreen(tester);
    await openMenu(tester, repo.active.single.id);

    final delete = tester.widget<PopupMenuItem<Object?>>(
      find.ancestor(
        of: find.text('Delete'),
        matching: find.byWidgetPredicate((w) => w is PopupMenuItem),
      ),
    );
    expect(delete.enabled, isFalse);
    expect(find.text('You need at least one circle'), findsOneWidget);
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('AC11 screen and editor meet a11y guidelines (${mode.name})', (
      tester,
    ) async {
      await pumpScreen(tester, themeMode: mode);
      await expectMeetsA11yGuidelines(tester);

      await tester.tap(find.byKey(const Key('btn-new-circle')));
      await tester.pumpAndSettle();
      await expectMeetsA11yGuidelines(tester);
    });
  }

  testWidgets('AC11 color swatches are named for screen readers', (
    tester,
  ) async {
    await pumpScreen(tester);
    await tester.tap(find.byKey(const Key('btn-new-circle')));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Mint'), findsOneWidget);
    expect(find.bySemanticsLabel('Sky blue'), findsOneWidget);
  });

  testWidgets('AC11 works at 200% text without overflow', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpScreen(tester);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const Key('btn-new-circle')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
