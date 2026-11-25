import 'dart:async';

import 'package:circles/core/logging/app_logger.dart';
import 'package:circles/features/tour/data/tour_providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'tour_controller.g.dart';

enum TourPhase {
  /// The setting isn't read yet.
  checking,
  off,
  running,
}

/// The onboarding tour (F-014): whether it runs, and starting / ending it.
@Riverpod(keepAlive: true)
class Tour extends _$Tour {
  @override
  TourPhase build() {
    unawaited(_load());
    return TourPhase.checking;
  }

  /// BR-TOUR-01: starts by itself until it was finished or skipped once.
  Future<void> _load() async {
    // Never set state while build() is still running.
    await Future<void>.value();
    try {
      final done = await ref.read(tourRepositoryProvider).isCompleted();
      state = done ? TourPhase.off : TourPhase.running;
    } on Object catch (e, s) {
      AppLogger.error(
        'tour: reading the setting failed',
        error: e,
        stackTrace: s,
      );
      state = TourPhase.off;
    }
  }

  /// Settings → Take the tour (AC5).
  void start() => state = TourPhase.running;

  /// Done or a confirmed Skip (AC1).
  Future<void> finish() async {
    state = TourPhase.off;
    try {
      await ref.read(tourRepositoryProvider).markCompleted();
    } on Object catch (e, s) {
      AppLogger.error(
        'tour: saving the setting failed',
        error: e,
        stackTrace: s,
      );
    }
  }
}
