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
      // The page's own list (or a sheet's), not a text field's.
      final preview = find.byKey(const Key('sheet-usage-preview'));
      final sheet = preview.evaluate().isEmpty
          ? find.byKey(const Key('sheet-feedback'))
          : preview;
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

  /// F-017 change 3: "Send feedback" opens the sheet.
  Future<void> openFeedback(WidgetTester tester) =>
      tapKey(tester, 'btn-usage-feedback');

  /// Answers every part not in [skip] with "Haven't tried it".
  Future<void> answerRest(
    WidgetTester tester, {
    Set<FeedbackPart> skip = const {},
  }) async {
    for (final part in FeedbackPart.values) {
      if (!skip.contains(part)) {
        await tapKey(tester, 'feedback-${part.name}-notTried');
      }
    }
  }

  /// Every part answered, then Preview.
  Future<void> feedbackThenPreview(WidgetTester tester) async {
    await openFeedback(tester);
    await answerRest(tester);
    await tapKey(tester, 'btn-feedback-next');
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

    // F-017 change 4: parts say what they are and are required (*).
    await openFeedback(tester);
    expect(
      find.textContaining('(Sections with an * are required.)'),
      findsOneWidget,
    );
    expect(find.text('Reach out tab *'), findsOneWidget);
    expect(find.text('My card export feature *'), findsOneWidget);
    // Preview works from the start; with parts missing it says so and
    // marks them with "!".
    await tapKey(tester, 'btn-feedback-next');
    expect(find.byKey(const Key('sheet-feedback')), findsOneWidget);
    expect(find.byKey(const Key('feedback-missing')), findsOneWidget);
    expect(find.byKey(const Key('feedback-reachOut-missing')), findsOneWidget);
    // Change 5: nothing scrolls; the warning stays where it was read.
    final button = tester.getRect(find.byKey(const Key('btn-feedback-next')));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byKey(const Key('btn-feedback-next'))), button);

    // An answer closes the part and turns "!" into a tick.
    await tapKey(tester, 'feedback-reachOut-useful');
    expect(find.byKey(const Key('feedback-reachOut-useful')), findsNothing);
    expect(find.byKey(const Key('feedback-reachOut-done')), findsOneWidget);
    expect(find.byKey(const Key('feedback-reachOut-missing')), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const Key('feedback-reachOut-header')),
        matching: find.text('Useful'),
      ),
      findsOneWidget,
      reason: 'the answer under the closed title',
    );
    // Reopened, the same answer again clears it.
    await tapKey(tester, 'feedback-giftIdeas-notSure');
    await tapKey(tester, 'feedback-giftIdeas-header');
    await tapKey(tester, 'feedback-giftIdeas-notSure');
    expect(find.byKey(const Key('feedback-giftIdeas-missing')), findsOneWidget);
    await answerRest(tester, skip: {FeedbackPart.reachOut});
    expect(find.byKey(const Key('feedback-missing')), findsNothing);
    // The comment is folded away until opened.
    expect(find.byKey(const Key('field-feedback-comment')), findsNothing);
    await tapKey(tester, 'feedback-comment-toggle');
    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('field-feedback-comment')),
        matching: find.byType(EditableText),
      ),
      'More reminders please',
    );
    await tapKey(tester, 'btn-feedback-next');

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
    expect(text, contains('Feedback: Reach out tab: Useful'));
    expect(text, isNot(contains('Gift ideas: Not sure')));
    expect(text, isNot(contains('Not used yet')));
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
    expect(report['feedback'], {
      for (final part in FeedbackPart.values)
        part.name: part == FeedbackPart.reachOut ? 'useful' : 'notTried',
    });
    expect(report['comment'], 'More reminders please');
    expect(data, isNot(contains('Ann')));

    // Cancel sends nothing; the answers stay for the next try.
    await tapKey(tester, 'btn-usage-share-cancel');
    expect(sharer.texts, isEmpty);

    await openFeedback(tester);
    // All answered: every part closed with a tick.
    expect(find.byKey(const Key('feedback-myCard-done')), findsOneWidget);
    expect(find.byKey(const Key('feedback-myCard-notTried')), findsNothing);
    await tapKey(tester, 'btn-feedback-next');
    await tapKey(tester, 'btn-usage-share');
    expect(sharer.texts, [data]);
    // BR-USAGE-06: no more invitation.
    expect(usage.state.inviteNever, isTrue);
    // Change 3: the thanks stay until Close.
    expect(find.byKey(const Key('dialog-usage-thanks')), findsOneWidget);
    expect(find.text('Thank you!'), findsOneWidget);
    await tester.pump(const Duration(seconds: 30));
    expect(find.byKey(const Key('dialog-usage-thanks')), findsOneWidget);
    await tapKey(tester, 'btn-usage-thanks-close');
    expect(find.byKey(const Key('dialog-usage-thanks')), findsNothing);

    // The answers are forgotten: the next feedback starts empty.
    await openFeedback(tester);
    expect(find.byKey(const Key('feedback-reachOut-done')), findsNothing);
    expect(find.byKey(const Key('feedback-reachOut-useful')), findsOneWidget);
    expect(find.byKey(const Key('field-feedback-comment')), findsNothing);
  });

  testWidgets('Send by email opens the email app addressed to the developer '
      'with the exact text; the user sends it there', (tester) async {
    twoMonths();
    await pump(tester);
    await tapKey(tester, 'settings-usage');
    await feedbackThenPreview(tester);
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
    await feedbackThenPreview(tester);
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
      await expectMeetsA11yGuidelines(tester);
      await openFeedback(tester);
      await expectMeetsA11yGuidelines(tester);
      await answerRest(tester);
      await tapKey(tester, 'btn-feedback-next');
      await expectMeetsA11yGuidelines(tester);
      await tapKey(tester, 'btn-usage-share');
      await expectMeetsA11yGuidelines(tester); // the thanks dialog
    });
  }

  testWidgets('AC10 200% text: card, form and preview fit', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    twoMonths();
    await pump(tester, at: RoutePaths.reachOut);
    await tapKey(tester, 'btn-invite-review');
    await feedbackThenPreview(tester);
    await reveal(tester, 'btn-usage-share');
    expect(tester.takeException(), isNull);
  });
}
