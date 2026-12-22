import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/router/route_names.dart';
import 'package:kinlines/features/usage/domain/usage.dart';
import 'package:kinlines/features/usage/domain/usage_sender.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/a11y.dart';
import '../../../helpers/fake_people_repository.dart';
import '../../../helpers/fake_usage_repository.dart';
import '../../../helpers/fake_usage_sender.dart';
import '../../../helpers/pump_circles_app.dart';
import '../../../helpers/settle.dart';

/// F-017 part 2 and change 7: feedback, preview and Send, the invitation.
void main() {
  late FakePeopleRepository people;
  late FakeUsageRepository usage;
  late FakeUsageSender sender;
  final now = DateTime(2027, 2, 9, 10);
  final today = DateTime.utc(2027, 2, 9);

  setUp(() {
    people = FakePeopleRepository()..now = DateTime.utc(2026, 12);
    usage = FakeUsageRepository();
    sender = FakeUsageSender();
  });

  Future<void> pump(
    WidgetTester tester, {
    String at = RoutePaths.settings,
  }) async {
    await pumpCirclesApp(
      tester,
      people: people,
      usage: usage,
      usageSender: sender,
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

  /// The report: plain JSON (usage-report-format.md).
  Map<String, Object?> parse(String body) =>
      jsonDecode(body) as Map<String, Object?>;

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

  testWidgets('AC5 AC18 BR-USAGE-03 the preview shows the exact text; Send '
      'sends it, with sizes, version, answers and comment, and no names', (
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
    expect(text, contains('Appearance: System · Colours: Periwinkle'));
    expect(text, isNot(contains('Ann')));
    expect(text, isNot(contains('Bob')));
    expect(
      find.textContaining('This is exactly what will be sent'),
      findsOneWidget,
    );
    final data = await exactData(tester);
    final report = parse(data);
    expect(report['format'], 2);
    // F-026 AC5b: the current choices, readable and in the data.
    expect(report['prefs'], {'appearance': 'system', 'colors': 'periwinkle'});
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
    await tapKey(tester, 'btn-usage-send-cancel');
    expect(sender.sent, isEmpty);

    await openFeedback(tester);
    // All answered: every part closed with a tick.
    expect(find.byKey(const Key('feedback-myCard-done')), findsOneWidget);
    expect(find.byKey(const Key('feedback-myCard-notTried')), findsNothing);
    await tapKey(tester, 'btn-feedback-next');
    await tapKey(tester, 'btn-usage-send');
    // AC18: one request with exactly the data shown.
    expect(sender.sent, [data]);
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

  testWidgets('AC20 the preview has no email or share options and no '
      'email address; it says how the report travels', (tester) async {
    twoMonths();
    await pump(tester);
    await tapKey(tester, 'settings-usage');
    expect(find.textContaining('unless you tap Send'), findsOneWidget);
    await feedbackThenPreview(tester);
    expect(find.byKey(const Key('btn-usage-email')), findsNothing);
    expect(find.byKey(const Key('btn-usage-share')), findsNothing);
    expect(find.textContaining('@'), findsNothing);
    expect(find.textContaining('over a secure connection'), findsOneWidget);
    expect(find.byKey(const Key('btn-usage-send')), findsOneWidget);
  });

  testWidgets('AC19 not sent: the message, the answers stay, nothing is '
      'retried by itself; Send again works', (tester) async {
    sender.results.addAll([UsageSendResult.offline, UsageSendResult.busy]);
    twoMonths();
    await pump(tester);
    await tapKey(tester, 'settings-usage');
    await feedbackThenPreview(tester);

    await tapKey(tester, 'btn-usage-send');
    expect(sender.sent, hasLength(1));
    expect(find.byKey(const Key('usage-not-sent')), findsOneWidget);
    expect(find.textContaining("Couldn't send it"), findsOneWidget);
    // Still on the preview; no thanks, the invitation stays.
    expect(find.byKey(const Key('sheet-usage-preview')), findsOneWidget);
    expect(find.byKey(const Key('dialog-usage-thanks')), findsNothing);
    expect(usage.state.inviteNever, isFalse);
    await tester.pump(const Duration(minutes: 5));
    expect(sender.sent, hasLength(1), reason: 'never retried by itself');

    // Busy server: the same message.
    await tapKey(tester, 'btn-usage-send');
    expect(sender.sent, hasLength(2));
    expect(find.byKey(const Key('usage-not-sent')), findsOneWidget);

    // Closed and opened again: the answers are still there.
    await tapKey(tester, 'btn-usage-send-cancel');
    await openFeedback(tester);
    expect(find.byKey(const Key('feedback-reachOut-done')), findsOneWidget);
    await tapKey(tester, 'btn-feedback-next');
    await tapKey(tester, 'btn-usage-send');
    expect(sender.sent, hasLength(3));
    expect(find.byKey(const Key('dialog-usage-thanks')), findsOneWidget);
    expect(usage.state.inviteNever, isTrue);
  });

  testWidgets('the comment stops at 2000 characters', (tester) async {
    twoMonths();
    await pump(tester);
    await tapKey(tester, 'settings-usage');
    await openFeedback(tester);
    await answerRest(tester);
    await tapKey(tester, 'feedback-comment-toggle');
    final field = find.descendant(
      of: find.byKey(const Key('field-feedback-comment')),
      matching: find.byType(EditableText),
    );
    await tester.enterText(field, 'a' * 2100);
    expect(tester.widget<EditableText>(field).controller.text, hasLength(2000));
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
    expect(sender.sent, isEmpty); // nothing sent from the card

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
      await tapKey(tester, 'btn-usage-send');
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
    await reveal(tester, 'btn-usage-send');
    expect(tester.takeException(), isNull);
  });
}
