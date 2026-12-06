import 'dart:convert';

import 'package:circles/core/router/route_names.dart';
import 'package:circles/features/usage/domain/usage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/a11y.dart';
import '../../../helpers/fake_launcher.dart';
import '../../../helpers/fake_people_repository.dart';
import '../../../helpers/fake_sharer.dart';
import '../../../helpers/fake_usage_repository.dart';
import '../../../helpers/pump_circles_app.dart';
import '../../../helpers/settle.dart';

/// F-017 part 2: feedback, preview and share, the invitation.
void main() {
  late FakePeopleRepository people;
  late FakeUsageRepository usage;
  late FakeSharer sharer;
  late FakeLauncher launcher;
  final now = DateTime(2027, 2, 9, 10);
  final today = DateTime.utc(2027, 2, 9);

  setUp(() {
    people = FakePeopleRepository()..now = DateTime.utc(2026, 12);
    usage = FakeUsageRepository();
    sharer = FakeSharer();
    launcher = FakeLauncher();
  });

  Future<void> pump(
    WidgetTester tester, {
    String at = RoutePaths.settings,
  }) async {
    await pumpCirclesApp(
      tester,
      people: people,
      usage: usage,
      sharer: sharer,
      launcher: launcher,
      now: now,
      initialLocation: at,
    );
    await settleAsync(tester);
  }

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

  /// Opens "Show the exact data" and returns it: what is sent.
  Future<String> exactData(WidgetTester tester) async {
    await tapKey(tester, 'usage-preview-data');
    return tester
        .widget<SelectableText>(find.byKey(const Key('usage-preview-json')))
        .data!;
  }

  /// The JSON between the markers.
  Map<String, Object?> parse(String body) {
    final lines = body.split('\n');
    expect(lines.first, '----- BEGIN CIRCLES USAGE -----');
    expect(lines.last, '----- END CIRCLES USAGE -----');
    return jsonDecode(lines.sublist(1, lines.length - 1).join('\n'))
        as Map<String, Object?>;
  }

  /// Two months of use, so the invitation is due.
  void twoMonths() => usage.seed([
    UsageCount(
      day: DateTime.utc(2026, 12, 7),
      key: UsageKey.appOpened,
      count: 2,
    ),
    UsageCount(
      day: DateTime.utc(2026, 12, 7),
      key: UsageKey.giftIdeaAdded,
      count: 3,
    ),
  ], since: DateTime.utc(2026, 12, 7));

  testWidgets('AC5 BR-USAGE-03 the preview shows the exact text; Share sends '
      'it, with sizes, version, answers and comment, and no names', (
    tester,
  ) async {
    twoMonths();
    people
      ..seed('Ann')
      ..seed('Bob');
    await pump(tester);
    await tapKey(tester, 'settings-usage');

    await tapKey(tester, 'feedback-reachOut-useful');
    await tapKey(tester, 'feedback-giftIdeas-notSure');
    await tapKey(tester, 'feedback-giftIdeas-notSure'); // again: cleared
    await reveal(tester, 'field-feedback-comment');
    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('field-feedback-comment')),
        matching: find.byType(EditableText),
      ),
      'More reminders please',
    );
    await tapKey(tester, 'btn-usage-preview');

    final preview = tester.widget<SelectableText>(
      find.descendant(
        of: find.byKey(const Key('usage-preview-text')),
        matching: find.byType(SelectableText),
      ),
    );
    final text = preview.data!;
    expect(text, startsWith('Usage summary · app 1.2.3 (45) · en'));
    expect(text, contains('Counting since Dec 7, 2026 (65 days)'));
    expect(text, contains('People 2 · circles 7 · open reconnects 0'));
    expect(text, contains('Gift ideas added 3'));
    expect(text, contains('Feedback: Reach out: Useful'));
    expect(text, isNot(contains('Gift ideas: Not sure')));
    expect(text, contains('Comment: More reminders please'));
    expect(text, isNot(contains('Ann')));
    expect(text, isNot(contains('Bob')));
    expect(
      find.textContaining('This is exactly what will be sent'),
      findsOneWidget,
    );
    final data = await exactData(tester);
    final report = parse(data);
    expect(report['format'], 1);
    expect(report['report'], 'report-1');
    expect(report['app'], '1.2.3 (45)');
    expect(report['sizes'], {'people': 2, 'circles': 7, 'openReconnects': 0});
    expect(report['feedback'], {'reachOut': 'useful'});
    expect(report['comment'], 'More reminders please');
    expect(data, isNot(contains('Ann')));

    // Cancel sends nothing.
    await tapKey(tester, 'btn-usage-share-cancel');
    expect(sharer.texts, isEmpty);

    await tapKey(tester, 'btn-usage-preview');
    await tapKey(tester, 'btn-usage-share');
    expect(sharer.texts, [data]);
    // BR-USAGE-06: no more invitation; the answers are forgotten.
    expect(usage.state.inviteNever, isTrue);
    expect(find.text('Thank you! Your help is really appreciated.'), findsOne);
    // The next preview starts with no answers and no comment.
    await tapKey(tester, 'btn-usage-preview');
    final next = tester
        .widget<SelectableText>(
          find.descendant(
            of: find.byKey(const Key('usage-preview-text')),
            matching: find.byType(SelectableText),
          ),
        )
        .data!;
    expect(next, contains('Feedback: none'));
    expect(next, isNot(contains('Comment:')));
  });

  testWidgets('Send by email opens the email app addressed to the developer '
      'with the exact text; the user sends it there', (tester) async {
    twoMonths();
    await pump(tester);
    await tapKey(tester, 'settings-usage');
    await tapKey(tester, 'btn-usage-preview');
    final data = await exactData(tester);
    expect(find.textContaining('provaldo.code@gmail.com'), findsOneWidget);
    expect(find.textContaining('Your address shows as the sender'), findsOne);

    await tapKey(tester, 'btn-usage-email');
    final mail = launcher.opened.single;
    expect(mail.scheme, 'mailto');
    expect(mail.path, 'provaldo.code@gmail.com');
    final [subject, body] = mail.query.split('&body=');
    // Always the same subject, for mail rules (owner, 2026-12-06).
    expect(Uri.decodeComponent(subject), 'subject=[Circles usage] v1');
    expect(Uri.decodeComponent(body), data);
    expect(sharer.texts, isEmpty);
    expect(usage.state.inviteNever, isTrue);
  });

  testWidgets('no email app: Send by email falls back to the share sheet', (
    tester,
  ) async {
    launcher.opens = false;
    twoMonths();
    await pump(tester);
    await tapKey(tester, 'settings-usage');
    await tapKey(tester, 'btn-usage-preview');
    await tapKey(tester, 'btn-usage-email');
    expect(sharer.texts, hasLength(1));
  });

  testWidgets('AC7 BR-USAGE-06 day 60: the invitation on Reach out; Review '
      'opens Your usage; Not now hides it', (tester) async {
    twoMonths();
    await pump(tester, at: RoutePaths.reachOut);
    expect(find.byKey(const Key('reach-out-usage-invite')), findsOneWidget);
    // AC11: what the card promises.
    final body = find.textContaining('nothing about the people in your app');
    expect(body, findsOneWidget);
    final text = tester.widget<Text>(body).data!;
    expect(text, contains("You'll see exactly what gets sent"));
    expect(text, contains('only to make the app more useful'));
    expect(text, contains("I'd really appreciate your help"));
    expect(find.textContaining('not the ideas themselves'), findsOneWidget);

    await tapKey(tester, 'btn-invite-review');
    expect(find.byKey(const Key('screen-usage')), findsOneWidget);
    expect(sharer.texts, isEmpty); // nothing sent from the card

    await tapKey(tester, 'tab-reach-out');
    await tapKey(tester, 'btn-invite-later');
    expect(usage.state.inviteLater, today);
    expect(find.byKey(const Key('reach-out-usage-invite')), findsNothing);
  });

  testWidgets("BR-USAGE-06 Don't ask again; never while counting is off", (
    tester,
  ) async {
    twoMonths();
    await pump(tester, at: RoutePaths.reachOut);
    await tapKey(tester, 'btn-invite-never');
    expect(usage.state.inviteNever, isTrue);
    expect(find.byKey(const Key('reach-out-usage-invite')), findsNothing);
  });

  testWidgets('BR-USAGE-06 not before day 60, not while off', (tester) async {
    usage.seed(const [], since: DateTime.utc(2027));
    await pump(tester, at: RoutePaths.reachOut);
    expect(find.byKey(const Key('reach-out-usage-invite')), findsNothing);

    twoMonths();
    await usage.setEnabled(enabled: false);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('reach-out-usage-invite')), findsNothing);
  });

  for (final dark in [false, true]) {
    testWidgets('AC10 card, form and preview meet a11y guidelines '
        '(${dark ? 'dark' : 'light'})', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = dark
          ? Brightness.dark
          : Brightness.light;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      twoMonths();
      await pump(tester, at: RoutePaths.reachOut);
      await expectMeetsA11yGuidelines(tester);
      await tapKey(tester, 'btn-invite-review');
      await reveal(tester, 'feedback-reachOut-useful');
      await expectMeetsA11yGuidelines(tester);
      await tapKey(tester, 'btn-usage-preview');
      await expectMeetsA11yGuidelines(tester);
    });
  }

  testWidgets('AC10 200% text: card, form and preview fit', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    twoMonths();
    await pump(tester, at: RoutePaths.reachOut);
    await tapKey(tester, 'btn-invite-review');
    await reveal(tester, 'btn-usage-preview');
    await tapKey(tester, 'btn-usage-preview');
    await reveal(tester, 'btn-usage-share');
    expect(tester.takeException(), isNull);
  });
}
