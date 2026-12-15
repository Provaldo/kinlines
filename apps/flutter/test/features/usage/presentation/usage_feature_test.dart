import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/router/route_names.dart';
import 'package:kinlines/features/usage/domain/usage.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/a11y.dart';
import '../../../helpers/fake_people_repository.dart';
import '../../../helpers/fake_settings_repository.dart';
import '../../../helpers/fake_usage_repository.dart';
import '../../../helpers/pump_circles_app.dart';
import '../../../helpers/settle.dart';

void main() {
  late FakePeopleRepository people;
  late FakeUsageRepository usage;
  late FakeSettingsRepository settings;
  final now = DateTime(2026, 12, 9, 10);
  final today = DateTime.utc(2026, 12, 9);

  setUp(() {
    people = FakePeopleRepository()..now = DateTime.utc(2026, 12);
    usage = FakeUsageRepository();
    settings = FakeSettingsRepository();
  });

  Future<void> pump(
    WidgetTester tester, {
    String at = RoutePaths.people,
  }) async {
    await pumpCirclesApp(
      tester,
      people: people,
      usage: usage,
      settings: settings,
      now: now,
      initialLocation: at,
    );
    await settleAsync(tester);
  }

  /// Scrolls the page's list to [key] first: it builds lazily.
  Future<void> reveal(WidgetTester tester, String key) async {
    final f = find.byKey(Key(key));
    if (f.evaluate().isEmpty) {
      // The page's own list (or the preview sheet's), not a text field's.
      final sheet = find.byKey(const Key('sheet-usage-preview'));
      await tester.scrollUntilVisible(
        f,
        200,
        scrollable: find
            .descendant(
              of: sheet.evaluate().isEmpty
                  ? find.byKey(const Key('screen-usage'))
                  : sheet,
              matching: find.byType(Scrollable),
            )
            .first,
      );
    }
    await tester.ensureVisible(f.first);
    await tester.pumpAndSettle();
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    await reveal(tester, key);
    await tester.tap(find.byKey(Key(key)).first);
    await tester.pumpAndSettle();
    await settleAsync(tester);
  }

  /// F-017 change 3: the big sections start closed.
  Future<void> expand(WidgetTester tester, String section) async {
    await reveal(tester, section);
    await tester.tap(
      find
          .descendant(
            of: find.byKey(Key(section)),
            matching: find.byType(ListTile),
          )
          .first,
    );
    await tester.pumpAndSettle();
  }

  Future<void> openUsage(WidgetTester tester) async {
    await tapKey(tester, 'tab-settings');
    await tapKey(tester, 'settings-usage');
  }

  Future<String> trailingOf(WidgetTester tester, String id) async {
    await reveal(tester, id);
    return tester
        .widget<Text>(
          find
              .descendant(of: find.byKey(Key(id)), matching: find.byType(Text))
              .last,
        )
        .data!;
  }

  testWidgets('AC1 BR-USAGE-02 opening the app and changing tabs are '
      'counted', (tester) async {
    usage.seed([
      UsageCount(
        day: DateTime.utc(2026, 12, 7),
        key: UsageKey.appOpened,
        count: 2,
      ),
      UsageCount(
        day: DateTime.utc(2026, 12, 8),
        key: UsageKey.appOpened,
        count: 1,
      ),
    ], since: DateTime.utc(2026, 12, 7));
    await pump(tester);
    expect(usage.total(UsageKey.appOpened), 4); // + this start
    expect(usage.total(UsageKey.tabPeople), 1); // the start tab

    await tapKey(tester, 'tab-upcoming');
    await tapKey(tester, 'tab-people');
    expect(usage.total(UsageKey.tabPeople), 2);
    expect(usage.total(UsageKey.tabUpcoming), 1);

    await openUsage(tester);
    expect(find.text('Counting since Dec 7, 2026'), findsOneWidget);
    // 7, 8 and 9 December: 3 of 3 days in week 1.
    // Closed, with the latest week as the summary.
    expect(find.text('Week 1 · 3 of 3 days'), findsOneWidget);
    expect(find.byKey(const Key('usage-week-1')), findsNothing);
    await expand(tester, 'section-usage-days');
    expect(await trailingOf(tester, 'usage-week-1'), '3 of 3 days');
    await expand(tester, 'section-usage-tabs');
    expect(await trailingOf(tester, 'usage-item-tab.people'), '2 times');
  });

  testWidgets('AC2 BR-USAGE-01 logging for Ann counts it, without her name', (
    tester,
  ) async {
    final ann = people.seed('Ann');
    await pump(tester);
    await tapKey(tester, 'person-${ann.id}');
    await tapKey(tester, 'btn-log-interaction');
    await tapKey(tester, 'medium-call');
    await tapKey(tester, 'btn-save-interaction');

    expect(usage.total(UsageKey.interactionLogged), 1);
    expect(usage.total(UsageKey.personOpened), 1);
    // Only keys from the fixed list and numbers were stored.
    expect(usage.state.toString(), isNot(contains('Ann')));
    expect(usage.state.toString(), isNot(contains(ann.id)));
  });

  testWidgets('AC3 changing the language counts the setting, not the value', (
    tester,
  ) async {
    await pump(tester);
    await tapKey(tester, 'tab-settings');
    await tapKey(tester, 'settings-language');
    await tapKey(tester, 'language-el');
    expect(usage.total(UsageKey.settingLanguage), 1);
    expect(usage.state.toString(), isNot(contains('el')));
  });

  testWidgets('AC4 closed sections say what is used most; open, most used '
      'comes first; no "not used yet" list (change 3)', (tester) async {
    usage.seed([
      UsageCount(day: today, key: UsageKey.interactionLogged, count: 4),
      UsageCount(day: today, key: UsageKey.followUpAdded, count: 6),
      UsageCount(day: today, key: UsageKey.settingCircles, count: 1),
    ], since: today);
    await pump(tester);
    await openUsage(tester);

    // A tall screen, so both rows are built at once.
    tester.view.physicalSize = const Size(1080, 6000);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpAndSettle();
    expect(find.text('Most often: Reconnects added'), findsOneWidget);
    expect(find.text('Not used yet'), findsNothing);
    await expand(tester, 'section-usage-features');
    await expand(tester, 'section-usage-settings');
    // Most used first: the top row is revealed, the next one is under it.
    await reveal(tester, 'usage-item-follow_up.add');
    double top(String key) => tester.getTopLeft(find.byKey(Key(key))).dy;
    expect(
      top('usage-item-follow_up.add'),
      lessThan(top('usage-item-interaction.log')),
    );
    await reveal(tester, 'usage-item-setting.circles');
    expect(await trailingOf(tester, 'usage-item-setting.circles'), '1 time');
  });

  testWidgets('AC6 BR-USAGE-04 off keeps the counts and stops counting; reset '
      'asks, then starts again', (tester) async {
    await pump(tester);
    await openUsage(tester);
    final opened = usage.total(UsageKey.appOpened);

    await tapKey(tester, 'switch-usage');
    expect(usage.state.enabled, isFalse);
    expect(
      find.text('Counting is off. The numbers so far are kept.'),
      findsOneWidget,
    );
    await tapKey(tester, 'tab-people');
    expect(usage.total(UsageKey.appOpened), opened);
    expect(usage.state.counts, isNotEmpty);

    await tapKey(tester, 'tab-settings');
    await tapKey(tester, 'switch-usage');
    expect(usage.state.enabled, isTrue);

    await tapKey(tester, 'btn-usage-reset');
    await tapKey(tester, 'btn-usage-reset-cancel');
    expect(usage.state.counts, isNotEmpty);
    await tapKey(tester, 'btn-usage-reset');
    await tapKey(tester, 'btn-usage-reset-confirm');
    expect(usage.state.counts, isEmpty);
    expect(usage.state.since, today);
  });

  testWidgets('AC11 the screen says: anonymous, you see what is sent, only to '
      'make the app more useful, help appreciated', (tester) async {
    await pump(tester);
    await openUsage(tester);
    expect(find.text('App version 1.2.3 (45)'), findsOneWidget);
    // Counts only, never the items themselves (owner 2026-12-06).
    expect(
      find.text(
        'We count how many times things happen, never what they are: for '
        'example, the number of gift ideas you added, not the ideas '
        'themselves.',
      ),
      findsOneWidget,
    );
    final intro = find.textContaining('Nothing about the people in your app');
    expect(intro, findsOneWidget);
    final text = tester.widget<Text>(intro).data!;
    expect(text, contains('you see exactly what goes'));
    // Change 7: sent only on Send; no email any more.
    expect(text, contains('unless you tap Send'));
    expect(text, isNot(contains('email')));
    expect(text, contains('only to make the app more useful'));
    expect(text, contains('really appreciated'));
  });

  for (final dark in [false, true]) {
    testWidgets(
      'AC10 Your usage meets a11y guidelines (${dark ? 'dark' : 'light'})',
      (tester) async {
        if (dark) {
          tester.platformDispatcher.platformBrightnessTestValue =
              Brightness.dark;
          addTearDown(
            tester.platformDispatcher.clearPlatformBrightnessTestValue,
          );
        }
        usage.seed([
          UsageCount(day: today, key: UsageKey.interactionLogged, count: 4),
          UsageCount(day: today, key: UsageKey.settingCircles, count: 1),
        ], since: today);
        await pump(tester);
        await openUsage(tester);
        await expectMeetsA11yGuidelines(tester);
        await tapKey(tester, 'btn-usage-reset');
        await expectMeetsA11yGuidelines(tester);
      },
    );
  }

  testWidgets('AC10 200% text: no overflow', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    usage.seed([
      UsageCount(day: today, key: UsageKey.interactionLogged, count: 4),
    ], since: today);
    await pump(tester);
    await openUsage(tester);
    await reveal(tester, 'btn-usage-reset');
    expect(tester.takeException(), isNull);
  });
}
