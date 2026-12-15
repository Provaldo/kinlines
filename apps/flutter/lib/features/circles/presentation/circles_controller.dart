import 'package:kinlines/features/circles/data/circles_providers.dart';
import 'package:kinlines/features/circles/domain/circle.dart';
import 'package:kinlines/features/circles/domain/circle_rules.dart';
import 'package:kinlines/features/usage/domain/usage.dart';
import 'package:kinlines/features/usage/presentation/usage_controller.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'circles_controller.g.dart';

/// Circles that are on, in user order with people counts (reactive). An off
/// circle is hidden everywhere but Settings → Circles (BR-CIRCLE-08), so its
/// people find no circle here and show without one.
@riverpod
Stream<List<CircleWithCount>> circles(Ref ref) => ref
    .watch(circlesRepositoryProvider)
    .watchCircles()
    .map(
      (list) => [
        for (final c in list)
          if (!c.circle.isOff) c,
      ],
    );

/// Every circle, off ones included: Settings → Circles only (F-020).
@riverpod
Stream<List<CircleWithCount>> allCircles(Ref ref) =>
    ref.watch(circlesRepositoryProvider).watchCircles();

/// Which circles are off / paused (F-020), for goals and reminders.
typedef CircleStates = ({Set<String> off, Set<String> paused});

@Riverpod(keepAlive: true)
Stream<CircleStates> circleStates(Ref ref) => ref
    .watch(circlesRepositoryProvider)
    .watchCircles()
    .map(
      (list) => (
        off: {
          for (final c in list)
            if (c.circle.isOff) c.circle.id,
        },
        paused: {
          for (final c in list)
            if (c.circle.isPaused) c.circle.id,
        },
      ),
    );

/// Circle actions used by the UI (F-002). Validation of names happens in the
/// UI layer with [validateCircleName], because uniqueness depends on the
/// localized display names.
@Riverpod(keepAlive: true)
class CirclesController extends _$CirclesController {
  @override
  void build() {}

  Future<void> create(String name, CircleColor color) {
    ref.countUsage(UsageKey.settingCircles);
    return ref.read(circlesRepositoryProvider).create(name: name, color: color);
  }

  Future<void> update(
    Circle circle, {
    required String? name,
    required CircleColor color,
  }) async {
    ref.countUsage(UsageKey.settingCircles);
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
    ref.countUsage(UsageKey.settingCircles);
    final reordered = reorderCircles(
      circles,
      oldIndex: oldIndex,
      newIndex: newIndex,
    );
    return ref.read(circlesRepositoryProvider).reorder([
      for (final c in reordered) c.id,
    ]);
  }

  /// BR-CIRCLE-08; throws `LastCircleException` for the last one on.
  Future<void> setOff(String id, {required bool off}) {
    ref.countUsage(UsageKey.settingCircles);
    return ref.read(circlesRepositoryProvider).setOff(id, off: off);
  }

  /// BR-CIRCLE-09.
  Future<void> setPaused(String id, {required bool paused}) {
    ref.countUsage(UsageKey.settingCircles);
    return ref.read(circlesRepositoryProvider).setPaused(id, paused: paused);
  }

  Future<CircleDeletion> delete(String id, {String? moveTo}) {
    ref.countUsage(UsageKey.settingCircles);
    return ref.read(circlesRepositoryProvider).delete(id, moveTo: moveTo);
  }

  Future<void> undoDelete(CircleDeletion deletion) =>
      ref.read(circlesRepositoryProvider).undoDelete(deletion);
}
