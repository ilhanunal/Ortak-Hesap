import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/settings.dart';
import '../../../data/repositories/app_repository.dart';
import '../../../ui/widgets.dart';

/// S9: profile and settings. Theme and notification choices are saved on the
/// device (SharedPreferences) and survive restarts.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _confirmReset(BuildContext context, AppRepository repo) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset demo data?'),
        content: const Text(
          'The demo groups are created again with their original numbers. '
          'Changes you made inside them are lost.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await repo.resetDemoData();
      messenger.showSnackBar(const SnackBar(content: Text('Demo data restored')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<AppRepository>();
    final settings = context.watch<SettingsController>();
    final me = repo.currentUser;
    final t = Theme.of(context).textTheme;
    final s = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        titleTextStyle: t.headlineSmall?.copyWith(color: s.onSurface),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Column(
            children: [
              Avatar(me.name, size: 72, filled: true),
              const SizedBox(height: 8),
              Text(me.name, style: t.titleLarge),
              Text(repo.currentUserEmail,
                  style: t.bodyMedium?.copyWith(color: s.onSurfaceVariant)),
            ],
          ),
          const SizedBox(height: 24),
          Card(
            child: Column(
              children: [
                const ListTile(
                  title: Text('Currency'),
                  trailing: Text('₺ Turkish lira'),
                ),
                const Divider(height: 1),
                const ListTile(
                  title: Text('Language'),
                  trailing: Text('English'),
                ),
                const Divider(height: 1),
                ListTile(
                  title: const Text('Theme'),
                  trailing: DropdownButton<ThemeMode>(
                    value: settings.themeMode,
                    underline: const SizedBox.shrink(),
                    items: const [
                      DropdownMenuItem(
                          value: ThemeMode.system, child: Text('System default')),
                      DropdownMenuItem(
                          value: ThemeMode.light, child: Text('Light')),
                      DropdownMenuItem(
                          value: ThemeMode.dark, child: Text('Dark')),
                    ],
                    onChanged: (m) {
                      if (m != null) settings.setThemeMode(m);
                    },
                  ),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('Notifications'),
                  value: settings.notificationsEnabled,
                  onChanged: settings.setNotifications,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => _confirmReset(context, repo),
              icon: const Icon(Icons.restart_alt, size: 18),
              label: const Text('Reset demo data'),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 48,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: s.error,
                side: BorderSide(color: s.error),
              ),
              onPressed: repo.signOut,
              child: const Text('Sign out'),
            ),
          ),
        ],
      ),
    );
  }
}
