import 'package:flutter/material.dart';

import '../core/currency_formatter.dart';
import '../core/month_period.dart';
import '../data/models/budget.dart';
import '../data/models/category.dart';
import '../data/models/transaction.dart';
import '../data/persistence/spendly_store.dart';
import '../domain/models/monetary_entry.dart';
import '../domain/models/transaction_type.dart';
import '../domain/services/budget_calculator.dart';
import '../domain/services/financial_calculator.dart';

/// View-model facade over [SpendlyStore] exposing derived, presentation-ready
/// data (dashboard summary, budget progress, analytics series).
class AppState extends ChangeNotifier {
  AppState(this.store) {
    store.addListener(notifyListeners);
  }

  final SpendlyStore store;

  @override
  void dispose() {
    store.removeListener(notifyListeners);
    super.dispose();
  }

  // MARK: - Settings helpers

  AppSettings get settings => store.settings;

  CurrencyFormatter get formatter => CurrencyFormatter(
        currencyCode: settings.currencyCode,
        locale: 'en_US',
      );

  String formatMoney(int cents) => formatter.format(cents);

  MonthPeriod get currentPeriod =>
      MonthPeriod(DateTime.now(), startDay: settings.monthStartDay);

  // MARK: - Dashboard

  List<Transaction> get periodTransactions =>
      store.transactionsInPeriod(currentPeriod);

  int get balanceCents => FinancialCalculator.totalBalance(store.transactions);

  int get incomeCents =>
      FinancialCalculator.income(periodTransactions);

  int get expensesCents =>
      FinancialCalculator.expenses(periodTransactions);

  int get netCents => incomeCents - expensesCents;

  // MARK: - Budgets

  BudgetProgress? overallProgress() {
    final budget = store.overallBudget;
    if (budget == null) return null;
    return BudgetCalculator.progress(
      spentCents: FinancialCalculator.expenses(periodTransactions),
      limitCents: budget.monthlyLimitCents,
    );
  }

  /// Category budgets with progress for the current period.
  List<({Budget budget, Category category, BudgetProgress progress})>
      categoryProgress() {
    final spending = <String, int>{};
    for (final entry in periodTransactions) {
      if (entry.type != TransactionType.expense || entry.categoryId == null) {
        continue;
      }
      spending[entry.categoryId!] =
          (spending[entry.categoryId!] ?? 0) + entry.amountCents;
    }
    final result =
        <({Budget budget, Category category, BudgetProgress progress})>[];
    for (final budget in store.categoryBudgets) {
      final category = store.categoryById(budget.categoryId);
      if (category == null) continue;
      result.add((
        budget: budget,
        category: category,
        progress: BudgetCalculator.progress(
          spentCents: spending[budget.categoryId] ?? 0,
          limitCents: budget.monthlyLimitCents,
        ),
      ));
    }
    result.sort((a, b) => b.progress.percentage.compareTo(a.progress.percentage));
    return result;
  }

  // MARK: - Analytics

  /// Expense totals grouped by category for the current period.
  List<CategorySpending> categorySpending(MonthPeriod period) {
    final entries = <CategorizedEntry>[
      for (final transaction in store.transactionsInPeriod(period))
        SimpleEntry(
          amountCents: transaction.amountCents,
          type: transaction.type,
          date: transaction.date,
          categoryName:
              store.categoryById(transaction.categoryId)?.name ?? 'Other',
        ),
    ];
    return FinancialCalculator.spendingByCategory(entries);
  }

  /// Daily expense totals for the current period, including empty days.
  List<DailySpending> dailySpending(MonthPeriod period) {
    final entries = periodTransactions;
    final daily = FinancialCalculator.dailySpending(entries);
    if (daily.isEmpty) return daily;
    // Fill gaps so the chart shows a continuous timeline.
    final byDay = <DateTime, int>{
      for (final item in daily) item.day: item.amountCents,
    };
    final result = <DailySpending>[];
    var day = period.startDate;
    while (day.isBefore(period.endDate)) {
      if (!day.isAfter(DateTime.now())) {
        result.add(DailySpending(day: day, amountCents: byDay[day] ?? 0));
      }
      day = day.add(const Duration(days: 1));
    }
    return result;
  }

  /// Income vs expenses for the last `count` periods, oldest first.
  List<MonthlyTotals> monthlyTotals({int count = 6}) {
    final periods = MonthPeriod.series(
      endingAt: DateTime.now(),
      count: count,
      startDay: settings.monthStartDay,
    );
    return FinancialCalculator.monthlyTotals(store.transactions, periods);
  }

  /// Cumulative balance over the last `count` days.
  List<({DateTime day, int balanceCents})> balanceTrend({int days = 30}) {
    final start = DateTime.now().subtract(Duration(days: days - 1));
    final startDay = DateTime(start.year, start.month, start.day);
    final before = FinancialCalculator.totalBalance(
      store.transactions.where((t) => t.date.isBefore(startDay)),
    );
    final result = <({DateTime day, int balanceCents})>[];
    var running = before;
    for (var offset = 0; offset < days; offset++) {
      final day = startDay.add(Duration(days: offset));
      final nextDay = day.add(const Duration(days: 1));
      running += FinancialCalculator.net(
        store.transactions
            .where((t) => !t.date.isBefore(day) && t.date.isBefore(nextDay)),
      );
      result.add((day: day, balanceCents: running));
    }
    return result;
  }
}
