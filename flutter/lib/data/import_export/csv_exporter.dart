import '../../core/money.dart';
import '../models/transaction.dart';
import '../persistence/spendly_store.dart';

/// Exports transactions as CSV. Amounts are written as plain decimal strings
/// and dates as ISO 8601 for machine readability.
class CSVExporter {
  const CSVExporter._();

  static const String header =
      'Date,Type,Amount,Currency,Description,Category,Notes';

  static String export(List<Transaction> transactions, SpendlyStore store) {
    final lines = [header];
    final sorted = [...transactions]..sort((a, b) => a.date.compareTo(b.date));
    for (final transaction in sorted) {
      final fields = [
        transaction.date.toUtc().toIso8601String(),
        transaction.type.name,
        decimalStringFromCents(transaction.amountCents),
        transaction.currencyCode,
        transaction.description,
        store.categoryById(transaction.categoryId)?.name ?? '',
        transaction.notes ?? '',
      ];
      lines.add(fields.map(escape).join(','));
    }
    return lines.join('\n');
  }

  /// RFC 4180 escaping: fields containing commas, quotes or newlines are
  /// quoted.
  static String escape(String field) {
    if (field.contains(RegExp('[,"\n\r]'))) {
      return '"${field.replaceAll('"', '""')}"';
    }
    return field;
  }
}