import 'package:ortak_hesap/app/settings.dart';
import 'package:ortak_hesap/notifications/notifier.dart';

/// A [Notifier] that records what would be shown, for tests.
class FakeNotifier implements Notifier {
  FakeNotifier({this.allowed = false, this.grants = true, this.canSchedule = true});

  /// What the system currently allows.
  bool allowed;

  /// Whether a permission request is answered with "yes".
  bool grants;

  @override
  bool canSchedule;

  final List<({int id, String title, String body, bool reminder})> shown = [];
  final List<({int id, String title, String body, ReminderInterval interval})>
      scheduled = [];
  final List<int> cancelled = [];
  int permissionRequests = 0;

  @override
  Future<bool> isAllowed() async => allowed;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    if (grants) allowed = true;
    return grants;
  }

  @override
  Future<void> show({
    required int id,
    required String title,
    required String body,
    bool reminder = false,
  }) async {
    shown.add((id: id, title: title, body: body, reminder: reminder));
  }

  @override
  Future<void> scheduleRepeating({
    required int id,
    required String title,
    required String body,
    required ReminderInterval interval,
  }) async {
    scheduled.add((id: id, title: title, body: body, interval: interval));
  }

  @override
  Future<void> cancel(int id) async => cancelled.add(id);
}
