import 'package:circles/features/circles/data/circles_providers.dart';
import 'package:circles/features/circles/domain/circle.dart';
import 'package:circles/features/circles/domain/circle_rules.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'circles_controller.g.dart';

/// Active circles in user order with people counts (reactive).
@riverpod
Stream<List<CircleWithCount>> circles(Ref ref) =>
    ref.watch(circlesRepositoryProvider).watchCircles();

/// Circle actions used by the UI (F-002). Validation of names happens in the
/// UI layer with [validateCircleName], because uniqueness depends on the
/// localized display names.
@Riverpod(keepAlive: true)
class CirclesController extends _$CirclesController {
  @override
  void build() {}

  Future<void> create(String name, CircleColor color) =>
      ref.read(circlesRepositoryProvider).create(name: name, color: color);

  Future<void> update(
    Circle circle, {
    required String? name,
    required CircleColor color,
  }) async {
    final repo = ref.read(circlesRepositoryProvider);
    if (name != null && name != circle.name) await repo.rename(circle.id, name);
    if (color != circle.color) await repo.recolor(circle.id, color);
  }

  /// Moves a circle and persists the whole order (BR-CIRCLE-06).
  Future<void> move(
    List<Circle> circles, {
    required int oldIndex,
    required int newIndex,
  }) {
    final reordered = reorderCircles(
      circles,
      oldIndex: oldIndex,
      newIndex: newIndex,
    );
    return ref.read(circlesRepositoryProvider).reorder([
      for (final c in reordered) c.id,
    ]);
  }

  Future<CircleDeletion> delete(String id, {String? moveTo}) =>
      ref.read(circlesRepositoryProvider).delete(id, moveTo: moveTo);

  Future<void> undoDelete(CircleDeletion deletion) =>
      ref.read(circlesRepositoryProvider).undoDelete(deletion);
}
