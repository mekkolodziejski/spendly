import 'package:intl/intl.dart';

import 'money.dart';

enum TransactionValidationError {
  missingAmount,
  invalidAmount,
  amountOutOfRange,
  emptyDescription,
  missingCategory,
  invalidDate;

  String get message => switch (this) {
        TransactionValidationError.missingAmount => 'Enter an amount.',
        TransactionValidationError.invalidAmount =>
          'Amount must be a positive number.',
        TransactionValidationError.amountOutOfRange => 'Amount is too large.',
        TransactionValidationError.emptyDescription =>
          "Description can't be empty.",
        TransactionValidationError.missingCategory => 'Choose a category.',
        TransactionValidationError.invalidDate => 'Choose a valid date.',
      };
}

class TransactionValidator {
  static const int maximumAmountCents = 99999999999900;

  /// Validates transaction input and returns the first error found, or null.
  static TransactionValidationError? validate({
    required String amountText,
    required String description,
    required bool hasCategory,
    required DateTime date,
    String locale = 'en_US',
  }) {
    final trimmed = amountText.trim();
    if (trimmed.isEmpty) return TransactionValidationError.missingAmount;
    final cents = parseAmountCents(trimmed, locale: locale);
    if (cents == null) return TransactionValidationError.invalidAmount;
    if (cents <= 0) return TransactionValidationError.invalidAmount;
    if (cents > maximumAmountCents) {
      return TransactionValidationError.amountOutOfRange;
    }
    if (description.trim().isEmpty) {
      return TransactionValidationError.emptyDescription;
    }
    if (!hasCategory) return TransactionValidationError.missingCategory;
    if (date.millisecondsSinceEpoch == -62135596800000) {
      return TransactionValidationError.invalidDate;
    }
    return null;
  }
}

/// Locale-aware parsing of user-entered amounts into exact integer cents.
///
/// The string is normalized (grouping separators removed, decimal separator
/// replaced with ".") before parsing, so no floating point round-trip occurs.
int? parseAmountCents(String text, {String locale = 'en_US'}) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return null;

  final numberFormat = NumberFormat.decimalPattern(locale);
  final decimalSeparator = numberFormat.symbols.DECIMAL_SEP;
  final groupingSeparator = numberFormat.symbols.GROUP_SEP;

  var normalized = trimmed.replaceAll(groupingSeparator, '');
  for (final separator in const ['\u00A0', '\u202F', ' ']) {
    normalized = normalized.replaceAll(separator, '');
  }
  if (decimalSeparator != '.') {
    normalized = normalized.replaceAll(decimalSeparator, '.');
  }
  return centsFromDecimalString(normalized);
}