import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/features/circles/domain/circle.dart';
import 'package:kinlines/features/circles/domain/circle_rules.dart';

Circle _circle(String id, {String? name, DefaultCircle? def, int order = 0}) =>
    Circle(
      id: id,
      name: name,
      defaultKey: def,
      color: CircleColor.sky,
      sortOrder: order,
    );

void main() {
  group('BR-CIRCLE-05 default circles', () {
    test('seven defaults in the approved order and colors', () {
      expect(DefaultCircle.values.map((d) => (d.key, d.color)), [
        ('close_friends', CircleColor.violet),
        ('friends', CircleColor.sky),
        ('family', CircleColor.rose),
        ('romantic', CircleColor.magenta),
        ('flirts', CircleColor.orange),
        ('business', CircleColor.amber),
        ('acquaintances', CircleColor.teal),
      ]);
    });

    test('fromKey round-trips and rejects unknown keys', () {
      for (final d in DefaultCircle.values) {
        expect(DefaultCircle.fromKey(d.key), d);
      }
      expect(DefaultCircle.fromKey('nope'), isNull);
    });
  });

  group('BR-CIRCLE-03 name validation', () {
    // Display names as the UI shows them (defaults already localized).
    final existing = {'c1': 'Friends', 'c2': 'Família'};

    test('accepts a new unique name and returns it trimmed', () {
      expect(
        validateCircleName('  Dance crew ', existing),
        const CircleNameValid('Dance crew'),
      );
    });

    test('rejects empty and whitespace-only names', () {
      expect(
        validateCircleName('', existing),
        const CircleNameInvalid(CircleNameError.empty),
      );
      expect(
        validateCircleName('   ', existing),
        const CircleNameInvalid(CircleNameError.empty),
      );
    });

    test('rejects duplicates ignoring case, spaces and accents', () {
      for (final dup in [' friends ', 'FRIENDS', 'familia', 'FAMÍLIA']) {
        expect(
          validateCircleName(dup, existing),
          const CircleNameInvalid(CircleNameError.duplicate),
          reason: dup,
        );
      }
    });

    test('renaming a circle to its own name (any case) is allowed', () {
      expect(
        validateCircleName('FRIENDS', existing, excludingId: 'c1'),
        const CircleNameValid('FRIENDS'),
      );
    });

    test('rejects names longer than the maximum', () {
      expect(
        validateCircleName('x' * (maxCircleNameLength + 1), existing),
        const CircleNameInvalid(CircleNameError.tooLong),
      );
    });
  });

  group('BR-CIRCLE-04 deletion', () {
    test('the last circle cannot be deleted', () {
      expect(canDeleteCircle(activeCircleCount: 1), isFalse);
      expect(canDeleteCircle(activeCircleCount: 2), isTrue);
    });
  });

  group('BR-CIRCLE-06 ordering', () {
    final a = _circle('a');
    final b = _circle('b', order: 1);
    final c = _circle('c', order: 2);

    test('moving C above A gives C, A, B with sort orders 0..n', () {
      final result = reorderCircles([a, b, c], oldIndex: 2, newIndex: 0);
      expect(result.map((x) => x.id), ['c', 'a', 'b']);
      expect(result.map((x) => x.sortOrder), [0, 1, 2]);
    });

    test('moving A to the end gives B, C, A', () {
      final result = reorderCircles([a, b, c], oldIndex: 0, newIndex: 2);
      expect(result.map((x) => x.id), ['b', 'c', 'a']);
    });

    test('a new circle goes last', () {
      expect(nextSortOrder([a, c]), 3);
      expect(nextSortOrder([]), 0);
    });
  });

  group('BR-CIRCLE-07 display name', () {
    test('untouched default uses the localized name', () {
      final c = _circle('x', def: DefaultCircle.family);
      expect(c.displayName((d) => 'L10N:${d.key}'), 'L10N:family');
    });

    test('a renamed default uses the user name', () {
      final c = _circle('x', name: 'Οικογένεια', def: DefaultCircle.family);
      expect(c.displayName((d) => 'L10N:${d.key}'), 'Οικογένεια');
    });

    test('a custom circle uses its name', () {
      final c = _circle('x', name: 'Dance');
      expect(c.displayName((d) => 'unused'), 'Dance');
    });
  });

  group('BR-CIRCLE-08 at least one circle stays on', () {
    Circle c(String id, {bool off = false}) => Circle(
      id: id,
      color: CircleColor.sky,
      sortOrder: 0,
      name: id,
      offAt: off ? DateTime.utc(2027) : null,
    );

    test('can turn off while another is on', () {
      expect(canTurnOff([c('a'), c('b')], 'a'), isTrue);
    });

    test('not the last one on', () {
      expect(canTurnOff([c('a'), c('b', off: true)], 'a'), isFalse);
    });
  });
}
