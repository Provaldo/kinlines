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
    ),
    run: testMain,
  );
}
