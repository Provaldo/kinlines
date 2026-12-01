import 'package:freezed_annotation/freezed_annotation.dart';

part 'day_time.freezed.dart';

/// A local wall-clock time of day (hour 0–23, minute 0–59), stored as `HH:MM`.
@freezed
abstract class DayTime with _$DayTime implements Comparable<DayTime> {
  const factory(int hour, int minute) = _DayTime;

  const new _();

  /// `HH:MM` → [DayTime]; null when [s] is null or malformed.
  static DayTime? tryParse(String? s) {
    final parts = s?.split(':');
    if (parts == null || parts.length != 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) {
      return null;
    }
    return DayTime(h, m);
  }

  /// `HH:MM`.
  String format() =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  /// [day] (any calendar day value) at this time, local wall-clock.
  DateTime on(DateTime day) =>
      DateTime(day.year, day.month, day.day, hour, minute);

  @override
  int compareTo(DayTime other) =>
      (hour * 60 + minute).compareTo(other.hour * 60 + other.minute);
}
