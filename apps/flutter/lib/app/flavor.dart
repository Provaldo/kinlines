import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'flavor.g.dart';

/// Build flavor. See docs/engineering/environments.md.
enum Flavor { dev, prod }

/// The running flavor. Always overridden in `bootstrap()`.
@Riverpod(keepAlive: true)
Flavor flavor(Ref ref) =>
    throw UnimplementedError('flavorProvider must be overridden in bootstrap');
