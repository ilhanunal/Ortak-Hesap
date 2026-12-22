import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/loc.dart';

/// Bottom navigation (Groups, Activity, Profile) around the three tab roots.
class ShellScaffold extends StatelessWidget {
  const ShellScaffold({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (i) => navigationShell.goBranch(
          i,
          initialLocation: i == navigationShell.currentIndex,
        ),
        destinations: [
          NavigationDestination(
              icon: const Icon(Icons.group), label: context.tr('Groups')),
          NavigationDestination(
              icon: const Icon(Icons.history), label: context.tr('Activity')),
          NavigationDestination(
              icon: const Icon(Icons.person), label: context.tr('Profile')),
        ],
      ),
    );
  }
}
