import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/features/facts/domain/fact.dart';
import 'package:kinlines/features/important_people/domain/person_link.dart';
import 'package:material_ui/material_ui.dart';

extension FactTypeUi on FactType {
  IconData get icon => switch (this) {
    FactType.nickname => Icons.badge_outlined,
    FactType.insideJoke => Icons.sentiment_very_satisfied_outlined,
    FactType.occupation => Icons.work_outline_rounded,
    FactType.education => Icons.school_outlined,
    FactType.dream => Icons.auto_awesome_outlined,
    FactType.fear => Icons.sentiment_dissatisfied_outlined,
    FactType.hope => Icons.wb_sunny_outlined,
    FactType.habit => Icons.repeat_rounded,
    FactType.like => Icons.thumb_up_outlined,
    FactType.dislike => Icons.thumb_down_outlined,
    FactType.health => Icons.healing_outlined,
    FactType.importantInfo => Icons.priority_high_rounded,
    FactType.other => Icons.notes_rounded,
  };

  String label(BuildContext context) {
    final l = context.l10n;
    return switch (this) {
      FactType.nickname => l.factType_nickname,
      FactType.insideJoke => l.factType_insideJoke,
      FactType.occupation => l.factType_occupation,
      FactType.education => l.factType_education,
      FactType.dream => l.factType_dream,
      FactType.fear => l.factType_fear,
      FactType.hope => l.factType_hope,
      FactType.habit => l.factType_habit,
      FactType.like => l.factType_like,
      FactType.dislike => l.factType_dislike,
      FactType.health => l.factType_health,
      FactType.importantInfo => l.factType_importantInfo,
      FactType.other => l.factType_other,
    };
  }
}

extension RelationUi on Relation {
  String label(BuildContext context) {
    final l = context.l10n;
    return switch (this) {
      Relation.partner => l.relation_partner,
      Relation.parent => l.relation_parent,
      Relation.child => l.relation_child,
      Relation.sibling => l.relation_sibling,
      Relation.friend => l.relation_friend,
      Relation.colleague => l.relation_colleague,
      Relation.boss => l.relation_boss,
      Relation.employee => l.relation_employee,
      Relation.pet => l.relation_pet,
      Relation.other => l.relation_other,
    };
  }
}
