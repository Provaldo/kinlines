import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:kinlines/features/reminders/domain/reminder_rules.dart';

part 'circle.freezed.dart';

/// Circle colors. Names match the design-system accent hues, so the
/// presentation layer maps them 1:1 (`AccentHue.values.byName`).
/// Stored by name (`color_token`), so the order may change.
enum CircleColor { rose, orange, amber, mint, teal, sky, violet, magenta }

/// The circles seeded on first launch (F-002, BR-CIRCLE-05), in order.
enum DefaultCircle {
  closeFriends('close_friends', CircleColor.violet),
  friends('friends', CircleColor.sky),
  family('family', CircleColor.rose),
  romantic('romantic', CircleColor.magenta),
  flirts('flirts', CircleColor.orange),
  business('business', CircleColor.amber),
  acquaintances('acquaintances', CircleColor.teal);

  new(this.key, this.color);

  /// Stable key stored in `default_key` and used for localization.
  final String key;
  final CircleColor color;

  static DefaultCircle? fromKey(String? key) {
    for (final d in values) {
      if (d.key == key) return d;
    }
    return null;
  }
}

/// A category of relationship (glossary). A person belongs to exactly one
/// circle (BR-CIRCLE-01).
@freezed
abstract class Circle with _$Circle {
  const factory({
    required String id,
    required CircleColor color,
    required int sortOrder,

    /// User-given name. `null` for an untouched default circle.
    String? name,

    /// Set for seeded circles (BR-CIRCLE-07).
    DefaultCircle? defaultKey,

    /// Reminder rules for this circle's people (F-007, BR-REM-06).
    @Default(ReminderRules()) ReminderRules reminderRules,

    /// When it was turned off (F-020, BR-CIRCLE-08); null = on.
    DateTime? offAt,

    /// When it was paused (F-020, BR-CIRCLE-09); null = not paused.
    DateTime? pausedAt,
  }) = _Circle;

  const new _();

  /// The name to show: the user's name if set, otherwise the localized
  /// default name (BR-CIRCLE-07).
  String displayName(String Function(DefaultCircle) localizedDefault) =>
      name ?? localizedDefault(defaultKey!);

  /// BR-CIRCLE-08: hidden everywhere but Settings → Circles.
  bool get isOff => offAt != null;

  /// BR-CIRCLE-09: no goal status and no notifications for its people.
  bool get isPaused => pausedAt != null;
}

/// A circle with the number of (non-deleted) people in it.
@freezed
abstract class CircleWithCount with _$CircleWithCount {
  const factory({required Circle circle, required int peopleCount}) =
      _CircleWithCount;
}

/// What a deletion changed, so it can be undone exactly (AC8, AC9).
@freezed
abstract class CircleDeletion with _$CircleDeletion {
  const factory({
    required String circleId,
    @Default(<String>[]) List<String> movedPersonIds,
  }) = _CircleDeletion;
}
