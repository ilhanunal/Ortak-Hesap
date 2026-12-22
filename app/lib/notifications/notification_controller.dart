import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../app/settings.dart';
import '../data/repositories/app_repository.dart';
import '../l10n/loc.dart';
import 'notifier.dart';

/// Result of turning notifications on.
enum NotifyResult { enabled, denied }

/// Decides what is shown, when and in which language:
///
///  * a notification when another member adds an expense, joins or leaves a
///    group, or pays the user back (while the app is running);
///  * automatic debt / credit reminders at the interval chosen in the
///    settings (scheduled by the system on Android, so they also appear when
///    the app is closed; in a browser they appear while the page is open).
class NotificationController {
  NotificationController({
    required this.repo,
    required this.settings,
    required this.notifier,
    DateTime Function()? now,
    this.settle = const Duration(seconds: 5),
  }) : _now = now ?? DateTime.now;

  final AppRepository repo;
  final SettingsController settings;
  final Notifier notifier;
  final DateTime Function() _now;

  /// Waits this long after data changes before judging who owes whom, so the
  /// numbers are complete (expenses arrive a moment after the groups).
  final Duration settle;

  static const _debtId = 9001;
  static const _creditId = 9002;

  StreamSubscription<AppEvent>? _events;
  Timer? _settleTimer;
  Timer? _ticker;
  int _lastId = 0;
  bool _started = false;
  bool _syncing = false;

  /// True when reminders are scheduled by the system and also appear while
  /// the app is closed.
  bool get remindersWorkInBackground => notifier.canSchedule;

  /// Starts listening. Call once, after the widgets that need it exist.
  Future<void> start() async {
    if (_started) return;
    _started = true;
    _events = repo.events.listen(_onEvent);
    repo.addListener(_onDataChanged);
    settings.addListener(_onSettingsChanged);
    // The user may have switched notifications off in the phone's settings.
    if (settings.notificationsEnabled && !await notifier.isAllowed()) {
      await settings.setNotifications(false);
    }
    await _syncReminders();
  }

  void dispose() {
    _events?.cancel();
    _settleTimer?.cancel();
    _ticker?.cancel();
    repo.removeListener(_onDataChanged);
    settings.removeListener(_onSettingsChanged);
  }

  // ------------------------------------------------------------ switching

  /// Turns notifications on after asking the system for permission. Must run
  /// in response to a tap.
  Future<NotifyResult> enable() async {
    final allowed = await notifier.requestPermission();
    if (!allowed) {
      await settings.setNotifications(false);
      return NotifyResult.denied;
    }
    await settings.setNotifications(true);
    return NotifyResult.enabled;
  }

  Future<void> disable() => settings.setNotifications(false);

  /// Shows a sample notification (button in the settings).
  Future<void> sendTest() {
    final l = settings.loc;
    return notifier.show(
      id: _nextId(),
      title: 'Ortak Hesap',
      body: l.t('Notifications are working.'),
    );
  }

  // --------------------------------------------------------------- events

  int _nextId() {
    final fromClock = (_now().millisecondsSinceEpoch ~/ 1000) & 0x1fffffff;
    _lastId = max(_lastId + 1, fromClock);
    return _lastId;
  }

  void _onEvent(AppEvent event) {
    if (!settings.notificationsEnabled || !repo.isSignedIn) return;
    final (title, body) = eventText(event, settings.loc);
    notifier.show(id: _nextId(), title: title, body: body);
  }

  /// Title and text of the notification for [e].
  static (String, String) eventText(AppEvent e, Loc l) {
    final amount = e.amountMinor == null ? '' : l.money(e.amountMinor!);
    final who = e.actorName;
    final body = switch (e.kind) {
      AppEventKind.memberJoined =>
        l.t('{who} joined the group', {'who': who}),
      AppEventKind.memberLeft => l.t('{who} left the group', {'who': who}),
      AppEventKind.expenseAdded => l.t(
          '{who} added “{title}” · {amount}',
          {'who': who, 'title': e.title ?? '', 'amount': amount}),
      AppEventKind.paymentReceived =>
        l.t('{who} paid you {amount}', {'who': who, 'amount': amount}),
      AppEventKind.paymentRecorded => l.t(
          '{who} recorded your payment of {amount} to {other}',
          {'who': who, 'amount': amount, 'other': e.otherName ?? ''}),
    };
    return (e.groupName, body);
  }

