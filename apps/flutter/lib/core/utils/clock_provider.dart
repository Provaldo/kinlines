import 'package:clock/clock.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'clock_provider.g.dart';

/// The only source of "now" for domain/data code. Override in tests with
/// `clockProvider.overrideWithValue(Clock.fixed(...))`.
@Riverpod(keepAlive: true)
Clock clock(Ref ref) => const Clock();
