import 'package:intl/intl.dart';

/// Money helpers. All amounts in Ortak Hesap are integers in *minor units*
/// (kuruş): ₺86,90 is stored as 8690. This avoids floating-point rounding
/// errors (see the architecture PDF, section 5).

/// Splits [totalMinor] equally between [memberIds].
///
/// Every member gets `floor(total / n)`; the remaining `total mod n` kuruş are
/// given one by one to the first members. The result always sums to
/// [totalMinor]. Example: 8690 between 4 people -> 2173, 2173, 2172, 2172.
Map<String, int> splitEqually(int totalMinor, List<String> memberIds) {
  if (memberIds.isEmpty) {
    throw ArgumentError('memberIds must not be empty');
  }
  if (totalMinor < 0) {
    throw ArgumentError('totalMinor must not be negative');
  }
  final n = memberIds.length;
  final base = totalMinor ~/ n;
  final remainder = totalMinor % n;
  return {
    for (var i = 0; i < n; i++) memberIds[i]: base + (i < remainder ? 1 : 0),
  };
}

/// Splits [totalMinor] by percentages (they must add up to 100).
///
/// Each share is rounded down; the leftover kuruş go to the first members, so
/// the shares always sum to [totalMinor].
Map<String, int> splitByPercent(int totalMinor, Map<String, int> percents) {
  final sum = percents.values.fold<int>(0, (a, b) => a + b);
  if (sum != 100) {
    throw ArgumentError('percentages must add up to 100, got $sum');
  }
  final ids = percents.keys.toList();
  final shares = <String, int>{
    for (final id in ids) id: totalMinor * percents[id]! ~/ 100,
  };
  var left = totalMinor - shares.values.fold<int>(0, (a, b) => a + b);
  for (final id in ids) {
    if (left == 0) break;
    shares[id] = shares[id]! + 1;
    left--;
  }
  return shares;
}

final NumberFormat _tryFormat = NumberFormat.currency(
  locale: 'tr_TR',
  symbol: '₺',
  decimalDigits: 2,
);

/// Formats minor units as Turkish lira, e.g. 125050 -> "₺1.250,50".
String formatTry(int minor) => _tryFormat.format(minor / 100);

/// Same as [formatTry] but without the currency symbol: 8690 -> "86,90".
String formatAmount(int minor) {
  final negative = minor < 0;
  final abs = minor.abs();
  final whole = NumberFormat.decimalPattern('tr_TR').format(abs ~/ 100);
  final cents = (abs % 100).toString().padLeft(2, '0');
  return '${negative ? '-' : ''}$whole,$cents';
}

/// Formats a signed balance with an explicit sign: "+ ₺120,00", "− ₺80,00",
/// or "₺0,00" for zero. The sign (not only the colour) tells the direction.
String formatSigned(int minor) {
  if (minor == 0) return formatTry(0);
  final sign = minor > 0 ? '+' : '−';
  return '$sign ${formatTry(minor.abs())}';
}

/// Parses user input such as "86,90", "86.90", "1.250,50" or "86" into minor
/// units. Returns null when the text is not a valid amount.
///
/// In Turkish a lone comma is the decimal mark and "1.250" is one thousand two
/// hundred fifty. With [commaIsDecimal] false (English) a dot is always the
/// decimal mark and a comma followed by exactly three digits is a thousands
/// mark.
int? parseAmount(String input, {bool commaIsDecimal = true}) {
  var s = input
      .trim()
      .replaceAll(RegExp(r'[₺$€£]'), '')
      .replaceAll(' ', '');
  if (s.isEmpty) return null;
  final hasComma = s.contains(',');
  final hasDot = s.contains('.');
  if (hasComma && hasDot) {
    // The last separator is the decimal one; the other is a thousands mark.
    if (s.lastIndexOf(',') > s.lastIndexOf('.')) {
      s = s.replaceAll('.', '').replaceAll(',', '.');
    } else {
      s = s.replaceAll(',', '');
    }
  } else if (hasComma) {
    // "1,250" is a thousands mark in English; "12,5" and "12,50" are decimals.
    final after = s.length - s.lastIndexOf(',') - 1;
    final thousands = !commaIsDecimal &&
        after == 3 &&
        s.indexOf(',') == s.lastIndexOf(',');
    s = s.replaceAll(',', thousands ? '' : '.');
  } else if (hasDot && commaIsDecimal) {
    // "1.250" (3 digits after the dot) is a thousands separator in Turkish.
    final after = s.length - s.lastIndexOf('.') - 1;
    if (after == 3 && s.indexOf('.') == s.lastIndexOf('.')) {
      s = s.replaceAll('.', '');
    }
  }
  final match = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(s);
  if (match == null) return null;
  final whole = int.parse(match.group(1)!);
  final frac = (match.group(2) ?? '').padRight(2, '0');
  return whole * 100 + (frac.isEmpty ? 0 : int.parse(frac));
}

/// Scales [shares] so that they add up to [newTotal], keeping the proportions.
///
/// Used when the amount was typed in another currency and is converted to
/// lira: each share is rounded down and the leftover kuruş go to the shares
/// that lost the most to rounding, so the result always sums to [newTotal].
Map<String, int> scaleShares(Map<String, int> shares, int newTotal) {
  final oldTotal = shares.values.fold<int>(0, (a, b) => a + b);
  if (oldTotal == newTotal) return Map.of(shares);
  if (oldTotal == 0 || shares.isEmpty) {
    return {for (final id in shares.keys) id: 0};
  }
  final ids = shares.keys.toList();
  final result = <String, int>{};
  final remainders = <String, int>{};
  for (final id in ids) {
    final scaled = shares[id]! * newTotal;
    result[id] = scaled ~/ oldTotal;
    remainders[id] = scaled % oldTotal;
  }
  var left = newTotal - result.values.fold<int>(0, (a, b) => a + b);
  final order = [...ids]
    ..sort((a, b) => remainders[b]!.compareTo(remainders[a]!));
  for (final id in order) {
    if (left == 0) break;
    result[id] = result[id]! + 1;
    left--;
  }
  return result;
}
