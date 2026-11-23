import 'dart:async';
import 'dart:io';

import 'package:alchemist/alchemist.dart';

/// Golden setup (ADR-0011):
/// - CI goldens (text drawn as blocks, OS-independent) are committed and
///   checked everywhere.
/// - Platform goldens (real fonts) are generated locally for visual review
///   only; they are git-ignored because rendering differs per OS.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  final isCi = Platform.environment.containsKey('CI');
  await AlchemistConfig.runWithConfig(
    config: AlchemistConfig(
      platformGoldensConfig: PlatformGoldensConfig(enabled: !isCi),
      // CI goldens are generated on Windows and checked on Linux; anti-aliasing
      // differs by a few pixels (<= 0.01%). 0.05% tolerates that while any
      // real visual change (thousands of pixels) still fails.
      ciGoldensConfig: const CiGoldensConfig(diffThreshold: 0.0005),
    ),
    run: testMain,
  );
}