  // ------------------------------------------------------------ reminders

  void _onSettingsChanged() => unawaited(_syncReminders());

  void _onDataChanged() {
    if (!_remindersWanted) return;
    _settleTimer?.cancel();
    _settleTimer = Timer(settle, () => unawaited(_syncReminders()));
  }

  bool get _remindersWanted =>
      settings.notificationsEnabled &&
      repo.isSignedIn &&
      ReminderKind.values
          .any((k) => settings.reminder(k) != ReminderInterval.off);

  bool _hasOpenBalance(ReminderKind kind) {
    for (final g in repo.groups) {
      final b = repo.myBalanceOf(g.id);
      if (kind == ReminderKind.debt ? b < 0 : b > 0) return true;
    }
    return false;
  }

  /// Brings the scheduled reminders in line with the settings and balances.
  /// A reminder is only rescheduled when something it depends on changed,
  /// otherwise its countdown would restart every time the app is opened.
  Future<void> _syncReminders() async {
    if (_syncing) return;
    _syncing = true;
    try {
      final on = settings.notificationsEnabled && repo.isSignedIn;
      if (on && repo.isLoading) return; // judge once the data is here
      final l = settings.loc;
      for (final kind in ReminderKind.values) {
        final id = kind == ReminderKind.debt ? _debtId : _creditId;
        final interval = settings.reminder(kind);
        final wanted =
            on && interval != ReminderInterval.off && _hasOpenBalance(kind);
        final saved = settings.scheduledSignature(kind);
        if (!notifier.canSchedule) continue;
        if (!wanted) {
          if (saved != null) {
            await notifier.cancel(id);
            await settings.setScheduledSignature(kind, null);
          }
          continue;
        }
        final signature = '${interval.name}|${l.lang}';
        if (saved == signature) continue;
        await notifier.scheduleRepeating(
          id: id,
          title: reminderTitle(kind, l),
          body: reminderBody(kind, l),
          interval: interval,
        );
        await settings.setScheduledSignature(kind, signature);
      }
      _updateTicker();
    } finally {
      _syncing = false;
    }
  }

  static String reminderTitle(ReminderKind kind, Loc l) => kind ==
          ReminderKind.debt
      ? l.t('Debt reminder')
      : l.t('Credit reminder');

  static String reminderBody(ReminderKind kind, Loc l) => kind ==
          ReminderKind.debt
      ? l.t('You have open debts in your groups. Open Ortak Hesap to see who to pay.')
      : l.t('Friends still owe you money. Open Ortak Hesap to check the balances.');

  // Browsers cannot schedule anything for later, so while the page is open
  // a timer checks once a minute whether a reminder is due.
  void _updateTicker() {
    if (notifier.canSchedule || !_remindersWanted) {
      _ticker?.cancel();
      _ticker = null;
      return;
    }
    _ticker ??= Timer.periodic(const Duration(minutes: 1), (_) => _tick());
  }

  Future<void> _tick() async {
    if (!_remindersWanted || repo.isLoading) return;
    final l = settings.loc;
    final nowMillis = _now().millisecondsSinceEpoch;
    for (final kind in ReminderKind.values) {
      final every = settings.reminder(kind).every;
      if (every == null || !_hasOpenBalance(kind)) continue;
      final last = settings.lastReminderMillis(kind);
      if (last == null) {
        // First time: count from now.
        await settings.setLastReminderMillis(kind, nowMillis);
        continue;
      }
      if (nowMillis - last >= every.inMilliseconds) {
        await settings.setLastReminderMillis(kind, nowMillis);
        await notifier.show(
          id: _nextId(),
          title: reminderTitle(kind, l),
          body: reminderBody(kind, l),
          reminder: true,
        );
      }
    }
  }

  @visibleForTesting
  Future<void> tickForTest() => _tick();
}
