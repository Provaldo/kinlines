import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:kinlines/features/facts/domain/fact.dart';

part 'fact_rules.freezed.dart';

const maxFactBodyLength = 5000;
const maxFactTitleLength = 80;

enum FactError { bodyRequired, tooLong }

@freezed
sealed class FactValidation with _$FactValidation {
  /// [draft] is cleaned: trimmed, empty title as null.
  const factory valid(FactDraft draft) = FactValid;

  const factory invalid(FactError error) = FactInvalid;
}

/// BR-FACT-01: type + non-empty text; optional title; trimmed.
FactValidation validateFact(FactDraft input) {
  final body = input.body.trim();
  final title = input.title?.trim();
  if (body.isEmpty) return const FactValidation.invalid(FactError.bodyRequired);
  if (body.length > maxFactBodyLength ||
      (title?.length ?? 0) > maxFactTitleLength) {
    return const FactValidation.invalid(FactError.tooLong);
  }
  return FactValidation.valid(
    input.copyWith(body: body, title: (title?.isEmpty ?? true) ? null : title),
  );
}

/// BR-FACT-03: Health facts start as sensitive.
bool isSensitiveByDefault(FactType type) => type == FactType.health;

/// BR-FACT-02: pinned first, then type order, newest first within a type.
List<Fact> sortFacts(Iterable<Fact> facts) => [...facts]
  ..sort((a, b) {
    if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
    final byType = a.type.index.compareTo(b.type.index);
    if (byType != 0) return byType;
    return b.createdAt.compareTo(a.createdAt);
  });
