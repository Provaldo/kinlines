import 'dart:convert';

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:kinlines/features/interactions/domain/interaction.dart';

part 'goal.freezed.dart';

/// The period of a goal (BR-GOAL-01). Stored by [key].
enum CadencePeriod {
  week('week', 7),
  month('month', 30),
  quarter('quarter', 91),
  year('year', 365);

  new(this.key, this.days);

  final String key;
  final int days;

  static CadencePeriod fromKey(String key) =>
      values.firstWhere((p) => p.key == key, orElse: () => CadencePeriod.month);
}

/// Smallest and largest `n` of "n per period" (F-008).
const minGoalCount = 1;
const maxGoalCount = 10;

/// How often to be in touch (F-008, data-model.md `CommunicationGoal`).
/// On a person, `enabled: false` means "No goal" (BR-GOAL-02).
@freezed
abstract class CommunicationGoal with _$CommunicationGoal {
  const factory({
    required int count,
    required CadencePeriod period,
    @Default(<Medium>[]) List<Medium> preferredMedia,
    @Default(true) bool enabled,
  }) = _CommunicationGoal;

  const new _();

  bool get valid => count >= minGoalCount && count <= maxGoalCount;
}

/// `["call","in_person"]`.
String encodeMedia(List<Medium> media) =>
    jsonEncode([for (final m in media) m.key]);

List<Medium> decodeMedia(String json) => [
  for (final k in jsonDecode(json) as List) Medium.fromKey(k as String),
];
