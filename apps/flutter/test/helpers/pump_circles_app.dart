import 'package:circles/app/app.dart';
import 'package:circles/app/flavor.dart';
import 'package:circles/features/circles/data/circles_providers.dart';
import 'package:circles/features/people/data/people_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_circles_repository.dart';
import 'fake_people_repository.dart';

/// Pumps the whole app (router, theme, l10n) on fake repositories.
Future<void> pumpCirclesApp(
  WidgetTester tester, {
  FakePeopleRepository? people,
  FakeCirclesRepository? circles,
  Flavor flavor = Flavor.prod,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        flavorProvider.overrideWithValue(flavor),
        circlesRepositoryProvider.overrideWithValue(
          circles ?? FakeCirclesRepository(),
        ),
        peopleRepositoryProvider.overrideWithValue(
          people ?? FakePeopleRepository(),
        ),
      ],
      child: const App(),
    ),
  );
  await tester.pumpAndSettle();
}
