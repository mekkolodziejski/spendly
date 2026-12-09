import 'package:flutter_test/flutter_test.dart';
import 'package:spendly/core/month_period.dart';
import 'package:spendly/domain/models/monetary_entry.dart';
import 'package:spendly/domain/models/transaction_type.dart';
import 'package:spendly/domain/services/budget_calculator.dart';
import 'package:spendly/domain/services/financial_calculator.dart';

SimpleEntry entry({
  required int cents,
  TransactionType type = TransactionType.expense,
  DateTime? date,
  String? category,
}) {
  return SimpleEntry(
    amountCents: cents,
    type: type,
    date: date ?? DateTime(2026, 12, 10),
    categoryName: category,
  );
}

void main() {
  group('FinancialCalculator', () {
    test('total balance sums signed amounts', () {
      final entries = [
        entry(cents: 50000, type: TransactionType.income),
        entry(cents: 20000),
        entry(cents: 5000),
      ];
      expect(FinancialCalculator.totalBalance(entries), 25000);
    });

    test('income and expenses are separated', () {
      final entries = [
        entry(cents: 10000, type: TransactionType.income),
        entry(cents: 3000),
        entry(cents: 2000),
      ];
      expect(FinancialCalculator.income(entries), 10000);
      expect(FinancialCalculator.expenses(entries), 5000);
      expect(FinancialCalculator.net(entries), 5000);
    });

    test('exact math on large values without floating point', () {
      final entries = [
        entry(cents: 9007199254740995, type: TransactionType.income),
        entry(cents: 1),
      ];
      expect(FinancialCalculator.totalBalance(entries), 9007199254740994);
    });

    test('entriesInPeriod filters by date window', () {
      final period = MonthPeriod(DateTime(2026, 12, 15));
      final entries = [
        entry(cents: 100, date: DateTime(2026, 12, 1)),
        entry(cents: 200, date: DateTime(2027, 1, 1)),
      ];
      final filtered = FinancialCalculator.entriesInPeriod(period, entries);
      expect(filtered.length, 1);
      expect(filtered.first.amountCents, 100);
    });

    test('spendingByCategory groups expenses and sorts descending', () {
      final entries = [
        entry(cents: 300, category: 'Groceries'),
        entry(cents: 500, category: 'Rent'),
        entry(cents: 100, category: 'Groceries'),
        entry(cents: 999, type: TransactionType.income, category: 'Salary'),
      ];
      final result = FinancialCalculator.spendingByCategory(entries);
      expect(result.length, 2);
      expect(result.first.categoryName, 'Rent');
      expect(result.first.amountCents, 500);
      expect(result.last.categoryName, 'Groceries');
      expect(result.last.amountCents, 400);
    });

    test('dailySpending aggregates per calendar day', () {
      final entries = [
        entry(cents: 300, date: DateTime(2026, 12, 10, 8)),
        entry(cents: 200, date: DateTime(2026, 12, 10, 20)),
        entry(cents: 100, date: DateTime(2026, 12, 11)),
      ];
      final result = FinancialCalculator.dailySpending(entries);
      expect(result.length, 2);
      expect(result.first.amountCents, 500);
      expect(result.last.amountCents, 100);
    });

    test('monthlyTotals computes per period', () {
      final periods = MonthPeriod.series(
        endingAt: DateTime(2026, 12, 15),
        count: 2,
      );
      final entries = [
        entry(cents: 100, date: DateTime(2026, 11, 15)),
        entry(cents: 200, date: DateTime(2026, 12, 5)),
      ];
      final totals = FinancialCalculator.monthlyTotals(entries, periods);
      expect(totals.length, 2);
      expect(totals.first.expensesCents, 100);
      expect(totals.last.expensesCents, 200);
    });
  });

  group('BudgetCalculator', () {
    test('computes remaining and percentage', () {
      final progress =
          BudgetCalculator.progress(spentCents: 25000, limitCents: 50000);
      expect(progress.remainingCents, 25000);
      expect(progress.isExceeded, isFalse);
      expect(progress.percentage, 50);
      expect(progress.fraction, 0.5);
    });

    test('detects exceeded budgets', () {
      final progress =
          BudgetCalculator.progress(spentCents: 60000, limitCents: 50000);
      expect(progress.isExceeded, isTrue);
      expect(progress.remainingCents, -10000);
      expect(progress.fraction, 1.0);
    });

    test('zero limit never divides by zero', () {
      final progress =
          BudgetCalculator.progress(spentCents: 100, limitCents: 0);
      expect(progress.percentage, 0);
      expect(progress.fraction, 1.0);
    });
  });
}
