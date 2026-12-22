import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kinlines/app/app_scroll_behavior.dart';
import 'package:kinlines/app/flavor.dart';
import 'package:kinlines/core/design_system/theme/app_theme.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/core/logging/app_logger.dart';
import 'package:kinlines/core/router/app_router.dart';
import 'package:kinlines/core/router/route_names.dart';
import 'package:kinlines/features/app_lock/presentation/app_lock_controller.dart';
import 'package:kinlines/features/app_lock/presentation/app_lock_gate.dart';
import 'package:kinlines/features/backup/data/backup_providers.dart';
import 'package:kinlines/features/reminders/presentation/reminders_controller.dart';
import 'package:kinlines/features/settings/presentation/appearance_controller.dart';
import 'package:kinlines/features/settings/presentation/language_controller.dart';
import 'package:kinlines/features/tour/presentation/tour_controller.dart';
import 'package:kinlines/features/tour/presentation/tour_gate.dart';
import 'package:material_ui/material_ui.dart';

/// Set only by the `ios-screenshots` Codemagic workflow.
const _storeScreenshots = bool.fromEnvironment('STORE_SCREENSHOTS');

class App extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<App> createState() => _AppState();
}

class _AppState extends ConsumerState<App> {
  // F-012: while locked, Android back leaves the app instead of popping the
  // hidden pages under the lock screen. F-014: during the tour the tour gate
  // handles back (Skip), not the hidden app.
  late final _backButton = _LockAwareBackButtonDispatcher(
    () =>
        ref.read(appLockProvider).phase != LockPhase.unlocked ||
        ref.read(tourProvider).covers,
  );

  @override
  void initState() {
    super.initState();
    // BR-BACKUP-02: no backup copy survives a killed app.
    unawaited(ref.read(backupServiceProvider).cleanUp());
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    // Keeps notifications in sync with the data (BR-REM-05).
    ref
      ..listen(reminderSyncProvider, (_, next) {
        if (next case AsyncError(:final error)) {
          AppLogger.error('reminders: sync failed', error: error);
        }
      })
      // AC6: a tapped notification opens the person.
      ..listen(notificationOpensProvider, (_, next) {
        if (next case AsyncData(:final value)) {
          if (value.personId == reachOutPayload) {
            router.goNamed(RouteNames.reachOut); // daily summary (F-009 AC8)
          } else if (value.personId == weeklyPlanPayload) {
            router.goNamed(RouteNames.weeklyPlan); // F-016 AC2
          } else {
            router.goNamed(
              RouteNames.person,
              pathParameters: {'personId': value.personId},
            );
          }
        }
      });
    final flavor = ref.watch(flavorProvider);
    final colorTheme = ref.watch(appColorThemeProvider);

    return MaterialApp.router(
      routerDelegate: router.routerDelegate,
      routeInformationParser: router.routeInformationParser,
      routeInformationProvider: router.routeInformationProvider,
      backButtonDispatcher: _backButton,
      // F-012: the lock screen covers the whole app (ADR-0020), including
      // the onboarding tour (F-014, ADR-0022).
      builder: (context, child) =>
          AppLockGate(child: TourGate(child: child ?? const SizedBox())),
      scrollBehavior: const AppScrollBehavior(),
      onGenerateTitle: (context) => context.l10n.app_title,
      // F-026: the colour theme and light / dark / system from Settings.
      theme: AppTheme.light(colorTheme),
      darkTheme: AppTheme.dark(colorTheme),
      themeMode: ref.watch(appThemeModeProvider),
      // The App Store screenshots come from a dev debug build on the iOS
      // simulator (no release mode there), built with
      // --dart-define=STORE_SCREENSHOTS=true to hide the DEBUG ribbon.
      debugShowCheckedModeBanner: flavor == Flavor.dev && !_storeScreenshots,
      // ADR-0014: the language picked in Settings, else the phone's.
      locale: ref.watch(appLocaleSettingProvider),
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
    );
  }
}

class _LockAwareBackButtonDispatcher extends RootBackButtonDispatcher {
  new(this._covered);

  /// The lock screen or the tour covers the app.
  final bool Function() _covered;

  /// Dialogs on the lock screen are closed by `AppLockGate` first; the tour's
  /// Skip by `TourGate`.
  @override
  Future<bool> didPopRoute() =>
      _covered() ? SynchronousFuture(false) : super.didPopRoute();
}
