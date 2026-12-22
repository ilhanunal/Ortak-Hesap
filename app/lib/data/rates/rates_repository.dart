import 'dart:convert';

import 'package:http/http.dart' as http;

import '../local/state_store.dart';

/// Exchange rates from Turkish lira to other currencies.
class ExchangeRates {
  const ExchangeRates({required this.date, required this.rates});

  /// Day the rates were published, e.g. "2026-12-11".
  final String date;

  /// Currency code -> units of that currency for 1 TRY.
  final Map<String, double> rates;

  /// Converts an amount in kuruş to the given currency.
  double convert(int minorTry, String code) =>
      (minorTry / 100) * (code == 'TRY' ? 1 : (rates[code] ?? 0));

  /// Parses the API answer (also used for the saved copy).
  factory ExchangeRates.fromJson(Map<String, dynamic> json) {
    final raw = json['rates'] as Map<String, dynamic>;
    final rates = {
      for (final e in raw.entries) e.key: (e.value as num).toDouble(),
    };
    if (rates.isEmpty) {
      throw const FormatException('no rates in the answer');
    }
    return ExchangeRates(date: json['date'] as String, rates: rates);
  }

  Map<String, Object?> toJson() => {'date': date, 'rates': rates};
}

class RatesResult {
  const RatesResult(this.rates, {required this.fromCache});

  final ExchangeRates rates;

  /// True when the network failed and the last saved rates are shown.
  final bool fromCache;
}

class RatesException implements Exception {
  const RatesException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Fetches rates over HTTPS as JSON (free Frankfurter API, no key) and keeps
/// the last answer on the device so the screen still works offline.
class RatesRepository {
  RatesRepository({required this._client, required this._cache});

  static const currencies = ['USD', 'EUR', 'GBP'];

  static final Uri endpoint = Uri.https(
    'api.frankfurter.dev',
    '/v1/latest',
    {'base': 'TRY', 'symbols': currencies.join(',')},
  );

  final http.Client _client;
  final StateStore _cache;

  Future<RatesResult> fetch() async {
    try {
      final response =
          await _client.get(endpoint).timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) {
        throw RatesException('Server answered ${response.statusCode}');
      }
      final rates = ExchangeRates.fromJson(
          jsonDecode(response.body) as Map<String, dynamic>);
      try {
        await _cache.write(jsonEncode(rates.toJson()));
      } catch (_) {
        // Failing to save the copy must not hide the fresh rates.
      }
      return RatesResult(rates, fromCache: false);
    } catch (_) {
      final cached = await _readCache();
      if (cached != null) return RatesResult(cached, fromCache: true);
      throw const RatesException(
          'Exchange rates are unavailable. Check your connection.');
    }
  }

  Future<ExchangeRates?> _readCache() async {
    try {
      final raw = await _cache.read();
      if (raw == null) return null;
      return ExchangeRates.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }
}
