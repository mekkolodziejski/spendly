import 'transaction_type.dart';

/// Minimal monetary record consumed by the financial calculation layer.
/// Keeps domain calculations independent from persistence types.
abstract interface class MonetaryEntry {
  int get amountCents;
  TransactionType get type;
  DateTime get date;

  /// Positive for income, negative for expenses.
  int get signedCents =>
      type == TransactionType.income ? amountCents : -amountCents;
}

abstract interface class CategorizedEntry implements MonetaryEntry {
  String? get categoryName;
}

/// Lightweight entry for tests and calculations.
class SimpleEntry implements CategorizedEntry {
  const SimpleEntry({
    required this.amountCents,
    required this.type,
    required this.date,
    this.categoryName,
  });

  @override
  final int amountCents;
  @override
  final TransactionType type;
  @override
  final DateTime date;
  @override
  final String? categoryName;

  @override
  int get signedCents =>
      type == TransactionType.income ? amountCents : -amountCents;
}