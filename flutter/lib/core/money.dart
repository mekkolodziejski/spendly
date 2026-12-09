/// Monetary amounts are stored as integer cents to keep all math exact.
/// No floating point ever touches stored values; doubles are only used for
/// display formatting and chart rendering.
library;

/// Parses a decimal string such as "12.34" into cents. Values with more than
/// two decimal places are rounded half-up. Returns null for malformed input.
int? centsFromDecimalString(String input) {
  var text = input.trim();
  if (text.isEmpty) return null;

  final negative = text.startsWith('-');
  if (negative) text = text.substring(1);

  final pattern = RegExp(r'^\d+(\.\d+)?$');
  if (!pattern.hasMatch(text)) return null;

  final dot = text.indexOf('.');
  final whole = dot < 0 ? text : text.substring(0, dot);
  final fraction = dot < 0 ? '' : text.substring(dot + 1);

  final wholeCents = int.tryParse(whole);
  if (wholeCents == null) return null;

  var cents = wholeCents * 100;
  if (fraction.isNotEmpty) {
    final padded = fraction.padRight(3, '0');
    final firstTwo = int.parse(padded.substring(0, 2));
    final thirdDigit = int.parse(padded.substring(2, 3));
    cents += firstTwo + (thirdDigit >= 5 ? 1 : 0);
  }
  return negative ? -cents : cents;
}

/// Formats cents as a plain decimal string, e.g. 1234 -> "12.34".
String decimalStringFromCents(int cents) {
  final negative = cents < 0;
  final absolute = cents.abs();
  final whole = absolute ~/ 100;
  final fraction = (absolute % 100).toString().padLeft(2, '0');
  return '${negative ? '-' : ''}$whole.$fraction';
}