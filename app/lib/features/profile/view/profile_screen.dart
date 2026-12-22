import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/settings.dart';
import '../../../data/repositories/app_repository.dart';
import '../../../l10n/loc.dart';
import '../../../notifications/notification_controller.dart';
import '../../../ui/widgets.dart';

/// S9: profile and settings. Language, currency, theme, notifications and
/// reminders are saved on the device (SharedPreferences) and survive restarts.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _confirmReset(BuildContext context, AppRepository repo) async {
    final loc = context.locNow;
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(loc.t('Reset demo data?')),
        content: Text(
          loc.t(
              'The demo groups are created again with their original numbers. Changes you made inside them are lost.'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(loc.t('Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(loc.t('Reset')),
          ),
        ],
      ),
    );
    if (ok == true) {
      await repo.resetDemoData();
      messenger.showSnackBar(SnackBar(content: Text(loc.t('Demo data restored'))));
    }
  }

  Future<void> _chooseCurrency(BuildContext context, String code) async {
    final settings = context.read<SettingsController>();
    final messenger = ScaffoldMessenger.of(context);
    final ok = await settings.setCurrency(code);
    if (!ok) {
      messenger.showSnackBar(SnackBar(
        content: Text(settings.loc
            .t('Exchange rates are unavailable. Check your connection.')),
      ));
    }
  }

  Future<void> _toggleNotifications(BuildContext context, bool on) async {
    final controller = context.read<NotificationController>();
    final messenger = ScaffoldMessenger.of(context);
    final loc = context.locNow;
    if (!on) {
      await controller.disable();
      return;
    }
    if (await controller.enable() == NotifyResult.denied) {
      messenger.showSnackBar(SnackBar(
        content: Text(loc.t(
            'Notifications are blocked. Allow them for Ortak Hesap in the phone or browser settings.')),
      ));
    }
  }

  DropdownMenuItem<ReminderInterval> _intervalItem(
      Loc loc, ReminderInterval i) {
    final label = switch (i) {
      ReminderInterval.off => loc.t('Off'),
      ReminderInterval.daily => loc.t('Every day'),
      ReminderInterval.weekly => loc.t('Every week'),
    };
    return DropdownMenuItem(value: i, child: Text(label));
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<AppRepository>();
    final settings = context.watch<SettingsController>();
    final notifications = context.read<NotificationController>();
    final loc = settings.loc;
    final me = repo.currentUser;
    final t = Theme.of(context).textTheme;
    final s = Theme.of(context).colorScheme;
    final notifyOn = settings.notificationsEnabled;
    return Scaffold(
      appBar: AppBar(
        title: Text(loc.t('Profile')),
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
                ListTile(
                  title: Text(loc.t('Currency')),
                  trailing: DropdownButton<String>(
                    value: settings.currency,
                    underline: const SizedBox.shrink(),
                    items: [
                      for (final c in supportedCurrencies)
                        DropdownMenuItem(
                          value: c.code,
                          child: Text('${c.symbol} ${loc.currencyName(c)}'),
                        ),
                    ],
                    onChanged: (code) {
                      if (code != null) _chooseCurrency(context, code);
                    },
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  title: Text(loc.t('Language')),
                  trailing: DropdownButton<String>(
                    value: settings.language,
                    underline: const SizedBox.shrink(),
                    items: [
                      for (final code in supportedLanguages)
                        DropdownMenuItem(
                            value: code, child: Text(loc.languageName(code))),
                    ],
                    onChanged: (code) {
                      if (code != null) settings.setLanguage(code);
                    },
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  title: Text(loc.t('Theme')),
                  trailing: DropdownButton<ThemeMode>(
                    value: settings.themeMode,
                    underline: const SizedBox.shrink(),
                    items: [
                      DropdownMenuItem(
                          value: ThemeMode.system,
                          child: Text(loc.t('System default'))),
                      DropdownMenuItem(
                          value: ThemeMode.light, child: Text(loc.t('Light'))),
                      DropdownMenuItem(
                          value: ThemeMode.dark, child: Text(loc.t('Dark'))),
                    ],
                    onChanged: (m) {
                      if (m != null) settings.setThemeMode(m);
                    },
                  ),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: Text(loc.t('Notifications')),
                  subtitle: Text(loc.t(
                      'New expenses, payments and members in your groups')),
                  value: notifyOn,
                  onChanged: (on) => _toggleNotifications(context, on),
                ),
                if (notifyOn)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: TextButton.icon(
                        onPressed: notifications.sendTest,
                        icon: const Icon(Icons.notifications_active, size: 18),
                        label: Text(loc.t('Send a test notification')),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(loc.t('Automatic reminders'), style: t.titleMedium),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                for (final kind in ReminderKind.values) ...[
                  ListTile(
                    title: Text(kind == ReminderKind.debt
                        ? loc.t('Debt reminder')
                        : loc.t('Credit reminder')),
                    subtitle: Text(kind == ReminderKind.debt
                        ? loc.t('When you owe money in a group')
                        : loc.t('When friends owe you money')),
                    trailing: DropdownButton<ReminderInterval>(
                      value: settings.reminder(kind),
                      underline: const SizedBox.shrink(),
                      items: [
                        for (final i in ReminderInterval.values)
                          _intervalItem(loc, i),
                      ],
                      onChanged: notifyOn
                          ? (i) {
                              if (i != null) settings.setReminder(kind, i);
                            }
                          : null,
                    ),
                  ),
                  if (kind == ReminderKind.debt) const Divider(height: 1),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
            child: Text(
              !notifyOn
                  ? loc.t('Turn on notifications to use reminders.')
                  : notifications.remindersWorkInBackground
                      ? loc.t('Reminders also appear when the app is closed.')
                      : loc.t('In the browser, reminders appear while the app is open.'),
              style: t.bodySmall?.copyWith(color: s.onSurfaceVariant),
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => _confirmReset(context, repo),
              icon: const Icon(Icons.restart_alt, size: 18),
              label: Text(loc.t('Reset demo data')),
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
              child: Text(loc.t('Sign out')),
            ),
          ),
        ],
      ),
    );
  }
}
