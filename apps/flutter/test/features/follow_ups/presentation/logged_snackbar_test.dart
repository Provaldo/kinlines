import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/router/route_names.dart';
import 'package:kinlines/features/interactions/domain/interaction.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fake_interactions_repository.dart';
import '../../../helpers/fake_people_repository.dart';
import '../../../helpers/pump_circles_app.dart';
import '../../../helpers/settle.dart';

/// Owner findings (2026-11-24): "Add follow-up" in the "Interaction logged"
/// snackbar did nothing after logging from Reach out, and the snackbar never
/// went away (not even on another tab).
void main() {
  late FakePeopleRepository people;
  late FakeInteractionsRepository interactions;
  final now = DateTime(2027, 3, 10, 12);

  setUp(() {
    people = FakePeopleRepository()..now = DateTime.utc(2027, 3, 9);
    interactions = FakeInteractionsRepository();
  });

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(Key(key)).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key(key)).first);
    await tester.pumpAndSettle();
    await settleAsync(tester);
  }

  /// Logs a call from Cy's Reach out card; the card then disappears.
  Future<void> logFromReachOut(WidgetTester tester) async {
    final cy = people.seed('Cy', circleId: 'close_friends');
    await interactions.create(
      cy.id,
      InteractionDraft(
        medium: Medium.call,
        occurredAt: now.subtract(const Duration(days: 10)).toUtc(),
      ),
    );
    await pumpCirclesApp(
      tester,
      people: people,
      interactions: interactions,
      now: now,
      initialLocation: RoutePaths.reachOut,
    );
    await settleAsync(tester);
    await tapKey(tester, 'btn-reach-out-log-${cy.id}');
    await tapKey(tester, 'medium-call');
    await tapKey(tester, 'btn-save-interaction');
    expect(find.byKey(Key('reach-out-${cy.id}')), findsNothing);
    expect(find.text('Interaction logged'), findsOneWidget);
  }

  testWidgets('Add follow-up works even though the card is gone', (
    tester,
  ) async {
    await logFromReachOut(tester);
    await tester.tap(find.byKey(const Key('btn-snack-add-follow-up')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('btn-save-follow-up')), findsOneWidget);
  });

  testWidgets('it has a close button', (tester) async {
    await logFromReachOut(tester);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.text('Interaction logged'), findsNothing);
  });

  testWidgets('it closes by itself after a few seconds', (tester) async {
    await logFromReachOut(tester);
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('Interaction logged'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Interaction logged'), findsNothing);
  });

  testWidgets('switching tabs closes it', (tester) async {
    await logFromReachOut(tester);
    await tester.tap(find.byKey(const Key('tab-people')));
    await tester.pumpAndSettle();
    expect(find.text('Interaction logged'), findsNothing);
  });
}
