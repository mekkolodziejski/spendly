import 'package:flutter_test/flutter_test.dart';
import 'package:spendly/core/validation.dart';

void main() {
  group('parseAmountCents', () {
    test('parses en_US style input', () {
      expect(parseAmountCents('12.34', locale: 'en_US'), 1234);
      expect(parseAmountCents('1,234.56', locale: 'en_US'), 123456);
    });

    test('parses pl_PL style input (comma decimal)', () {
      expect(parseAmountCents('12,34', locale: 'pl_PL'), 1234);
      expect(parseAmountCents('1 234,56', locale: 'pl_PL'), 123456);
    });

    test('rejects garbage', () {
      expect(parseAmountCents('', locale: 'en_US'), isNull);
      expect(parseAmountCents('abc', locale: 'en_US'), isNull);
    });
  });

  group('TransactionValidator', () {
    final validDate = DateTime(2026, 12, 1);

    TransactionValidationError? validate({
      String amountText = '10.00',
      String description = 'Coffee',
      bool hasCategory = true,
      DateTime? date,
    }) {
      return TransactionValidator.validate(
        amountText: amountText,
        description: description,
        hasCategory: hasCategory,
        date: date ?? validDate,
      );
    }

    test('accepts valid input', () {
      expect(validate(), isNull);
    });

    test('requires an amount', () {
      expect(validate(amountText: ''), TransactionValidationError.missingAmount);
      expect(validate(amountText: '   '), TransactionValidationError.missingAmount);
    });

    test('rejects invalid amounts', () {
      expect(validate(amountText: 'abc'), TransactionValidationError.invalidAmount);
      expect(validate(amountText: '0'), TransactionValidationError.invalidAmount);
      expect(validate(amountText: '-5'), TransactionValidationError.invalidAmount);
    });

    test('rejects amounts above the maximum', () {
      final huge = '999999999999999';
      expect(validate(amountText: huge),
          TransactionValidationError.amountOutOfRange);
    });

    test('requires a description', () {
      expect(validate(description: ''),
          TransactionValidationError.emptyDescription);
      expect(validate(description: '   '),
          TransactionValidationError.emptyDescription);
    });

    test('requires a category', () {
      expect(validate(hasCategory: false),
          TransactionValidationError.missingCategory);
    });
  });
}
