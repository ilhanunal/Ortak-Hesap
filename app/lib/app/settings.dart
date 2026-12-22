import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/rates/rates_repository.dart';
import '../l10n/loc.dart';

/// How often an automatic reminder is shown.
enum ReminderInterval {
  off,
  daily,
  weekly;

  Duration? get every => switch (this) {
        ReminderInterval.off => null,
        ReminderInterval.daily => const Duration(days: 1),
        ReminderInterval.weekly => const Duration(days: 7),
      };
}

/// The two automatic reminders.
enum ReminderKind { debt, credit }

/// User settings kept on the device with SharedPreferences (local persistence).
/// They survive app restarts and work offline.
class SettingsController extends ChangeNotifier {
  SettingsController._(this._prefs)
      : _themeMode = _readThemeMode(_prefs),
        _notifications = _prefs?.getBool(_kNotifications) ?? false,
        _language = _readLanguage(_prefs),
        _currency = _prefs?.getString(_kCurrency) ?? 'TRY',
        _debtReminder = _readInterval(_prefs, _kDebtReminder),
        _creditReminder = _readInterval(_prefs, _kCreditReminder);

  static const _kTheme = 'themeMode';
  static const _kNotifications = 'notify_enabled';
  static const _kLanguage = 'language';
  static const _kCurrency = 'currency';
  static const _kDebtReminder = 'remind_debt';
  static const _kCreditReminder = 'remind_credit';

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
  String _language;
  String _currency;
  ReminderInterval _debtReminder;
  ReminderInterval _creditReminder;
  ExchangeRates? _rates;
  RatesRepository? _ratesSource;
  Future<void>? _refreshing;

  ThemeMode get themeMode => _themeMode;
  bool get notificationsEnabled => _notifications;
  String get language => _language;
  String get currency => _currency;

  ReminderInterval reminder(ReminderKind kind) =>
      kind == ReminderKind.debt ? _debtReminder : _creditReminder;

  /// Language, currency and exchange rate in one value (see [Loc]). Until the
  /// rates are known, amounts are shown in lira so they are never wrong.
  Loc get loc {
    final rate = _currency == 'TRY' ? 1.0 : _rates?.rates[_currency];
    return rate == null
        ? Loc(lang: _language)
        : Loc(lang: _language, currency: _currency, rate: rate);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    await _prefs?.setString(_kTheme, mode.name);
  }

  Future<void> setLanguage(String code) async {
    if (!supportedLanguages.contains(code)) return;
    _language = code;
    notifyListeners();
    await _prefs?.setString(_kLanguage, code);
  }

  // ------------------------------------------------------------ currency

  /// Where the exchange rates come from. Rates are fetched at once when a
  /// currency other than lira is already chosen.
  void attachRates(RatesRepository source) {
    _ratesSource = source;
    if (_currency != 'TRY') refreshRates();
  }

  /// Loads the latest (or last saved) rates. Safe to call repeatedly.
  Future<void> refreshRates() => _refreshing ??= _loadRates().whenComplete(() {
        _refreshing = null;
      });

  Future<void> _loadRates() async {
    final source = _ratesSource;
    if (source == null) return;
    try {
      _rates = (await source.fetch()).rates;
      notifyListeners();
    } on RatesException {
      // Keep what we have; setCurrency tells the user when it matters.
    }
  }

  /// Chooses the currency shown for all amounts. Returns false (and changes
  /// nothing) when another currency is wanted but no exchange rate is known.
  Future<bool> setCurrency(String code) async {
    if (!supportedCurrencies.any((c) => c.code == code)) return false;
    if (code != 'TRY' && _rates?.rates[code] == null) {
      await refreshRates();
      if (_rates?.rates[code] == null) return false;
    }
    _currency = code;
    notifyListeners();
    await _prefs?.setString(_kCurrency, code);
    return true;
  }

  // --------------------------------------------------------- notifications

  Future<void> setNotifications(bool enabled) async {
    _notifications = enabled;
    notifyListeners();
    await _prefs?.setBool(_kNotifications, enabled);
  }

  Future<void> setReminder(ReminderKind kind, ReminderInterval interval) async {
    if (kind == ReminderKind.debt) {
      _debtReminder = interval;
    } else {
      _creditReminder = interval;
    }
    notifyListeners();
    await _prefs?.setString(
      kind == ReminderKind.debt ? _kDebtReminder : _kCreditReminder,
      interval.name,
    );
  }

  /// What was last scheduled for a reminder (see NotificationController).
  String? scheduledSignature(ReminderKind kind) =>
      _prefs?.getString('remind_sig_${kind.name}');

  Future<void> setScheduledSignature(ReminderKind kind, String? value) async {
    final key = 'remind_sig_${kind.name}';
    if (value == null) {
      await _prefs?.remove(key);
    } else {
      await _prefs?.setString(key, value);
    }
  }

  /// When a reminder was last shown (web only, where nothing can be
  /// scheduled while the page is closed).
  int? lastReminderMillis(ReminderKind kind) =>
      _prefs?.getInt('remind_last_${kind.name}');

  Future<void> setLastReminderMillis(ReminderKind kind, int millis) async {
    await _prefs?.setInt('remind_last_${kind.name}', millis);
  }

  // -------------------------------------------------------------- budgets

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

  static ThemeMode _readThemeMode(SharedPreferences? prefs) {
    final name = prefs?.getString(_kTheme);
    return ThemeMode.values.firstWhere(
      (m) => m.name == name,
      orElse: () => ThemeMode.system,
    );
  }

  /// Saved choice, otherwise Turkish on a Turkish phone and English elsewhere.
  static String _readLanguage(SharedPreferences? prefs) {
    final saved = prefs?.getString(_kLanguage);
    if (saved != null && supportedLanguages.contains(saved)) return saved;
    final phone =
        WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    return phone == 'tr' ? 'tr' : 'en';
  }

  static ReminderInterval _readInterval(SharedPreferences? prefs, String key) {
    final name = prefs?.getString(key);
    return ReminderInterval.values.firstWhere(
      (i) => i.name == name,
      orElse: () => ReminderInterval.off,
    );
  }
}
