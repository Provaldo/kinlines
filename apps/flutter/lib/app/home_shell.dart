import 'package:circles/core/design_system/design_system.dart';
import 'package:circles/core/l10n/l10n.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Bottom navigation (labels always shown, ADR-0013): Reach out · People ·
/// Upcoming · Settings.
class HomeShell extends StatelessWidget {
  const new({required this.shell, super.key});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      // Own messenger for the tab pages: snackbars then belong to each page's
      // Scaffold, so its + button moves above them instead of being covered
      // (nested Scaffolds only show snackbars in the outermost one).
      body: ScaffoldMessenger(child: shell),
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: (i) =>
            shell.goBranch(i, initialLocation: i == shell.currentIndex),
        destinations: [
          TestId(
            'tab-reach-out',
            child: NavigationDestination(
              icon: const Icon(Icons.waving_hand_outlined),
              selectedIcon: const Icon(Icons.waving_hand_rounded),
              label: l10n.nav_reachOut,
            ),
          ),
          TestId(
            'tab-people',
            child: NavigationDestination(
              icon: const Icon(Icons.people_outline_rounded),
              selectedIcon: const Icon(Icons.people_rounded),
              label: l10n.nav_people,
            ),
          ),
          TestId(
            'tab-upcoming',
            child: NavigationDestination(
              icon: const Icon(Icons.event_outlined),
              selectedIcon: const Icon(Icons.event_rounded),
              label: l10n.nav_upcoming,
            ),
          ),
          TestId(
            'tab-settings',
            child: NavigationDestination(
              icon: const Icon(Icons.settings_outlined),
              selectedIcon: const Icon(Icons.settings_rounded),
              label: l10n.nav_settings,
            ),
          ),
        ],
      ),
    );
  }
}
