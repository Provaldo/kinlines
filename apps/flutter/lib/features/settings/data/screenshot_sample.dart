import 'package:kinlines/features/circles/domain/circle.dart';
import 'package:kinlines/features/circles/domain/circles_repository.dart';
import 'package:kinlines/features/contact_methods/domain/contact_method.dart';
import 'package:kinlines/features/contact_methods/domain/contact_methods_repository.dart';
import 'package:kinlines/features/dates/domain/dates_repository.dart';
import 'package:kinlines/features/dates/domain/important_date.dart';
import 'package:kinlines/features/facts/domain/fact.dart';
import 'package:kinlines/features/facts/domain/facts_repository.dart';
import 'package:kinlines/features/follow_ups/domain/follow_up.dart';
import 'package:kinlines/features/follow_ups/domain/follow_ups_repository.dart';
import 'package:kinlines/features/gift_ideas/domain/gift_ideas_repository.dart';
import 'package:kinlines/features/goals/domain/goal_rules.dart';
import 'package:kinlines/features/goals/domain/goals_repository.dart';
import 'package:kinlines/features/interactions/domain/interaction.dart';
import 'package:kinlines/features/interactions/domain/interactions_repository.dart';
import 'package:kinlines/features/people/domain/people_repository.dart';
import 'package:kinlines/features/people/domain/person.dart';

/// The repositories [seedScreenshotSample] writes to.
class ScreenshotRepositories {
  const new({
    required this.circles,
    required this.people,
    required this.facts,
    required this.dates,
    required this.interactions,
    required this.followUps,
    required this.giftIdeas,
    required this.contactMethods,
    required this.goals,
  });

  final CirclesRepository circles;
  final PeopleRepository people;
  final FactsRepository facts;
  final DatesRepository dates;
  final InteractionsRepository interactions;
  final FollowUpsRepository followUps;
  final GiftIdeasRepository giftIdeas;
  final ContactMethodsRepository contactMethods;
  final GoalsRepository goals;
}

/// One invented person for the store screenshots (M9, store-listing.md).
class _Sample {
  const new({
    required this.first,
    required this.circle,
    this.last,
    this.nickname,
    this.lastContactDaysAgo,
    this.medium = Medium.message,
    this.facts = const [],
    this.birthdayInDays,
    this.birthYear,
    this.nameDayInDays,
    this.followUpInDays,
    this.followUpTopics,
    this.gifts = const [],
    this.metWhere,
    this.whatsapp = false,
  });

  final String first;
  final String? last;
  final String? nickname;
  final DefaultCircle circle;
  final int? lastContactDaysAgo;
  final Medium medium;
  final List<(FactType, String)> facts;
  final int? birthdayInDays;
  final int? birthYear;
  final int? nameDayInDays;
  final int? followUpInDays;
  final String? followUpTopics;
  final List<String> gifts;
  final String? metWhere;
  final bool whatsapp;
}

/// **Dev build only.** Invented people with notes, dates, reconnects and
/// gift ideas relative to [now], so every main screen has something
/// real-looking for the store screenshots. Greek names and texts when
/// [greek]. Never real contacts; the phone numbers aren't real ones.
Future<int> seedScreenshotSample(
  ScreenshotRepositories repos, {
  required DateTime now,
  required bool greek,
}) async {
  final circles = (await repos.circles.watchCircles().first)
      .map((c) => c.circle)
      .toList();
  String circleOf(DefaultCircle d) =>
      (circles.where((c) => c.defaultKey == d).firstOrNull ?? circles.first).id;
  final day = DateTime.utc(now.year, now.month, now.day);
  DateTime inDays(int n) => DateTime.utc(day.year, day.month, day.day + n);
  final samples = greek ? _greek : _english;

  for (final (i, s) in samples.indexed) {
    final person = await repos.people.create(
      PersonDraft(
        firstName: s.first,
        lastName: s.last,
        displayName: s.nickname,
        circleId: circleOf(s.circle),
        metWhere: s.metWhere,
        metOn: s.metWhere == null ? null : inDays(-40),
      ),
    );
    for (final (n, (type, body)) in s.facts.indexed) {
      await repos.facts.create(
        person.id,
        FactDraft(type: type, body: body, pinned: n == 0),
      );
    }
    if (s.birthdayInDays case final d?) {
      final b = inDays(d);
      await repos.dates.create(
        person.id,
        DateDraft(
          kind: DateKind.birthday,
          date: StoredDate(b.month, b.day, year: s.birthYear),
        ),
      );
    }
    if (s.nameDayInDays case final d?) {
      final b = inDays(d);
      await repos.dates.create(
        person.id,
        DateDraft(kind: DateKind.nameDay, date: StoredDate(b.month, b.day)),
      );
    }
    if (s.followUpInDays case final d?) {
      await repos.followUps.create(
        person.id,
        FollowUpDraft(dueDate: inDays(d), topics: s.followUpTopics),
      );
    }
    if (s.lastContactDaysAgo case final d?) {
      await repos.interactions.create(
        person.id,
        InteractionDraft(
          medium: s.medium,
          occurredAt: now.toUtc().subtract(Duration(days: d)),
        ),
      );
    }
    for (final g in s.gifts) {
      await repos.giftIdeas.create(person.id, g);
    }
    // +30 69 0000 00xx: not a real subscriber range.
    final phone = '+30690000${(10 + i).toString().padLeft(4, '0')}';
    await repos.contactMethods.saveAll(person.id, [
      ContactMethodDraft(
        kind: ContactKind.phone,
        value: phone,
        isPrimary: true,
      ),
      if (s.whatsapp)
        ContactMethodDraft(kind: ContactKind.whatsapp, value: phone),
    ]);
    // Call and message as their preferred ways, so the cards show the
    // quick action buttons (F-008, F-011).
    if (s.whatsapp) {
      if (defaultGoals[s.circle] case final goal?) {
        await repos.goals.setPersonGoal(
          person.id,
          goal.copyWith(preferredMedia: const [Medium.call, Medium.message]),
        );
      }
    }
  }
  return samples.length;
}

