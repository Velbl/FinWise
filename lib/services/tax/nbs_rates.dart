import 'dart:convert';

import 'package:http/http.dart' as http;

import '../domain/sheet_values.dart';
import 'serbian_calendar.dart';

class RateUnavailableException implements Exception {
  final String currency;
  final DateTime date;
  const RateUnavailableException(this.currency, this.date);

  @override
  String toString() => 'No NBS rate for $currency on ${dateOut(date)}.';
}

/// Middle exchange rates of the National Bank of Serbia (RSD per unit), from
/// the public kurs.resenje.org service. Requests carry only a currency and a
/// date.
class NbsRates {
  final http.Client _client;
  final Map<String, double> _cache = {};

  NbsRates({http.Client? client}) : _client = client ?? http.Client();

  static const int _maxDaysBack = 10;

  /// Rate valid on [date]; a non-working day uses the last earlier rate.
  Future<double> rate(String currency, DateTime date) async {
    final code = currency.trim().toUpperCase();
    if (code == 'RSD') return 1;
    final key = '$code ${dateOut(date)}';
    final cached = _cache[key];
    if (cached != null) return cached;

    for (var back = 0; back <= _maxDaysBack; back++) {
      final day = DateTime(date.year, date.month, date.day - back);
      if (!isWorkingDay(day)) continue;
      final rate = await _fetch(code, day);
      if (rate != null) return _cache[key] = rate;
    }
    throw RateUnavailableException(code, date);
  }

  /// Null when the service has no rate for that day.
  Future<double?> _fetch(String code, DateTime day) async {
    final response = await _client
        .get(Uri.https('kurs.resenje.org',
            '/api/v1/currencies/${code.toLowerCase()}/rates/${dateOut(day)}'))
        .timeout(const Duration(seconds: 15));
    if (response.statusCode == 404) return null;
    if (response.statusCode != 200) {
      // Not a missing rate: the service failed.
      throw http.ClientException('NBS rates: HTTP ${response.statusCode}');
    }
    final body = jsonDecode(response.body);
    final value = body is Map ? body['exchange_middle'] : null;
    final rate = value is num ? value.toDouble() : null;
    // Some currencies are quoted per 100 units.
    final parity = body is Map ? body['parity'] : null;
    if (rate == null || rate <= 0) return null;
    return parity is num && parity > 0 ? rate / parity : rate;
  }
}
