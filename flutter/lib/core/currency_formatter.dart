import 'package:intl/intl.dart';

import 'money.dart';

/// Formats integer cents as currency strings for a given locale and currency.
class CurrencyFormatter {
  final String currencyCode;
  final String locale;

  const CurrencyFormatter({this.currencyCode = 'USD', this.locale = 'en_US'});

  static const Map<String, String> symbols = {
    'USD': r'$',
    'EUR': '€',
    'GBP': '£',
    'PLN': 'zł',
    'CHF': 'CHF',
    'JPY': '¥',
    'CAD': r'CA$',
    'AUD': r'A$',
    'SEK': 'kr',
    'NOK': 'kr',
    'DKK': 'kr',
    'CZK': 'Kč',
  };

  String symbolFor(String code) => symbols[code] ?? code;

  /// Formats a signed amount (negative values render with a minus sign).
  String format(int cents) {
    final value = cents / 100.0;
    final formatter = NumberFormat.currency(
      locale: locale,
      symbol: symbolFor(currencyCode),
      decimalDigits: 2,
    );
    return formatter.format(value);
  }

  /// Plain decimal string with grouping, used in charts and CSV exports.
  static String plain(int cents) => decimalStringFromCents(cents);
}