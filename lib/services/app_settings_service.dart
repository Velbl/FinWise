import 'dart:ui' show Locale;
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

/// Supported currencies
enum Currency {
  eur('EUR', '€', 'de_DE'),
  usd('USD', '\$', 'en_US'),
  rsd('RSD', 'RSD', 'sr_RS');

  final String code;
  final String symbol;
  final String locale;

  const Currency(this.code, this.symbol, this.locale);
}

/// App settings service for managing currency and privacy settings
class AppSettingsService extends ChangeNotifier {
  static final AppSettingsService _instance = AppSettingsService._internal();
  factory AppSettingsService() => _instance;
  AppSettingsService._internal();

  Currency _currency = Currency.eur;
  bool _hideValues = false;
  String _languageCode = 'en';
  SharedPreferences? _prefs;

  Currency get currency => _currency;
  bool get hideValues => _hideValues;

  /// Supported app languages (ISO code → display name shown in settings).
  static const Map<String, String> supportedLanguages = {
    'en': 'English',
    'sr': 'Srpski',
  };

  String get languageCode => _languageCode;
  Locale get locale => Locale(_languageCode);

  /// Initialize settings from shared preferences
  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();

    // Load currency
    final currencyCode = _prefs?.getString('currency') ?? 'EUR';
    _currency = Currency.values.firstWhere(
      (c) => c.code == currencyCode,
      orElse: () => Currency.eur,
    );

    // Load hide values setting
    _hideValues = _prefs?.getBool('hideValues') ?? false;

    // Load language (default English)
    final code = _prefs?.getString('language') ?? 'en';
    _languageCode = supportedLanguages.containsKey(code) ? code : 'en';

    notifyListeners();
  }

  /// Set the app language by ISO code ('en' / 'sr').
  Future<void> setLanguage(String code) async {
    if (!supportedLanguages.containsKey(code)) return;
    _languageCode = code;
    await _prefs?.setString('language', code);
    notifyListeners();
  }

  /// Set currency
  Future<void> setCurrency(Currency currency) async {
    _currency = currency;
    await _prefs?.setString('currency', currency.code);
    notifyListeners();
  }

  /// Toggle hide values
  Future<void> toggleHideValues() async {
    _hideValues = !_hideValues;
    await _prefs?.setBool('hideValues', _hideValues);
    notifyListeners();
  }

  /// Last time the user saved Fixed Expenses, as a `yyyy-MM-dd` string.
  ///
  /// The Fixed Expenses sheet has no per-row timestamp (it's a flat
  /// Category|Amount table), so the app records the last write locally to give
  /// the Fixed page a "Last Modified" line matching the Spending page.
  String? get fixedExpensesLastModified =>
      _prefs?.getString('fixedExpensesLastModified');

  /// Record "now" as the Fixed Expenses last-modified date.
  Future<void> markFixedExpensesModified() async {
    final now = DateTime.now();
    final stamp = '${now.year}-${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
    await _prefs?.setString('fixedExpensesLastModified', stamp);
    notifyListeners();
  }

  /// Forget values that describe the signed-in account's data (preferences
  /// such as currency and language stay).
  Future<void> clearAccountData() async {
    await _prefs?.remove('fixedExpensesLastModified');
    notifyListeners();
  }

  // Exchange rates (relative to EUR as base)
  static const Map<Currency, double> _exchangeRates = {
    Currency.eur: 1.0,
    Currency.usd: 1.08, // 1 EUR = 1.08 USD
    Currency.rsd: 117.0, // 1 EUR = 117 RSD
  };

  /// Convert value from EUR to selected currency
  double convertFromEur(double valueInEur) {
    return valueInEur * (_exchangeRates[_currency] ?? 1.0);
  }

  /// Convert value from selected currency to EUR
  double convertToEur(double valueInCurrency) {
    return valueInCurrency / (_exchangeRates[_currency] ?? 1.0);
  }

  /// Format currency value based on current settings
  String formatCurrency(double value,
      {bool forceShow = false, bool isPercentage = false}) {
    // If hiding values and not a percentage, show ****
    if (_hideValues && !forceShow && !isPercentage) {
      return '****';
    }

    // If it's a percentage, format as percentage
    if (isPercentage) {
      return '${value.toStringAsFixed(0)}%';
    }

    // Convert currency
    final convertedValue = convertFromEur(value);

    // Format the magnitude and re-attach the sign in front of the symbol
    // ("-€50.00", not "€-50.00").
    final formatter = _getFormatter();
    final formattedNumber = formatter.format(convertedValue.abs());
    final sign = convertedValue < 0 ? '-' : '';

    if (_currency == Currency.usd || _currency == Currency.eur) {
      return '$sign${_currency.symbol}$formattedNumber';
    } else {
      return '$sign$formattedNumber ${_currency.symbol}';
    }
  }

  /// Format percentage (always visible even when hiding values)
  String formatPercentage(double value) {
    return formatCurrency(value, isPercentage: true);
  }

  /// Get number formatter for current currency
  NumberFormat _getFormatter() {
    return NumberFormat('#,##0.00', _currency.locale);
  }
}
