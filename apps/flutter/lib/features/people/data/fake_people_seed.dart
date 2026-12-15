import 'dart:math';

import 'package:kinlines/features/people/domain/people_repository.dart';
import 'package:kinlines/features/people/domain/person.dart';

/// Generated test people for the **dev** build only (F-001 AC15,
/// environments.md). Names are invented combinations, never real contacts.
Future<int> seedFakePeople(
  PeopleRepository repo, {
  required List<String> circleIds,
  int count = 200,
  int seed = 42,
}) async {
  final random = Random(seed);
  T pick<T>(List<T> list) => list[random.nextInt(list.length)];

  for (var i = 0; i < count; i++) {
    final greek = random.nextInt(3) == 0;
    final first = pick(greek ? _greekFirst : _latinFirst);
    final last = random.nextInt(5) == 0
        ? null
        : pick(greek ? _greekLast : _latinLast);
    await repo.create(
      PersonDraft(
        firstName: first,
        lastName: last,
        displayName: random.nextInt(8) == 0 ? first.substring(0, 3) : null,
        notes: random.nextInt(4) == 0 ? pick(_notes) : null,
        circleId: pick(circleIds),
      ),
    );
  }
  return count;
}

const _latinFirst = [
  'Ada',
  'Ben',
  'Chloé',
  'Dario',
  'Elif',
  'Finn',
  'Greta',
  'Hugo',
  'Inès',
  'Jonas',
  'Kaia',
  'Luca',
  'Maya',
  'Noor',
  'Oskar',
  'Paula',
  'Quinn',
  'Rosa',
  'Sami',
  'Tara',
  'Uma',
  'Viktor',
  'Wren',
  'Yara',
  'Zoë',
  'Ádám',
  'Łucja',
];
const _latinLast = [
  'Alder',
  'Brook',
  'Castell',
  'Dunmore',
  'Ekholm',
  'Faraday',
  'Grove',
  'Hollis',
  'Ivers',
  'Jansen',
  'Kowal',
  'Lindqvist',
  'Marlow',
  'Novak',
  'Ortega',
  'Pryce',
  'Rinaldi',
  'Sørensen',
  'Thorne',
  'Vasquez',
  'Weller',
];
const _greekFirst = [
  'Άρτεμις',
  'Βασίλης',
  'Γιώργος',
  'Δανάη',
  'Ελένη',
  'Ζωή',
  'Ηλίας',
  'Θάλεια',
  'Ιάσονας',
  'Κατερίνα',
  'Λευτέρης',
  'Μυρτώ',
  'Νίκος',
  'Ξανθή',
  'Οδυσσέας',
  'Πηνελόπη',
  'Ρένα',
  'Σταύρος',
  'Τάνια',
  'Φοίβος',
  'Χαρά',
];
const _greekLast = [
  'Αλεξίου',
  'Βλάχου',
  'Γεωργίου',
  'Δημητρίου',
  'Ευαγγέλου',
  'Θεοδώρου',
  'Καραλή',
  'Λαμπράκη',
  'Μαυρίδη',
  'Νικολάου',
  'Οικονόμου',
  'Παππά',
  'Ρήγα',
  'Σταμάτη',
  'Τσακίρη',
  'Φωτίου',
  'Χατζή',
];
const _notes = [
  'Met at the climbing gym.',
  'Loves jazz and old films.',
  'Training for a marathon.',
  'Has a new puppy.',
  'Γνωριστήκαμε σε ένα σεμινάριο χορού.',
  'Starting a new job soon.',
];
