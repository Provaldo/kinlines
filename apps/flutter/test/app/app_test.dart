import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/app/app.dart';
import 'package:kinlines/app/flavor.dart';
import 'package:kinlines/features/backup/data/backup_providers.dart';
import 'package:kinlines/features/circles/data/circles_providers.dart';
import 'package:kinlines/features/crashes/data/crash_log.dart';
import 'package:kinlines/features/crashes/data/crash_providers.dart';
import 'package:kinlines/features/people/data/people_providers.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/a11y.dart';
import '../helpers/fake_backup_service.dart';
import '../helpers/fake_circles_repository.dart';
import '../helpers/fake_people_repository.dart';

void main() {
  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          flavorProvider.overrideWithValue(Flavor.dev),
          circlesRepositoryProvider.overrideWithValue(FakeCirclesRepository()),
          peopleRepositoryProvider.overrideWithValue(FakePeopleRepository()),
          backupServiceProvider.overrideWithValue(FakeBackupService()),
          crashLogProvider.overrideWithValue(const CrashLog.none()),
        ],
        child: const App(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'F-009 AC1 boots into Reach out; tabs are Reach out, People, Upcoming, '
    'Settings',
    (tester) async {
      await pumpApp(tester);

      expect(find.byKey(const Key('screen-reach-out')), findsOneWidget);
      final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
      expect(bar.destinations, hasLength(4)); // F-009 added Reach out
      expect(find.text('People'), findsWidgets);
      expect(find.text('Settings'), findsOneWidget);
      await expectMeetsA11yGuidelines(tester);
    },
  );

  testWidgets('Settings → Circles opens the circle management screen', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('tab-settings')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings-circles')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('screen-circles')), findsOneWidget);
    expect(find.text('Close Friends'), findsOneWidget);
  });
}
