import 'package:circles/app/app_scroll_behavior.dart';
import 'package:circles/app/flavor.dart';
import 'package:circles/core/design_system/theme/app_theme.dart';
import 'package:circles/core/l10n/l10n.dart';
import 'package:circles/core/logging/app_logger.dart';
import 'package:circles/core/router/app_router.dart';
import 'package:circles/core/router/route_names.dart';
import 'package:circles/features/reminders/presentation/reminders_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class App extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
      routerConfig: router,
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