const _english = [
  _Sample(
    first: 'Anna',
    last: 'Clarke',
    circle: DefaultCircle.closeFriends,
    lastContactDaysAgo: 18,
    facts: [
      (FactType.like, 'Jazz, long walks and anything with lemon'),
      (FactType.occupation, 'Architect, working on a library in Porto'),
    ],
    birthdayInDays: 0,
    birthYear: 1993,
    gifts: ['Tickets to the jazz festival', 'A good fountain pen'],
    whatsapp: true,
  ),
  _Sample(
    first: 'Nikos',
    last: 'Petrou',
    circle: DefaultCircle.closeFriends,
    lastContactDaysAgo: 9,
    medium: Medium.inPerson,
    facts: [(FactType.hope, 'Starting his own bakery next spring')],
    followUpInDays: 0,
    followUpTopics: 'Ask how the job interview went',
    whatsapp: true,
  ),
  _Sample(
    first: 'Sofia',
    last: 'Martin',
    circle: DefaultCircle.friends,
    lastContactDaysAgo: 47,
    facts: [
      (FactType.importantInfo, 'Just moved to Lisbon with her dog Pepper'),
    ],
    birthdayInDays: 3,
  ),
  _Sample(
    first: 'Maria',
    nickname: 'Mum',
    circle: DefaultCircle.family,
    lastContactDaysAgo: 3,
    medium: Medium.call,
    facts: [(FactType.like, 'Orchids and crime novels')],
    birthdayInDays: 12,
    birthYear: 1962,
    gifts: ['A new orchid pot'],
  ),
  _Sample(
    first: 'Leo',
    last: 'Clarke',
    circle: DefaultCircle.family,
    lastContactDaysAgo: 14,
    medium: Medium.videoCall,
    facts: [(FactType.education, 'Final year of his engineering degree')],
    followUpInDays: 2,
    followUpTopics: 'Wish him luck before the thesis defence',
  ),
  _Sample(
    first: 'Daniel',
    last: 'Weber',
    circle: DefaultCircle.friends,
    lastContactDaysAgo: 62,
    facts: [(FactType.dream, 'Sailing around the Greek islands')],
    whatsapp: true,
  ),
  _Sample(
    first: 'Chloé',
    last: 'Bernard',
    circle: DefaultCircle.friends,
    lastContactDaysAgo: 21,
    facts: [(FactType.habit, 'Runs every Sunday morning')],
    followUpInDays: 4,
    followUpTopics: 'Coffee after her exam',
    birthdayInDays: 26,
  ),
  _Sample(
    first: 'Sam',
    last: 'Patel',
    circle: DefaultCircle.closeFriends,
    lastContactDaysAgo: 30,
    birthdayInDays: 6,
    birthYear: 1991,
    gifts: ['Board game: Cascadia'],
    whatsapp: true,
  ),
  _Sample(
    first: 'Laura',
    last: 'Kim',
    circle: DefaultCircle.business,
    lastContactDaysAgo: 40,
    medium: Medium.email,
    metWhere: 'Design conference in Berlin',
    followUpInDays: 5,
    followUpTopics: 'Send her the article about design systems',
  ),
  _Sample(
    first: 'Tom',
    last: 'Fischer',
    circle: DefaultCircle.business,
    lastContactDaysAgo: 25,
    medium: Medium.email,
    facts: [(FactType.occupation, 'Product lead at a small travel startup')],
  ),
];

