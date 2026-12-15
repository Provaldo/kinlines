import 'package:kinlines/core/platform/platform_providers.dart';
import 'package:kinlines/core/utils/clock_provider.dart';
import 'package:kinlines/features/contact_methods/presentation/contact_methods_controller.dart';
import 'package:kinlines/features/goals/presentation/goals_controller.dart';
import 'package:kinlines/features/people/domain/person.dart';
import 'package:kinlines/features/quick_actions/domain/quick_action.dart';
import 'package:kinlines/features/quick_actions/domain/quick_action_links.dart';
import 'package:kinlines/features/quick_actions/domain/quick_action_rules.dart';
import 'package:kinlines/features/settings/presentation/phone_region_controller.dart';
import 'package:kinlines/features/usage/domain/usage.dart';
import 'package:kinlines/features/usage/presentation/usage_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'quick_actions_controller.g.dart';

/// Which actions this phone can open (ADR-0017). Re-checked when the app
/// comes back to the foreground (an app may have been installed).
@Riverpod(keepAlive: true)
Future<Set<QuickActionKind>> installedActions(Ref ref) async {
  final launcher = ref.watch(launcherProvider);
  const links = QuickActionLinks();
  final found = <QuickActionKind>{};
  for (final kind in QuickActionKind.values) {
    if (await launcher.canOpen(links.detect(kind))) found.add(kind);
  }
  return found;
}

/// BR-QA-01: a person's actions, preferred ways first.
@riverpod
List<QuickAction> quickActions(Ref ref, String personId) => availableActions(
  methods: ref.watch(contactMethodsProvider(personId)).value ?? const [],
  installed: ref.watch(installedActionsProvider).value ?? const {},
  region: ref.watch(phoneRegionProvider).value,
  preferred:
      ref.watch(goalStatusesProvider).value?[personId]?.goal?.preferredMedia ??
      const [],
);

/// An action that opened another app, waiting for the user to come back.
class PendingAction {
  const new({
    required this.person,
    required this.kind,
    required this.messenger,
  });

  final Person person;
  final QuickActionKind kind;

  /// The page's messenger, for the "logged" snackbar.
  final ScaffoldMessengerState messenger;
}

/// Opens actions and remembers the last one for "Log this?" (BR-QA-02).
@Riverpod(keepAlive: true)
class QuickActionsController extends _$QuickActionsController {
  PendingAction? _pending;
  DateTime? _launchedAt;
  var _left = false;

  /// How long a launch waits for Circles to really go to the background.
  /// Some apps (Viber when it's already running) pass through a short
  /// "resumed" before their screen shows (ISSUE-011).
  static const leaveWindow = Duration(seconds: 30);

  @override
  void build() {}

  /// Opens [action]'s app. False when nothing could open it.
  Future<bool> launch(
    QuickAction action,
    Person person,
    ScaffoldMessengerState messenger,
  ) async {
    ref.countUsage(UsageKey.quickAction);
    final uri = const QuickActionLinks().open(action.kind, action.target);
    _pending = PendingAction(
      person: person,
      kind: action.kind,
      messenger: messenger,
    );
    _left = false;
    _launchedAt = ref.read(clockProvider).now();
    final opened = await ref.read(launcherProvider).open(uri);
    if (!opened) _pending = null;
    return opened;
  }

  /// The app went to the background (the other app opened).
  void markLeft() {
    if (_pending != null) _left = true;
  }

  /// Back in Circles: the action to ask about, once (AC5). Null if the user
  /// never left the app; a launch that hasn't left yet keeps waiting for
  /// [leaveWindow] (ISSUE-011).
  PendingAction? takeReturned() {
    if (!_left) {
      final at = _launchedAt;
      final waiting =
          at != null &&
          ref.read(clockProvider).now().difference(at) < leaveWindow;
      if (!waiting) _pending = null;
      return null;
    }
    final pending = _pending;
    _pending = null;
    _left = false;
    return pending;
  }
}
