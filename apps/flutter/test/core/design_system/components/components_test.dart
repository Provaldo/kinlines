import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/a11y.dart';
import '../../../helpers/pump_app.dart';

Widget _column(List<Widget> children) => Padding(
  padding: const EdgeInsets.all(AppSpacing.lg),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final c in children) ...[c, const SizedBox(height: AppSpacing.sm)],
    ],
  ),
);

void main() {
  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    group('${mode.name} theme', () {
      testWidgets('AppButton variants meet a11y guidelines', (tester) async {
        await tester.pumpApp(
          Scaffold(
            body: _column([
              for (final v in AppButtonVariant.values)
                AppButton(
                  testId: 'btn-${v.name}',
                  label: 'Save',
                  variant: v,
                  onPressed: () {},
                ),
            ]),
          ),
          themeMode: mode,
        );
        await expectMeetsA11yGuidelines(tester);
      });

      testWidgets('CircleChip, StatusBadge, PersonAvatar, AppCard meet a11y '
          'guidelines', (tester) async {
        await tester.pumpApp(
          Scaffold(
            body: _column([
              CircleChip(
                testId: 'circle-1',
                label: 'Family',
                hue: AccentHue.rose,
                selected: true,
                onTap: () {},
              ),
              CircleChip(
                testId: 'circle-2',
                label: 'Friends',
                hue: AccentHue.sky,
                onTap: () {},
              ),
              for (final k in StatusBadgeKind.values) StatusBadge(k),
              const PersonAvatar(
                testId: 'avatar-1',
                name: 'Maria Lopez',
                hue: AccentHue.violet,
                status: StatusBadgeKind.due,
              ),
              AppCard(
                testId: 'card-private',
                selected: true,
                hue: AccentHue.mint,
                onTap: () {},
                child: const Text('Private'),
              ),
            ]),
          ),
          themeMode: mode,
        );
        await expectMeetsA11yGuidelines(tester);
      });
    });
  }

  group('AppButton', () {
    testWidgets('taps call onPressed and is found by test id', (tester) async {
      var taps = 0;
      await tester.pumpApp(
        Scaffold(
          body: AppButton(
            testId: 'btn-save',
            label: 'Save',
            onPressed: () => taps++,
          ),
        ),
      );
      await tester.tap(find.byKey(const Key('btn-save')));
      expect(taps, 1);
      expect(find.bySemanticsIdentifier('btn-save'), findsOneWidget);
    });

    testWidgets('loading ignores taps and announces loading', (tester) async {
      var taps = 0;
      await tester.pumpApp(
        Scaffold(
          body: AppButton(
            testId: 'btn-save',
            label: 'Save',
            isLoading: true,
            onPressed: () => taps++,
          ),
        ),
        settle: false,
      );
      await tester.tap(find.byKey(const Key('btn-save')), warnIfMissed: false);
      expect(taps, 0);
      expect(find.bySemanticsLabel(RegExp('Save')), findsOneWidget);
      final node = tester.getSemantics(find.byType(FilledButton));
      expect(node.value, 'Loading');
    });

    testWidgets('null onPressed disables the button', (tester) async {
      await tester.pumpApp(
        const Scaffold(
          body: AppButton(testId: 'btn-save', label: 'Save', onPressed: null),
        ),
      );
      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNull);
    });
  });

  group('CircleChip', () {
    testWidgets('exposes selected state and taps', (tester) async {
      var taps = 0;
      await tester.pumpApp(
        Scaffold(
          body: CircleChip(
            testId: 'circle-family',
            label: 'Family',
            hue: AccentHue.rose,
            selected: true,
            onTap: () => taps++,
          ),
        ),
      );
      await tester.tap(find.byKey(const Key('circle-family')));
      expect(taps, 1);
      expect(
        tester.getSemantics(find.text('Family')),
        matchesSemantics(
          label: 'Family',
          isButton: true,
          hasSelectedState: true,
          isSelected: true,
          hasTapAction: true,
          isFocusable: true,
          hasFocusAction: true,
        ),
      );
    });
  });

  group('StatusBadge', () {
    testWidgets('shows icon and text for each state (not color alone)', (
      tester,
    ) async {
      await tester.pumpApp(
        Scaffold(
          body: Column(
            children: [for (final k in StatusBadgeKind.values) StatusBadge(k)],
          ),
        ),
      );
      for (final (k, text) in [
        (StatusBadgeKind.onTrack, 'On track'),
        (StatusBadgeKind.dueSoon, 'Due soon'),
        (StatusBadgeKind.due, 'Due today'),
        (StatusBadgeKind.overdue, 'Waiting'),
      ]) {
        final badge = find.byKey(Key('status-${k.testName}'));
        expect(
          find.descendant(of: badge, matching: find.text(text)),
          findsOneWidget,
        );
        expect(
          find.descendant(of: badge, matching: find.byIcon(k.icon)),
          findsOneWidget,
        );
      }
    });
  });

  group('PersonAvatar', () {
    testWidgets('shows initials and reads name + status', (tester) async {
      await tester.pumpApp(
        const Scaffold(
          body: PersonAvatar(
            testId: 'avatar-p1',
            name: 'Maria Lopez',
            status: StatusBadgeKind.overdue,
          ),
        ),
      );
      expect(find.text('ML'), findsOneWidget);
      expect(find.bySemanticsLabel('Maria Lopez, Waiting'), findsOneWidget);
    });
  });

  group('PinPad (F-012)', () {
    Widget pad({
      required List<String> log,
      bool enabled = true,
      bool canSubmit = true,
    }) => Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const PinDots(
              testId: 'dots',
              entered: 2,
              semanticLabel: '2 digits',
            ),
            PinPad(
              testId: 'pin',
              enabled: enabled,
              onDigit: log.add,
              onDelete: () => log.add('del'),
              onSubmit: canSubmit ? () => log.add('ok') : null,
              submitLabel: 'OK',
              deleteLabel: 'Delete digit',
            ),
          ],
        ),
      ),
    );

    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets('meets a11y guidelines (${mode.name})', (tester) async {
        usePhoneViewport(tester);
        await tester.pumpApp(pad(log: []), themeMode: mode);
        await expectMeetsA11yGuidelines(tester);
      });
    }

    testWidgets('keys report digits, delete and OK', (tester) async {
      final log = <String>[];
      await tester.pumpApp(pad(log: log));
      for (final k in ['pin-1', 'pin-0', 'pin-9', 'pin-delete', 'pin-ok']) {
        await tester.tap(find.byKey(Key(k)));
      }
      expect(log, ['1', '0', '9', 'del', 'ok']);
      expect(find.bySemanticsLabel('Delete digit'), findsOneWidget);
      expect(find.bySemanticsLabel('2 digits'), findsOneWidget);
    });

    testWidgets('disabled pad and OK ignore taps', (tester) async {
      final log = <String>[];
      await tester.pumpApp(pad(log: log, enabled: false));
      await tester.tap(find.byKey(const Key('pin-5')));
      await tester.pumpApp(pad(log: log, canSubmit: false));
      await tester.tap(find.byKey(const Key('pin-ok')));
      expect(log, isEmpty);
    });
  });

  group('AppFilterChip', () {
    // Owner finding (2026-11-24): unselected chips were invisible in bottom
    // sheets (same fill as the sheet). They get an outline (>= 3:1).
    ShapeBorder? shapeOf(WidgetTester tester, String id) => tester
        .widget<Material>(
          find
              .descendant(
                of: find.byKey(Key(id)),
                matching: find.byType(Material),
              )
              .first,
        )
        .shape;

    testWidgets('unselected chips have an outline; selected ones a fill', (
      tester,
    ) async {
      await tester.pumpApp(
        Scaffold(
          body: Row(
            children: [
              AppFilterChip(
                testId: 'chip-on',
                label: 'On',
                selected: true,
                onTap: () {},
              ),
              AppFilterChip(
                testId: 'chip-off',
                label: 'Off',
                selected: false,
                onTap: () {},
              ),
            ],
          ),
        ),
      );
      final context = tester.element(find.byKey(const Key('chip-off')));
      final off = shapeOf(tester, 'chip-off')! as StadiumBorder;
      expect(off.side.color, context.tokens.colors.outline);
      expect(off.side.width, AppSizes.outline);
      final on = shapeOf(tester, 'chip-on')! as StadiumBorder;
      expect(on.side, BorderSide.none);
    });
  });
}
