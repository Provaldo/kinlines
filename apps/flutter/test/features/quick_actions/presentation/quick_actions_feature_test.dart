import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/router/route_names.dart';
import 'package:kinlines/features/contact_methods/domain/contact_method.dart';
import 'package:kinlines/features/goals/domain/goal.dart';
import 'package:kinlines/features/interactions/domain/interaction.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/a11y.dart';
import '../../../helpers/fake_contact_methods_repository.dart';
import '../../../helpers/fake_goals_repository.dart';
import '../../../helpers/fake_interactions_repository.dart';
import '../../../helpers/fake_launcher.dart';
import '../../../helpers/fake_people_repository.dart';
import '../../../helpers/pump_circles_app.dart';
import '../../../helpers/settle.dart';

/// F-011 acceptance tests (BR-QA-01…03) on a fake launcher (ADR-0017):
/// it records opened links, simulates installed apps and app switches.
void main() {
  late FakePeopleRepository people;
  late FakeContactMethodsRepository methods;
  late FakeInteractionsRepository interactions;
  late FakeGoalsRepository goals;
  late FakeLauncher launcher;
  final now = DateTime(2027, 3, 10, 12);

  setUp(() {
    // Added long ago, never contacted: Overdue on Reach out.
    people = FakePeopleRepository()..now = DateTime.utc(2027);
    methods = FakeContactMethodsRepository();
    interactions = FakeInteractionsRepository();
    goals = FakeGoalsRepository();
    launcher = FakeLauncher();
  });

  Future<void> pump(WidgetTester tester, {String? at}) async {
    await pumpCirclesApp(
      tester,
      people: people,
      contactMethods: methods,
      interactions: interactions,
      goals: goals,
      launcher: launcher,
      now: now,
      initialLocation: at ?? RoutePaths.people,
    );
    await settleAsync(tester);
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(Key(key)).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key(key)).first);
    await settleAsync(tester);
  }

  /// The other app opens (Circles goes to the background) and the user
  /// comes back.
  Future<void> leaveAndComeBack(WidgetTester tester) async {
    [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);
    await settleAsync(tester);
  }

  /// Ann: mobile + WhatsApp on the mobile (F-010).
  String seedAnn() {
    final ann = people.seed('Ann');
    methods
      ..seed(
        ann.id,
        ContactKind.phone,
        '69 1234 5678',
        label: 'mobile',
        primary: true,
      )
      ..seed(ann.id, ContactKind.whatsapp, '')
      ..seed(ann.id, ContactKind.email, 'ann@example.com', primary: true);
    return ann.id;
  }

  Future<void> openPerson(WidgetTester tester, String id) =>
      tapKey(tester, 'person-$id');

  testWidgets('AC1 BR-QA-01 a mobile and WhatsApp → Call, SMS, Email, '
      'WhatsApp on the person page', (tester) async {
    final ann = seedAnn();
    await pump(tester);
    await openPerson(tester, ann);
    for (final id in ['qa-call', 'qa-sms', 'qa-email', 'qa-whatsapp']) {
      expect(find.byKey(Key(id)), findsOneWidget, reason: id);
    }
    expect(find.byKey(const Key('qa-viber')), findsNothing);
  });

  testWidgets('AC1 without WhatsApp installed there is no WhatsApp button', (
    tester,
  ) async {
    final ann = seedAnn();
    launcher.installedSchemes.remove('whatsapp');
    await pump(tester);
    await openPerson(tester, ann);
    expect(find.byKey(const Key('qa-call')), findsOneWidget);
    expect(find.byKey(const Key('qa-whatsapp')), findsNothing);
  });

  testWidgets('AC2 BR-QA-03 each button opens the right link with the '
      'international number', (tester) async {
    final ann = seedAnn();
    await pump(tester);
    await openPerson(tester, ann);
    await tapKey(tester, 'qa-whatsapp');
    await tapKey(tester, 'qa-call');
    await tapKey(tester, 'qa-email');
    expect(launcher.opened.map((u) => u.toString()), [
      'https://wa.me/306912345678',
      'tel:+306912345678',
      'mailto:ann@example.com',
    ]);
  });

  testWidgets('a link nothing can open says so and asks nothing later', (
    tester,
  ) async {
    final ann = seedAnn();
    launcher.opens = false;
    await pump(tester);
    await openPerson(tester, ann);
    await tapKey(tester, 'qa-whatsapp');
    expect(find.text('Couldn’t open WhatsApp'), findsOneWidget);
    await leaveAndComeBack(tester);
    expect(find.byKey(const Key('sheet-log-this')), findsNothing);
  });

  testWidgets('AC3 preferred ways come first on the person page and are the '
      'buttons on the Reach out card', (tester) async {
    final ann = seedAnn();
    await goals.setCircleGoal(
      'friends',
      const CommunicationGoal(
        count: 2,
        period: CadencePeriod.month,
        preferredMedia: [Medium.email],
      ),
    );
    await pump(tester, at: RoutePaths.reachOut);

    expect(find.byKey(Key('qa-email-$ann')), findsOneWidget);
    expect(find.byKey(Key('qa-call-$ann')), findsNothing);
    await tapKey(tester, 'reach-out-menu-$ann');
    await tapKey(tester, 'btn-reach-out-more-$ann');
    expect(find.byKey(const Key('sheet-quick-actions')), findsOneWidget);
    expect(find.byKey(const Key('qa-call')), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    await tapKey(tester, 'tab-people');
    await openPerson(tester, ann);
    final xs = [
      for (final id in ['qa-email', 'qa-call', 'qa-sms', 'qa-whatsapp'])
        tester.getTopLeft(find.byKey(Key(id))).dx,
    ];
    expect(xs, orderedEquals([...xs]..sort()));
  });

  testWidgets('AC4 long-press on a People row opens the actions sheet', (
    tester,
  ) async {
    final ann = seedAnn();
    final bo = people.seed('Bo');
    await pump(tester);
    await tester.longPress(find.byKey(Key('person-$ann')));
    await settleAsync(tester);
    expect(find.text('Reach Ann'), findsOneWidget);
    await tapKey(tester, 'qa-sms');
    expect(launcher.opened.single.toString(), 'sms:+306912345678');

    await tester.longPress(find.byKey(Key('person-${bo.id}')));
    await settleAsync(tester);
    expect(find.text('No phone, email or app for Bo yet'), findsOneWidget);
    await tapKey(tester, 'btn-qa-add-contact');
    expect(find.byKey(const Key('screen-person-form')), findsOneWidget);
  });

  testWidgets('AC5 BR-QA-02 coming back after a call asks to log it; Log '
      'saves a call now', (tester) async {
    final ann = seedAnn();
    await pump(tester);
    await openPerson(tester, ann);
    await tapKey(tester, 'qa-call');
    await leaveAndComeBack(tester);

    expect(find.text('Log this call with Ann?'), findsOneWidget);
    await tapKey(tester, 'btn-log-this');
    final logged = interactions.of(ann).single;
    expect(logged.medium, Medium.call);
    expect(logged.occurredAt, now.toUtc());
    expect(find.text('Interaction logged'), findsOneWidget);

    // At most once per action.
    await leaveAndComeBack(tester);
    expect(find.byKey(const Key('sheet-log-this')), findsNothing);
  });

  testWidgets('AC5 WhatsApp is logged as a message; Not now saves nothing', (
    tester,
  ) async {
    final ann = seedAnn();
    await pump(tester);
    await openPerson(tester, ann);
    await tapKey(tester, 'qa-whatsapp');
    await leaveAndComeBack(tester);
    expect(find.text('Log this message with Ann?'), findsOneWidget);
    await tapKey(tester, 'btn-log-this-not-now');
    expect(interactions.of(ann), isEmpty);
  });

  testWidgets("AC5 no prompt when the user didn't leave the app", (
    tester,
  ) async {
    final ann = seedAnn();
    await pump(tester);
    await openPerson(tester, ann);
    await tapKey(tester, 'qa-call');
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await settleAsync(tester);
    expect(find.byKey(const Key('sheet-log-this')), findsNothing);
  });

  testWidgets('ISSUE-011 a short return before the app opens (Viber already '
      'running) still asks once the user comes back', (tester) async {
    final ann = seedAnn();
    methods.seed(ann, ContactKind.viber, '');
    await pump(tester);
    await openPerson(tester, ann);
    await tapKey(tester, 'qa-viber');
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await settleAsync(tester);
    expect(find.byKey(const Key('sheet-log-this')), findsNothing);
    await leaveAndComeBack(tester);
    expect(find.text('Log this message with Ann?'), findsOneWidget);
  });

  testWidgets('Edit opens the log sheet with the medium chosen', (
    tester,
  ) async {
    final ann = seedAnn();
    await pump(tester);
    await openPerson(tester, ann);
    await tapKey(tester, 'qa-email');
    await leaveAndComeBack(tester);
    await tapKey(tester, 'btn-log-this-edit');
    await tapKey(tester, 'btn-save-interaction');
    expect(interactions.of(ann).single.medium, Medium.email);
  });

  testWidgets('AC6 after logging from the prompt, Reach out updates', (
    tester,
  ) async {
    final ann = seedAnn();
    await pump(tester, at: RoutePaths.reachOut);
    expect(find.byKey(Key('reach-out-$ann')), findsOneWidget);
    await tapKey(tester, 'reach-out-menu-$ann');
    await tapKey(tester, 'btn-reach-out-more-$ann');
    await tapKey(tester, 'qa-call');
    await leaveAndComeBack(tester);
    await tapKey(tester, 'btn-log-this');
    expect(find.byKey(Key('reach-out-$ann')), findsNothing);
  });

  for (final dark in [false, true]) {
    testWidgets('AC7 person page, sheet and prompt meet a11y guidelines; '
        'TalkBack reads "Call Ann" (${dark ? 'dark' : 'light'})', (
      tester,
    ) async {
      usePhoneViewport(tester);
      tester.platformDispatcher.platformBrightnessTestValue = dark
          ? Brightness.dark
          : Brightness.light;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final ann = seedAnn();
      await pump(tester);
      await openPerson(tester, ann);
      expect(find.bySemanticsLabel('Call Ann'), findsOneWidget);
      await expectMeetsA11yGuidelines(tester);
      await tapKey(tester, 'qa-call');
      await leaveAndComeBack(tester);
      await expectMeetsA11yGuidelines(tester);
    });
  }

  testWidgets('AC7 200% text: person page, card and prompt fit', (
    tester,
  ) async {
    usePhoneViewport(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final ann = seedAnn();
    await goals.setCircleGoal(
      'friends',
      const CommunicationGoal(
        count: 2,
        period: CadencePeriod.month,
        preferredMedia: [Medium.message, Medium.call],
      ),
    );
    await pump(tester, at: RoutePaths.reachOut);
    expect(tester.takeException(), isNull);
    await tapKey(tester, 'tab-people');
    await openPerson(tester, ann);
    await tapKey(tester, 'qa-call');
    await leaveAndComeBack(tester);
    expect(tester.takeException(), isNull);
  });
}
