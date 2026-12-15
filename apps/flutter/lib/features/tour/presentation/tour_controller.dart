import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:kinlines/core/logging/app_logger.dart';
import 'package:kinlines/features/tour/data/tour_providers.dart';
import 'package:kinlines/features/tour/domain/tour_parts.dart';
import 'package:kinlines/features/usage/domain/usage.dart';
import 'package:kinlines/features/usage/presentation/usage_controller.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'tour_controller.g.dart';

enum TourPhase {
  /// The setting isn't read yet.
  checking,
  off,
  running,
}

/// Whether a tour runs, and which parts (in order).
@immutable
class TourState {
  const new(this.phase, [this.parts = const []]);

  final TourPhase phase;

  /// The parts of the running tour; empty unless [phase] is running.
  final List<TourPart> parts;

  bool get covers => phase != TourPhase.off;

  @override
  bool operator ==(Object other) =>
      other is TourState &&
      other.phase == phase &&
      listEquals(other.parts, parts);

  @override
  int get hashCode => Object.hash(phase, Object.hashAll(parts));
}

/// The onboarding tour (F-014 change 1): which parts run, starting and
/// ending them (BR-TOUR-01).
@Riverpod(keepAlive: true)
class Tour extends _$Tour {
  /// Seen parts, once read.
  Set<TourPart>? _seen;

  @override
  TourState build() {
    unawaited(_load());
    return const TourState(TourPhase.checking);
  }

  /// Parts A + B start by themselves until seen (AC8).
  Future<void> _load() async {
    // Never set state while build() is still running.
    await Future<void>.value();
    try {
      final seen = await ref.read(tourRepositoryProvider).seen();
      _seen = seen;
      state = seen.containsAll(introParts)
          ? const TourState(TourPhase.off)
          : const TourState(TourPhase.running, introParts);
    } on Object catch (e, s) {
      AppLogger.error(
        'tour: reading the setting failed',
        error: e,
        stackTrace: s,
      );
      _seen = TourPart.values.toSet(); // never trap the user in tours
      state = const TourState(TourPhase.off);
    }
  }

  /// A page of the real app opened: its part starts the first time (AC9).
  void pageOpened(String path) {
    final seen = _seen;
    if (seen == null || state.phase != TourPhase.off) return;
    final part = tourPartToStart(seen: seen, path: path);
    if (part != null) state = TourState(TourPhase.running, [part]);
  }

  /// Settings → Take the tour → a part, or the whole tour (AC10).
  void replay(List<TourPart> parts) {
    if (parts.isEmpty) return;
    ref.countUsage(UsageKey.tourReplayed);
    state = TourState(TourPhase.running, parts);
  }

  /// Done or a confirmed Skip: the running parts are seen.
  Future<void> finish() async {
    final parts = state.parts;
    state = const TourState(TourPhase.off);
    _seen = {...?_seen, ...parts};
    try {
      await ref.read(tourRepositoryProvider).markSeen(parts);
    } on Object catch (e, s) {
      AppLogger.error(
        'tour: saving the setting failed',
        error: e,
        stackTrace: s,
      );
    }
  }
}
