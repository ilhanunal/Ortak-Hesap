import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// User settings kept on the device with SharedPreferences (local persistence).
/// They survive app restarts and work offline.
class SettingsController extends ChangeNotifier {
  SettingsController._(this._prefs)
      : _themeMode = _readThemeMode(_prefs),
        _notifications = _prefs?.getBool(_kNotifications) ?? true;

  static const _kTheme = 'themeMode';
  static const _kNotifications = 'notifications';

  /// Loads the saved settings. Falls back to defaults if storage is missing.
  static Future<SettingsController> load() async {
    try {
      return SettingsController._(await SharedPreferences.getInstance());
    } catch (_) {
      return SettingsController._(null);
    }
  }

  final SharedPreferences? _prefs;
  ThemeMode _themeMode;
  bool _notifications;

  ThemeMode get themeMode => _themeMode;
  bool get notificationsEnabled => _notifications;

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    await _prefs?.setString(_kTheme, mode.name);
  }

  /// Monthly budget of a group in kuruş, or null if none was set.
  int? budgetFor(String groupId) =>
      _budgets[groupId] ?? _prefs?.getInt('budget_$groupId');

  Future<void> setBudget(String groupId, int? minor) async {
    if (minor == null || minor <= 0) {
      _budgets.remove(groupId);
      notifyListeners();
      await _prefs?.remove('budget_$groupId');
    } else {
      _budgets[groupId] = minor;
      notifyListeners();
      await _prefs?.setInt('budget_$groupId', minor);
    }
  }

  final Map<String, int> _budgets = {};

  Future<void> setNotifications(bool enabled) async {
    _notifications = enabled;
    notifyListeners();
    await _prefs?.setBool(_kNotifications, enabled);
  }

  static ThemeMode _readThemeMode(SharedPreferences? prefs) {
    final name = prefs?.getString(_kTheme);
    return ThemeMode.values.firstWhere(
      (m) => m.name == name,
      orElse: () => ThemeMode.system,
    );
  }
}