const _greek = [
  _Sample(
    first: 'Άννα',
    last: 'Παπαδάκη',
    circle: DefaultCircle.closeFriends,
    lastContactDaysAgo: 18,
    facts: [
      (FactType.like, 'Τζαζ, μεγάλες βόλτες και ό,τι έχει λεμόνι'),
      (FactType.occupation, 'Αρχιτέκτονας, σχεδιάζει μια βιβλιοθήκη στο Πόρτο'),
    ],
    birthdayInDays: 0,
    birthYear: 1993,
    gifts: ['Εισιτήρια για το φεστιβάλ τζαζ', 'Μια καλή πένα'],
    whatsapp: true,
  ),
  _Sample(
    first: 'Νίκος',
    last: 'Πέτρου',
    circle: DefaultCircle.closeFriends,
    lastContactDaysAgo: 9,
    medium: Medium.inPerson,
    facts: [(FactType.hope, 'Ανοίγει τον δικό του φούρνο την άνοιξη')],
    followUpInDays: 0,
    followUpTopics: 'Ρώτα πώς πήγε η συνέντευξη',
    whatsapp: true,
  ),
  _Sample(
    first: 'Σοφία',
    last: 'Ιωάννου',
    circle: DefaultCircle.friends,
    lastContactDaysAgo: 47,
    facts: [
      (
        FactType.importantInfo,
        'Μόλις μετακόμισε στη Λισαβόνα με τον σκύλο της',
      ),
    ],
    nameDayInDays: 3,
  ),
  _Sample(
    first: 'Μαρία',
    nickname: 'Μαμά',
    circle: DefaultCircle.family,
    lastContactDaysAgo: 3,
    medium: Medium.call,
    facts: [(FactType.like, 'Ορχιδέες και αστυνομικά μυθιστορήματα')],
    birthdayInDays: 12,
    birthYear: 1962,
    gifts: ['Καινούργια γλάστρα για ορχιδέα'],
  ),
  _Sample(
    first: 'Γιώργος',
    last: 'Παπαδάκης',
    circle: DefaultCircle.family,
    lastContactDaysAgo: 14,
    medium: Medium.videoCall,
    facts: [(FactType.education, 'Τελευταίο έτος στο Πολυτεχνείο')],
    followUpInDays: 2,
    followUpTopics:
        'Ευχήσου καλή επιτυχία πριν την παρουσίαση της διπλωματικής',
  ),
  _Sample(
    first: 'Δημήτρης',
    last: 'Αλεξίου',
    circle: DefaultCircle.friends,
    lastContactDaysAgo: 62,
    facts: [(FactType.dream, 'Να γυρίσει τις Κυκλάδες με ιστιοπλοΐα')],
    whatsapp: true,
  ),
  _Sample(
    first: 'Ελένη',
    last: 'Κωνσταντίνου',
    circle: DefaultCircle.friends,
    lastContactDaysAgo: 21,
    facts: [(FactType.habit, 'Τρέχει κάθε Κυριακή πρωί')],
    followUpInDays: 4,
    followUpTopics: 'Καφές μετά την εξεταστική της',
    nameDayInDays: 26,
  ),
  _Sample(
    first: 'Κώστας',
    last: 'Ραφαηλίδης',
    circle: DefaultCircle.closeFriends,
    lastContactDaysAgo: 30,
    birthdayInDays: 6,
    birthYear: 1991,
    gifts: ['Επιτραπέζιο: Cascadia'],
    whatsapp: true,
  ),
  _Sample(
    first: 'Κατερίνα',
    last: 'Μαυρίδη',
    circle: DefaultCircle.business,
    lastContactDaysAgo: 40,
    medium: Medium.email,
    metWhere: 'Συνέδριο σχεδιασμού στο Βερολίνο',
    followUpInDays: 5,
    followUpTopics: 'Στείλε της το άρθρο για τα design systems',
  ),
  _Sample(
    first: 'Παύλος',
    last: 'Νικολάου',
    circle: DefaultCircle.business,
    lastContactDaysAgo: 25,
    medium: Medium.email,
    facts: [
      (FactType.occupation, 'Product lead σε μια μικρή εταιρεία ταξιδιών'),
    ],
  ),
];
