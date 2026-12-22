import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../app/settings.dart';
import '../core/money.dart';
import 'tr.dart';

/// A currency the user can pick in the settings.
class Currency {
  const Currency(this.code, this.symbol, this.nameEn, this.nameTr);

  final String code;
  final String symbol;
  final String nameEn;
  final String nameTr;
}

/// Money is always stored in Turkish lira; the other currencies are shown
/// with the exchange rate of the day (see [Loc.rate]).
const supportedCurrencies = [
  Currency('TRY', '₺', 'Turkish lira', 'Türk lirası'),
  Currency('USD', r'$', 'US dollar', 'ABD doları'),
  Currency('EUR', '€', 'Euro', 'Euro'),
  Currency('GBP', '£', 'British pound', 'İngiliz sterlini'),
];

Currency currencyByCode(String code) => supportedCurrencies
    .firstWhere((c) => c.code == code, orElse: () => supportedCurrencies.first);

const supportedLanguages = ['en', 'tr'];

/// A message made in the data layer. It is translated only when shown, so it
/// follows the language chosen at that moment.
class Msg {
  const Msg(this.en, [this.args]);

  final String en;
  final Map<String, Object>? args;

  String of(Loc l) => l.t(en, args);

  @override
  String toString() => en;
}

/// Everything that depends on the chosen language and currency: translated
/// texts, money, number and date formats.
///
/// Texts use the English sentence as the key. Turkish comes from [turkish];
/// a missing entry falls back to English (a test checks that none is missing).
class Loc {
  const Loc({this.lang = 'en', this.currency = 'TRY', this.rate = 1});

  final String lang;

  /// Currency code shown to the user.
  final String currency;

  /// Units of [currency] for 1 Turkish lira.
  final double rate;

  bool get isTr => lang == 'tr';
  String get locale => isTr ? 'tr_TR' : 'en_US';
  String get symbol => currencyByCode(currency).symbol;

  @override
  bool operator ==(Object other) =>
      other is Loc &&
      other.lang == lang &&
      other.currency == currency &&
      other.rate == rate;

  @override
  int get hashCode => Object.hash(lang, currency, rate);

  // ----------------------------------------------------------------- text

  /// Translates [en]; `{name}` placeholders are replaced from [args].
  String t(String en, [Map<String, Object>? args]) {
    var text = isTr ? (turkish[en] ?? en) : en;
    if (args != null) {
      args.forEach((k, v) => text = text.replaceAll('{$k}', '$v'));
    }
    return text;
  }

  String currencyName(Currency c) => isTr ? c.nameTr : c.nameEn;

  String languageName(String code) => code == 'tr' ? 'Türkçe' : 'English';

  // ---------------------------------------------------------------- money

  /// Lira (kuruş) -> minor units of the shown currency.
  int fromTry(int tryMinor) =>
      currency == 'TRY' ? tryMinor : (tryMinor * rate).round();

  /// Minor units of the shown currency -> lira (kuruş).
  int toTry(int shownMinor) =>
      currency == 'TRY' ? shownMinor : (shownMinor / rate).round();

  String _number(int minor, {bool grouping = true}) {
    final abs = minor.abs();
    final whole = abs ~/ 100;
    final cents = (abs % 100).toString().padLeft(2, '0');
    final wholeText = grouping
        ? NumberFormat.decimalPattern(locale).format(whole)
        : '$whole';
    return '$wholeText${isTr ? ',' : '.'}$cents';
  }

  /// An amount stored in lira, in the shown currency: "₺1.250,50".
  String money(int tryMinor) => moneyShown(fromTry(tryMinor));

  /// Same, but [shownMinor] is already in the shown currency.
  String moneyShown(int shownMinor) =>
      '${shownMinor < 0 ? '-' : ''}$symbol${_number(shownMinor)}';

  /// With an explicit sign: "+ ₺120,00", "− ₺80,00", "₺0,00".
  String moneySigned(int tryMinor) {
    if (tryMinor == 0) return money(0);
    return '${tryMinor > 0 ? '+' : '−'} ${money(tryMinor.abs())}';
  }

  /// Number without the currency symbol, for text fields: "1250,50".
  String plainShown(int shownMinor) => _number(shownMinor, grouping: false);

  /// Without symbol, in the shown currency: "1.250,50".
  String amount(int tryMinor) => _number(fromTry(tryMinor));

  /// Parses what the user typed (in the shown currency) into minor units of
  /// the shown currency. Returns null if it is not a valid amount.
  int? parse(String input) => parseAmount(input, commaIsDecimal: isTr);

  // ---------------------------------------------------------------- dates

  String date(DateTime d, String pattern) =>
      DateFormat(pattern, lang).format(d);
}

/// Short helpers for widgets. They listen to the settings, so a screen is
/// rebuilt when the language or the currency changes.
extension LocContext on BuildContext {
  Loc get loc => watch<SettingsController>().loc;

  /// The current [loc] for event handlers and async code, where `watch` is
  /// not allowed (the screen is rebuilt by [loc] in build methods anyway).
  Loc get locNow => read<SettingsController>().loc;

  String tr(String en, [Map<String, Object>? args]) => loc.t(en, args);

  String money(int tryMinor) => loc.money(tryMinor);
}
