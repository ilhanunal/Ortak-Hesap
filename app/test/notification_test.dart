import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ortak_hesap/app/settings.dart';
import 'package:ortak_hesap/data/local/state_store.dart';
import 'package:ortak_hesap/data/models/models.dart';
import 'package:ortak_hesap/data/rates/rates_repository.dart';
import 'package:ortak_hesap/data/repositories/app_repository.dart';
import 'package:ortak_hesap/data/repositories/local_repository.dart';
import 'package:ortak_hesap/l10n/loc.dart';
import 'package:ortak_hesap/main.dart';
import 'package:ortak_hesap/notifications/notification_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

/// A repository whose events the test can trigger.
class _EventRepo extends LocalRepository {
  _EventRepo({super.signedIn = true});
  final controller = StreamController<AppEvent>.broadcast();

  @override
  Stream<AppEvent> get events => controller.stream;
}

Future<SettingsController> _settings([Map<String, Object> prefs = const {}]) {
  SharedPreferences.setMockInitialValues(prefs);
  return SettingsController.load();
}

Future<void> _flush() => Future<void>.delayed(Duration.zero);

const _expense = AppEvent(
  kind: AppEventKind.expenseAdded,
  groupId: 'flat',
  groupName: 'Flat 4B',
  actorName: 'Ayşe',
  title: 'Pizza',
  amountMinor: 22000,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('texts', () {
    test('each kind of event has a readable English and Turkish text', () {
      const en = Loc();
      const tr = Loc(lang: 'tr');
      String body(AppEvent e, Loc l) => NotificationController.eventText(e, l).$2;
      AppEvent event(AppEventKind kind) => AppEvent(
            kind: kind,
            groupId: 'g',
            groupName: 'Flat 4B',
            actorName: 'Ayşe',
            otherName: 'Mert',
            title: 'Pizza',
            amountMinor: 5000,
          );
      expect(NotificationController.eventText(_expense, en).$1, 'Flat 4B');
      expect(body(_expense, en), 'Ayşe added “Pizza” · ₺220.00');
      expect(body(_expense, tr), 'Ayşe “Pizza” harcamasını ekledi · ₺220,00');
      expect(body(event(AppEventKind.memberJoined), en), 'Ayşe joined the group');
      expect(body(event(AppEventKind.memberJoined), tr), 'Ayşe gruba katıldı');
      expect(body(event(AppEventKind.memberLeft), en), 'Ayşe left the group');
      expect(body(event(AppEventKind.paymentReceived), en),
          'Ayşe paid you ₺50.00');
      expect(body(event(AppEventKind.paymentReceived), tr),
          'Ayşe sana ₺50,00 ödedi');
      expect(body(event(AppEventKind.paymentRecorded), en),
          'Ayşe recorded your payment of ₺50.00 to Mert');
    });

    test('amounts are shown in the chosen currency', () {
      const usd = Loc(currency: 'USD', rate: 0.02);
      expect(NotificationController.eventText(_expense, usd).$2,
          r'Ayşe added “Pizza” · $4.40');
    });
  });

  group('events', () {
    test('are shown only while notifications are on', () async {
      final settings = await _settings({'notify_enabled': true});
      final repo = _EventRepo();
      final notifier = FakeNotifier(allowed: true);
      final controller = NotificationController(
          repo: repo, settings: settings, notifier: notifier);
      await controller.start();

      repo.controller.add(_expense);
      await _flush();
      expect(notifier.shown, hasLength(1));
      expect(notifier.shown.single.title, 'Flat 4B');
      expect(notifier.shown.single.body, contains('Pizza'));

      await settings.setNotifications(false);
      repo.controller.add(_expense);
      await _flush();
      expect(notifier.shown, hasLength(1));
      controller.dispose();
    });

    test('are not shown to a signed-out user', () async {
      final settings = await _settings({'notify_enabled': true});
      final repo = _EventRepo(signedIn: false);
      final notifier = FakeNotifier(allowed: true);
      final controller = NotificationController(
          repo: repo, settings: settings, notifier: notifier);
      await controller.start();
      repo.controller.add(_expense);
      await _flush();
      expect(notifier.shown, isEmpty);
      controller.dispose();
    });

    test('several in a row get different ids', () async {
      final settings = await _settings({'notify_enabled': true});
      final repo = _EventRepo();
      final notifier = FakeNotifier(allowed: true);
      final controller = NotificationController(
          repo: repo, settings: settings, notifier: notifier);
      await controller.start();
      for (var i = 0; i < 3; i++) {
        repo.controller.add(_expense);
      }
      await _flush();
      expect(notifier.shown.map((n) => n.id).toSet(), hasLength(3));
      controller.dispose();
    });
  });

  group('permission', () {
    test('switching on asks the system and keeps the answer', () async {
      final settings = await _settings();
      final notifier = FakeNotifier(grants: true);
      final controller = NotificationController(
          repo: _EventRepo(), settings: settings, notifier: notifier);
      expect(settings.notificationsEnabled, isFalse);
      expect(await controller.enable(), NotifyResult.enabled);
      expect(settings.notificationsEnabled, isTrue);
      expect(notifier.permissionRequests, 1);
      await controller.disable();
      expect(settings.notificationsEnabled, isFalse);
    });

    test('a refusal leaves notifications off', () async {
      final settings = await _settings();
      final notifier = FakeNotifier(grants: false);
      final controller = NotificationController(
          repo: _EventRepo(), settings: settings, notifier: notifier);
      expect(await controller.enable(), NotifyResult.denied);
      expect(settings.notificationsEnabled, isFalse);
    });

    test('blocked later in the phone settings switches them off at start',
        () async {
      final settings = await _settings({'notify_enabled': true});
      final controller = NotificationController(
          repo: _EventRepo(),
          settings: settings,
          notifier: FakeNotifier(allowed: false));
      await controller.start();
      expect(settings.notificationsEnabled, isFalse);
      controller.dispose();
    });
  });

  group('reminders (Android: scheduled by the system)', () {
    // Demo data: Flat 4B +120 (you are owed), Eskişehir Trip -50 (you owe).
    test('are scheduled once and follow the settings', () async {
      final settings = await _settings({
        'notify_enabled': true,
        'remind_debt': 'weekly',
        'remind_credit': 'daily',
      });
      final notifier = FakeNotifier(allowed: true);
      final controller = NotificationController(
          repo: LocalRepository(signedIn: true),
          settings: settings,
          notifier: notifier);
      await controller.start();

      expect(notifier.scheduled, hasLength(2));
      final debt = notifier.scheduled.firstWhere((s) => s.id == 9001);
      expect(debt.interval, ReminderInterval.weekly);
      expect(debt.title, 'Debt reminder');
      final credit = notifier.scheduled.firstWhere((s) => s.id == 9002);
      expect(credit.interval, ReminderInterval.daily);

      // Nothing changed: the countdown must not restart.
      await settings.setThemeMode(ThemeMode.dark);
      await _flush();
      expect(notifier.scheduled, hasLength(2));

      // Another interval replaces the schedule.
      await settings.setReminder(ReminderKind.debt, ReminderInterval.daily);
      await _flush();
      expect(notifier.scheduled, hasLength(3));
      expect(notifier.scheduled.last.interval, ReminderInterval.daily);

      // A new language changes the text.
      await settings.setLanguage('tr');
      await _flush();
      expect(notifier.scheduled.last.title, 'Alacak hatırlatması');

      // Turning one off cancels it.
      await settings.setReminder(ReminderKind.credit, ReminderInterval.off);
      await _flush();
      expect(notifier.cancelled, contains(9002));

      // Turning notifications off cancels the other one too.
      await settings.setNotifications(false);
      await _flush();
      expect(notifier.cancelled, contains(9001));
      controller.dispose();
    });

    test('are not scheduled when nobody owes anything', () async {
      final settings = await _settings({
        'notify_enabled': true,
        'remind_debt': 'weekly',
      });
      final notifier = FakeNotifier(allowed: true);
      // Pay back what the user owes (the trip), so no debt is left.
      final quiet = LocalRepository(signedIn: true);
      for (final g in quiet.groups.toList()) {
        if (quiet.myBalanceOf(g.id) < 0) {
          await quiet.addSettlement(Settlement(
            id: quiet.nextId('s'),
            groupId: g.id,
            from: 'me',
            to: 'deniz',
            amountMinor: -quiet.myBalanceOf(g.id),
            date: DateTime(2026, 12, 13),
          ));
        }
      }
      final controller = NotificationController(
          repo: quiet, settings: settings, notifier: notifier);
      await controller.start();
      expect(notifier.scheduled, isEmpty);
      controller.dispose();
    });
  });

  group('reminders (browser: only while the page is open)', () {
    test('appear when the interval has passed', () async {
      final settings = await _settings({
        'notify_enabled': true,
        'remind_debt': 'weekly',
      });
      var now = DateTime(2026, 12, 13, 10);
      final notifier = FakeNotifier(allowed: true, canSchedule: false);
      final controller = NotificationController(
        repo: LocalRepository(signedIn: true),
        settings: settings,
        notifier: notifier,
        now: () => now,
      );
      await controller.start();
      expect(notifier.scheduled, isEmpty);

      await controller.tickForTest(); // starts counting
      expect(notifier.shown, isEmpty);

      now = now.add(const Duration(days: 6));
      await controller.tickForTest();
      expect(notifier.shown, isEmpty);

      now = now.add(const Duration(days: 1, minutes: 1));
      await controller.tickForTest();
      expect(notifier.shown, hasLength(1));
      expect(notifier.shown.single.reminder, isTrue);
      expect(notifier.shown.single.title, 'Debt reminder');

      await controller.tickForTest(); // not again right away
      expect(notifier.shown, hasLength(1));
      controller.dispose();
    });
  });

  group('settings screen', () {
    Future<void> pump(WidgetTester tester, FakeNotifier notifier) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      final settings = await SettingsController.load();
      await tester.pumpWidget(OrtakHesapApp(
        repository: LocalRepository(signedIn: true),
        settings: settings,
        notifier: notifier,
        rates: RatesRepository(
          client: MockClient((_) async => http.Response('no', 500)),
          cache: MemoryStateStore(),
        ),
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Profile').last);
      await tester.pumpAndSettle();
    }

    testWidgets('the switch turns notifications on and shows the reminders',
        (tester) async {
      final notifier = FakeNotifier(grants: true);
      await pump(tester, notifier);
      expect(find.text('Turn on notifications to use reminders.'),
          findsOneWidget);
      expect(find.text('Send a test notification'), findsNothing);

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(notifier.permissionRequests, 1);
      expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
      expect(find.text('Reminders also appear when the app is closed.'),
          findsOneWidget);

      await tester.tap(find.text('Send a test notification'));
      await tester.pumpAndSettle();
      expect(notifier.shown.single.body, 'Notifications are working.');

      // Choose a weekly debt reminder.
      await tester.tap(find.text('Off').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Every week').last);
      await tester.pumpAndSettle();
      expect(notifier.scheduled.single.id, 9001);
      expect(notifier.scheduled.single.interval, ReminderInterval.weekly);
    });

    testWidgets('a refused permission is explained', (tester) async {
      final notifier = FakeNotifier(grants: false);
      await pump(tester, notifier);
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
      expect(find.textContaining('Notifications are blocked'), findsOneWidget);
    });
  });
}
