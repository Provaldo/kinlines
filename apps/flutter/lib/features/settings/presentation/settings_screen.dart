import 'package:circles/core/design_system/design_system.dart';
import 'package:circles/core/l10n/l10n.dart';
import 'package:circles/core/router/route_names.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Settings tab. Test id: `screen-settings`.
class SettingsScreen extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return TestId(
      'screen-settings',
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.settings_title)),
        body: ListView(
          children: [
            TestId(
              'settings-circles',
              child: ListTile(
                leading: const Icon(Icons.bubble_chart_outlined),
                title: Text(l10n.settings_circles),
                subtitle: Text(l10n.settings_circlesSubtitle),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.goNamed(RouteNames.circles),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
