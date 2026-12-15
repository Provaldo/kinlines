import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/features/tour/domain/tour_parts.dart';

void main() {
  group('tourPartForPath', () {
    test('each tab and a person page has its part', () {
      expect(tourPartForPath('/reach-out'), TourPart.reachOut);
      expect(tourPartForPath('/people'), TourPart.people);
      expect(tourPartForPath('/people/p1'), TourPart.person);
      expect(tourPartForPath('/upcoming'), TourPart.upcoming);
      expect(tourPartForPath('/settings'), TourPart.settings);
    });

    test('pages under them have none', () {
      for (final path in [
        '/people/new',
        '/people/import',
        '/people/my-card',
        '/people/scan',
        '/people/received',
        '/people/p1/edit',
        '/upcoming/plan',
        '/settings/goals',
        '/',
      ]) {
        expect(tourPartForPath(path), isNull, reason: path);
      }
    });
  });

  group('BR-TOUR-01 tourPartToStart', () {
    test('nothing before the intro was seen', () {
      expect(tourPartToStart(seen: {}, path: '/people'), isNull);
      expect(
        tourPartToStart(seen: {TourPart.welcome}, path: '/people'),
        isNull,
      );
    });

    test("after the intro: the page's part, until seen", () {
      final seen = introParts.toSet();
      expect(tourPartToStart(seen: seen, path: '/people'), TourPart.people);
      expect(
        tourPartToStart(seen: {...seen, TourPart.people}, path: '/people'),
        isNull,
      );
      expect(tourPartToStart(seen: seen, path: '/people/new'), isNull);
    });
  });

  group('tour_seen', () {
    test('round trip, unknown keys ignored', () {
      final parts = {TourPart.map, TourPart.welcome, TourPart.person};
      final stored = formatSeenParts(parts);
      expect(stored, 'welcome,map,person');
      expect(parseSeenParts(stored, legacyCompleted: false), parts);
      expect(parseSeenParts('map,later', legacyCompleted: false), {
        TourPart.map,
      });
      expect(parseSeenParts(null, legacyCompleted: false), isEmpty);
    });

    test('AC11: a finished v1 tour is all seen', () {
      expect(
        parseSeenParts(null, legacyCompleted: true),
        TourPart.values.toSet(),
      );
    });
  });
}
