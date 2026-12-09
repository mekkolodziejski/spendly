import '../../core/month_period.dart';
import '../models/monetary_entry.dart';
import '../models/transaction_type.dart';

class CategorySpending {
  final String categoryName;
  final int amountCents;

  const CategorySpending({required this.categoryName, required this.amountCents});
}

class DailySpending {
  final DateTime day;
  final int amountCents;

  const DailySpending({required this.day, required this.amountCents});
}

class MonthlyTotals {
  final MonthPeriod period;
  final int incomeCents;
  final int expensesCents;

  const MonthlyTotals({
    required this.period,
    required this.incomeCents,
    required this.expensesCents,
  });

  int get netCents => incomeCents - expensesCents;
}

/// Pure financial calculations on integer cents.
/// Income counts positively, expenses negatively; no floating point is involved.
class FinancialCalculator {
  const FinancialCalculator._();

  static int totalBalance(Iterable<MonetaryEntry> entries) =>
      entries.fold(0, (sum, entry) => sum + entry.signedCents);

  static int income(Iterable<MonetaryEntry> entries) => entries
      .where((entry) => entry.type == TransactionType.income)
      .fold(0, (sum, entry) => sum + entry.amountCents);

  static int expenses(Iterable<MonetaryEntry> entries) => entries
      .where((entry) => entry.type == TransactionType.expense)
      .fold(0, (sum, entry) => sum + entry.amountCents);

  static int net(Iterable<MonetaryEntry> entries) =>
      income(entries) - expenses(entries);

  static List<MonetaryEntry> entriesInPeriod(
    MonthPeriod period,
    Iterable<MonetaryEntry> entries,
  ) =>
      entries.where((entry) => period.contains(entry.date)).toList();

  static List<MonetaryEntry> entriesInInterval(
    DateTime start,
    DateTime end,
    Iterable<MonetaryEntry> entries,
  ) =>
      entries
          .where((entry) =>
              !entry.date.isBefore(start) && entry.date.isBefore(end))
          .toList();

  /// Expense totals grouped by category, sorted by amount descending.
  static List<CategorySpending> spendingByCategory(
    Iterable<CategorizedEntry> entries,
  ) {
    final totals = <String, int>{};
    for (final entry in entries) {
      if (entry.type != TransactionType.expense) continue;
      final key = entry.categoryName ?? 'Uncategorized';
      totals[key] = (totals[key] ?? 0) + entry.amountCents;
    }
    final result = totals.entries
        .map((entry) =>
            CategorySpending(categoryName: entry.key, amountCents: entry.value))
        .toList();
    result.sort((a, b) => b.amountCents.compareTo(a.amountCents));
    return result;
  }

  /// Expense totals aggregated per calendar day, sorted chronologically.
  static List<DailySpending> dailySpending(Iterable<MonetaryEntry> entries) {
    final totals = <DateTime, int>{};
    for (final entry in entries) {
      if (entry.type != TransactionType.expense) continue;
      final date = entry.date;
      final day = DateTime(date.year, date.month, date.day);
      totals[day] = (totals[day] ?? 0) + entry.amountCents;
    }
    final days = totals.keys.toList()..sort();
    return [
      for (final day in days) DailySpending(day: day, amountCents: totals[day]!),
    ];
  }

  /// Totals for each of the given periods, in the order provided.
  static List<MonthlyTotals> monthlyTotals(
    Iterable<MonetaryEntry> entries,
    List<MonthPeriod> periods,
  ) {
    final list = entries.toList();
    return [
      for (final period in periods)
        MonthlyTotals(
          period: period,
          incomeCents: income(entriesInPeriod(period, list)),
          expensesCents: expenses(entriesInPeriod(period, list)),
        ),
    ];
  }
}