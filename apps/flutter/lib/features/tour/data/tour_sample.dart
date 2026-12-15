import 'package:kinlines/features/circles/domain/circle.dart';
import 'package:kinlines/features/circles/domain/circles_repository.dart';
import 'package:kinlines/features/dates/domain/dates_repository.dart';
import 'package:kinlines/features/dates/domain/important_date.dart';
import 'package:kinlines/features/facts/domain/fact.dart';
import 'package:kinlines/features/facts/domain/facts_repository.dart';
import 'package:kinlines/features/follow_ups/domain/follow_up.dart';
import 'package:kinlines/features/follow_ups/domain/follow_ups_repository.dart';
import 'package:kinlines/features/interactions/domain/interaction.dart';
import 'package:kinlines/features/interactions/domain/interactions_repository.dart';
import 'package:kinlines/features/people/domain/people_repository.dart';
import 'package:kinlines/features/people/domain/person.dart';

/// The words of the sample data, in the user's language (F-014). Made-up
/// people, never real contacts.
class TourSampleTexts {
  const new({
    required this.annaFirstName,
    required this.annaLastName,
    required this.annaLike,
    required this.annaJob,
    required this.annaFollowUp,
    required this.mariaFirstName,
    required this.mariaNickname,
    required this.nikosFirstName,
    required this.leoFirstName,
    required this.leoLastName,
    required this.leoMetWhere,
  });

  final String annaFirstName;
  final String annaLastName;
  final String annaLike;
  final String annaJob;
  final String annaFollowUp;
  final String mariaFirstName;
  final String mariaNickname;
  final String nikosFirstName;
  final String leoFirstName;
  final String leoLastName;
  final String leoMetWhere;
}

/// The ids the tour points at.
class TourSample {
  const new({
    required this.featuredPersonId,
    required this.featuredFactId,
    required this.featuredDateId,
    required this.goalCircleId,
  });

  /// The person shown on Reach out, People and the person page (Anna).
  final String featuredPersonId;
  final String featuredFactId;

  /// Anna's birthday, first on Upcoming.
  final String featuredDateId;

  /// The circle whose goal the Contact goals step points at.
  final String goalCircleId;
}

/// The repositories of the tour's own, in-memory data (BR-TOUR-02).
class TourSampleRepositories {
  const new({
    required this.circles,
    required this.people,
    required this.facts,
    required this.dates,
    required this.interactions,
    required this.followUps,
  });

  final CirclesRepository circles;
  final PeopleRepository people;
  final FactsRepository facts;
  final DatesRepository dates;
  final InteractionsRepository interactions;
  final FollowUpsRepository followUps;
}

/// Fills an empty sandbox with a few people, relative to [now], so every
/// page of the tour has something to show: Anna is overdue (Reach out), has
/// a birthday in 5 days and a follow-up in 2 (Upcoming), and facts.
Future<TourSample> seedTourSample(
  TourSampleRepositories repos, {
  required TourSampleTexts texts,
  required DateTime now,
}) async {
  final circles = (await repos.circles.watchCircles().first)
      .map((c) => c.circle)
      .toList();
  String circleOf(DefaultCircle d) =>
      (circles.where((c) => c.defaultKey == d).firstOrNull ?? circles.first).id;
  DateTime daysAgo(int n) => now.toUtc().subtract(Duration(days: n));
  final day = DateTime.utc(now.year, now.month, now.day);
  DateTime inDays(int n) => DateTime.utc(day.year, day.month, day.day + n);

  final closeFriends = circleOf(DefaultCircle.closeFriends);
  final anna = await repos.people.create(
    PersonDraft(
      firstName: texts.annaFirstName,
      lastName: texts.annaLastName,
      circleId: closeFriends,
    ),
  );
  final like = await repos.facts.create(
    anna.id,
    FactDraft(type: FactType.like, body: texts.annaLike, pinned: true),
  );
  await repos.facts.create(
    anna.id,
    FactDraft(type: FactType.occupation, body: texts.annaJob),
  );
  final birthday = inDays(5);
  final date = await repos.dates.create(
    anna.id,
    DateDraft(
      kind: DateKind.birthday,
      date: StoredDate(birthday.month, birthday.day, year: 1994),
    ),
  );
  // Due today: Anna's Reach out card has a reconnect, so its ⋮ (Postpone)
  // is there for the Reach out part (F-014 change 1).
  await repos.followUps.create(
    anna.id,
    FollowUpDraft(dueDate: day, topics: texts.annaFollowUp),
  );
  await repos.interactions.create(
    anna.id,
    InteractionDraft(medium: Medium.message, occurredAt: daysAgo(10)),
  );

  final maria = await repos.people.create(
    PersonDraft(
      firstName: texts.mariaFirstName,
      displayName: texts.mariaNickname,
      circleId: circleOf(DefaultCircle.family),
    ),
  );
  await repos.interactions.create(
    maria.id,
    InteractionDraft(medium: Medium.call, occurredAt: daysAgo(7)),
  );

  final nikos = await repos.people.create(
    PersonDraft(
      firstName: texts.nikosFirstName,
      circleId: circleOf(DefaultCircle.friends),
    ),
  );
  await repos.interactions.create(
    nikos.id,
    InteractionDraft(medium: Medium.inPerson, occurredAt: daysAgo(12)),
  );

  final leo = await repos.people.create(
    PersonDraft(
      firstName: texts.leoFirstName,
      lastName: texts.leoLastName,
      circleId: circleOf(DefaultCircle.business),
      metWhere: texts.leoMetWhere,
      metOn: inDays(-30),
    ),
  );
  await repos.interactions.create(
    leo.id,
    InteractionDraft(medium: Medium.email, occurredAt: daysAgo(30)),
  );

  return TourSample(
    featuredPersonId: anna.id,
    featuredFactId: like.id,
    featuredDateId: date.id,
    goalCircleId: closeFriends,
  );
}
