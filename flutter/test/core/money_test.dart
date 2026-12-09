import 'package:flutter_test/flutter_test.dart';
import 'package:spendly/core/money.dart';

void main() {
  group('centsFromDecimalString', () {
    test('parses whole numbers', () {
      expect(centsFromDecimalString('42'), 4200);
      expect(centsFromDecimalString('0'), 0);
    });

    test('parses decimal fractions exactly', () {
      expect(centsFromDecimalString('12.34'), 1234);
      expect(centsFromDecimalString('0.01'), 1);
      expect(centsFromDecimalString('999999.99'), 99999999);
    });

    test('rounds half-up beyond two decimals', () {
      expect(centsFromDecimalString('1.005'), 101);
      expect(centsFromDecimalString('1.004'), 100);
      expect(centsFromDecimalString('1.2345'), 123);
    });

    test('handles negative values', () {
      expect(centsFromDecimalString('-5.50'), -550);
    });

    test('rejects malformed input', () {
      expect(centsFromDecimalString(''), isNull);
      expect(centsFromDecimalString('abc'), isNull);
      expect(centsFromDecimalString('1.2.3'), isNull);
      expect(centsFromDecimalString('.'), isNull);
      expect(centsFromDecimalString('1,000'), isNull);
    });

    test('avoids floating point round-trip for large values', () {
      // 90071992547409.93 would lose precision through a double.
      expect(centsFromDecimalString('90071992547409.93'), 9007199254740993);
    });
  });

  group('decimalStringFromCents', () {
    test('formats cents as plain decimals', () {
      expect(decimalStringFromCents(0), '0.00');
      expect(decimalStringFromCents(5), '0.05');
      expect(decimalStringFromCents(1234), '12.34');
      expect(decimalStringFromCents(-1234), '-12.34');
      expect(decimalStringFromCents(100000), '1000.00');
    });

    test('round-trips with the parser', () {
      for (final cents in [0, 1, 99, 100, 1234, 99999999, -4567]) {
        expect(centsFromDecimalString(decimalStringFromCents(cents)), cents);
      }
    });
  });
}
