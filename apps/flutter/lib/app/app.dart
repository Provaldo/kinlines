import 'package:circles/app/flavor.dart';
import 'package:circles/core/design_system/theme/app_theme.dart';
import 'package:circles/core/l10n/l10n.dart';
import 'package:circles/core/router/app_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class App extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final flavor = ref.watch(flavorProvider);

    return MaterialApp.router(
      routerConfig: router,
      onGenerateTitle: (context) => context.l10n.app_title,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      debugShowCheckedModeBanner: flavor == Flavor.dev,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
    );
  }
}
