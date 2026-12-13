import 'package:shared_preferences/shared_preferences.dart';

/// Where the app keeps its data on the device (local persistence).
///
/// The repository saves a JSON snapshot of all groups, expenses and
/// settlements after every change and restores it when the app starts, so
/// nothing is lost when the app is closed and everything works offline.
abstract class StateStore {
  Future<String?> read();
  Future<void> write(String json);
  Future<void> clear();
}

/// Production store: SharedPreferences (Android shared preferences / browser
/// local storage).
class SharedPrefsStateStore implements StateStore {
  SharedPrefsStateStore({this.key = 'ortak_hesap_state_v1'});

  /// Name under which the text is stored (one key per kind of data).
  final String key;
  SharedPreferences? _prefs;

  Future<SharedPreferences> get _p async =>
      _prefs ??= await SharedPreferences.getInstance();

  @override
  Future<String?> read() async => (await _p).getString(key);

  @override
  Future<void> write(String json) async {
    await (await _p).setString(key, json);
  }

  @override
  Future<void> clear() async {
    await (await _p).remove(key);
  }
}

/// Store for tests: keeps the snapshot in memory.
class MemoryStateStore implements StateStore {
  MemoryStateStore([this.value]);

  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String json) async => value = json;

  @override
  Future<void> clear() async => value = null;
}
