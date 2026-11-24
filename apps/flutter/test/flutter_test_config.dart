import 'dart:async';
import 'dart:io';

import 'package:alchemist/alchemist.dart';

/// Golden setup (ADR-0011):
/// - CI goldens (text drawn as blocks) are committed and checked on Linux
///   (CI). They are rendered on Linux too: Windows rounds text edges
///   differently (a full pixel column on small images), so comparing them on
///   Windows would fail or need a tolerance that hides real changes. Update
///   them from CI (testing-howto.md).
/// - Platform goldens (real fonts) are generated locally for visual review
///   only; they are git-ignored because rendering differs per OS.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  final isCi = Platform.environment.containsKey('CI');
  final checkCiGoldens = isCi || Platform.isLinux;
  await AlchemistConfig.runWithConfig(
    config: AlchemistConfig(
      platformGoldensConfig: PlatformGoldensConfig(enabled: !isCi),
      // Linux-to-Linux renders still differ by a few pixels between machines;
      // 0.05% tolerates that while any real visual change still fails.
      ciGoldensConfig: CiGoldensConfig(
        enabled: checkCiGoldens,
        diffThreshold: 0.0005,
      ),
    ),
    run: testMain,
  );
}
