import 'dart:async';

import 'package:circles/app/app_scroll_behavior.dart';
import 'package:circles/app/flavor.dart';
import 'package:circles/core/design_system/theme/app_theme.dart';
import 'package:circles/core/l10n/l10n.dart';
import 'package:circles/core/logging/app_logger.dart';
import 'package:circles/core/router/app_router.dart';
import 'package:circles/core/router/route_names.dart';
import 'package:circles/features/app_lock/presentation/app_lock_controller.dart';
import 'package:circles/features/app_lock/presentation/app_lock_gate.dart';
import 'package:circles/features/backup/data/backup_providers.dart';
import 'package:circles/features/reminders/presentation/reminders_controller.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class App extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<App> createState() => _AppState();
}

class _AppState extends ConsumerState<App> {
  // F-012: while locked, Android back leaves the app instead of popping the
  // hidden pages under the lock screen.
  late final _backButton = _LockAwareBackButtonDispatcher(
    () => ref.read(appLockProvider).phase != LockPhase.unlocked,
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
          } else {
            router.goNamed(
              RouteNames.person,
              pathParameters: {'personId': value.personId},
            );
          }
        }
      });
    final flavor = ref.watch(flavorProvider);

    return MaterialApp.router(
      routerDelegate: router.routerDelegate,
      routeInformationParser: router.routeInformationParser,
      routeInformationProvider: router.routeInformationProvider,
      backButtonDispatcher: _backButton,
      // F-012: the lock screen covers the whole app (ADR-0020).
      builder: (context, child) =>
          AppLockGate(child: child ?? const SizedBox()),
      scrollBehavior: const AppScrollBehavior(),
      onGenerateTitle: (context) => context.l10n.app_title,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      debugShowCheckedModeBanner: flavor == Flavor.dev,
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
    );
  }
}

class _LockAwareBackButtonDispatcher extends RootBackButtonDispatcher {
  new(this._locked);

  final bool Function() _locked;

  /// Dialogs on the lock screen are closed by `AppLockGate` first.
  @override
  Future<bool> didPopRoute() =>
      _locked() ? SynchronousFuture(false) : super.didPopRoute();
}
