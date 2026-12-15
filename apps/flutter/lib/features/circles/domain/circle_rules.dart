import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:kinlines/core/utils/text_normalize.dart';
import 'package:kinlines/features/circles/domain/circle.dart';

part 'circle_rules.freezed.dart';

/// Longest allowed circle name (keeps chips and pickers readable).
const maxCircleNameLength = 40;

enum CircleNameError { empty, duplicate, tooLong }

@freezed
sealed class CircleNameValidation with _$CircleNameValidation {
  /// [name] is the trimmed name to store.
  const factory valid(String name) = CircleNameValid;

  const factory invalid(CircleNameError error) = CircleNameInvalid;
}

/// BR-CIRCLE-03: required, trimmed, unique among the existing circles'
/// **display** names (so a new "Friends" clashes with the untouched default
/// "Friends"), ignoring case, spacing and accents.
///
/// [existingDisplayNames] maps circle id → name as shown. [excludingId] is the
/// circle being renamed.
CircleNameValidation validateCircleName(
  String input,
  Map<String, String> existingDisplayNames, {
  String? excludingId,
}) {
  final name = input.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (name.isEmpty) return const CircleNameInvalid(CircleNameError.empty);
  if (name.length > maxCircleNameLength) {
    return const CircleNameInvalid(CircleNameError.tooLong);
  }
  final key = normalizeText(name);
  final clash = existingDisplayNames.entries.any(
    (e) => e.key != excludingId && normalizeText(e.value) == key,
  );
  if (clash) return const CircleNameInvalid(CircleNameError.duplicate);
  return CircleNameValid(name);
}

/// BR-CIRCLE-04: at least one circle always exists.
bool canDeleteCircle({required int activeCircleCount}) => activeCircleCount > 1;

/// BR-CIRCLE-08: at least one circle stays on, so [id] can be turned off (or
/// deleted) only while another circle is on.
bool canTurnOff(Iterable<Circle> circles, String id) =>
    circles.any((c) => c.id != id && !c.isOff);

/// BR-CIRCLE-06: moves the circle at [oldIndex] to [newIndex] (final
/// position) and renumbers `sortOrder` 0..n-1.
List<Circle> reorderCircles(
  List<Circle> circles, {
  required int oldIndex,
  required int newIndex,
}) {
  final list = [...circles];
  final moved = list.removeAt(oldIndex);
  list.insert(newIndex, moved);
  return [for (var i = 0; i < list.length; i++) list[i].copyWith(sortOrder: i)];
}

/// BR-CIRCLE-06: a new circle goes last.
int nextSortOrder(List<Circle> circles) => circles.isEmpty
    ? 0
    : circles.map((c) => c.sortOrder).reduce((a, b) => a > b ? a : b) + 1;
