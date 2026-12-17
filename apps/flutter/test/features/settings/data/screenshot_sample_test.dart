import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/features/interactions/domain/interaction.dart';
import 'package:kinlines/features/settings/data/screenshot_sample.dart';

import '../../../helpers/fake_circles_repository.dart';
import '../../../helpers/fake_contact_methods_repository.dart';
import '../../../helpers/fake_dates_repository.dart';
import '../../../helpers/fake_facts_repository.dart';
import '../../../helpers/fake_follow_ups_repository.dart';
import '../../../helpers/fake_gift_ideas_repository.dart';
import '../../../helpers/fake_goals_repository.dart';
import '../../../helpers/fake_interactions_repository.dart';
import '../../../helpers/fake_people_repository.dart';

/// M9, dev build: invented people for the store screenshots.
void main() {
  for (final greek in [false, true]) {
    test('adds ten people with gift ideas (${greek ? 'el' : 'en'})', () async {
      final people = FakePeopleRepository();
      final gifts = FakeGiftIdeasRepository();
      final goals = FakeGoalsRepository();
      final count = await seedScreenshotSample(
        ScreenshotRepositories(
          circles: FakeCirclesRepository(),
          people: people,
          facts: FakeFactsRepository(),
          dates: FakeDatesRepository(people),
          interactions: FakeInteractionsRepository(),
          followUps: FakeFollowUpsRepository(people),
          giftIdeas: gifts,
          contactMethods: FakeContactMethodsRepository(),
          goals: goals,
        ),
        now: DateTime(2026, 12, 17, 10),
        greek: greek,
      );
      expect(count, 10);
      final list = await people.watchPeople().first;
      expect(list, hasLength(10));
      expect(list.map((p) => p.firstName), contains(greek ? 'Άννα' : 'Anna'));
      expect(await gifts.watchAll().first, hasLength(4));
      expect(goals.people, hasLength(4));
      expect(goals.people.values.first.preferredMedia, [
        Medium.call,
        Medium.message,
      ]);
    });
  }
}
