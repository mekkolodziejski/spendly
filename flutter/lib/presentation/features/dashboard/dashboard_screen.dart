import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../domain/services/budget_calculator.dart';
import '../../app_state.dart';
import '../../widgets/transaction_row.dart';

/// Landing tab: balance card, this month's income/expenses, overall budget
/// progress and the five most recent transactions.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;

    final recent = [...appState.store.transactions]
      ..sort((a, b) => b.date.compareTo(a.date));
    final latest = recent.take(5).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Spendly')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _BalanceCard(appState: appState),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _SummaryCard(
                  title: 'Income',
                  amountCents: appState.incomeCents,
                  color: const Color(0xFF30D158),
                  icon: Icons.arrow_downward_rounded,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _SummaryCard(
                  title: 'Expenses',
                  amountCents: appState.expensesCents,
                  color: const Color(0xFFFF453A),
                  icon: Icons.arrow_upward_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _OverallBudgetCard(appState: appState),
          const SizedBox(height: 20),
          Text(
            'Recent transactions',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          if (latest.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Text(
                'No transactions yet.',
                textAlign: TextAlign.center,
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
            )
          else
            Card(
              child: Column(
                children: [
                  for (final transaction in latest)
                    TransactionRow(
                      transaction: transaction,
                      category:
                          appState.store.categoryById(transaction.categoryId),
                      appState: appState,
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.appState});

  final AppState appState;

  @override
  Widget build(BuildContext context) {
    final balance = appState.balanceCents;
    final positive = balance >= 0;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Total balance',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              appState.formatMoney(balance),
              style: Theme.of(context).textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: positive ? null : const Color(0xFFFF453A),
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              '${appState.currentPeriod.title} · net ${appState.netCents >= 0 ? '+' : '-'}${appState.formatMoney(appState.netCents.abs())}',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.title,
    required this.amountCents,
    required this.color,
    required this.icon,
  });

  final String title;
  final int amountCents;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 16, color: color),
                const SizedBox(width: 6),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              appState.formatMoney(amountCents),
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OverallBudgetCard extends StatelessWidget {
  const _OverallBudgetCard({required this.appState});

  final AppState appState;

  @override
  Widget build(BuildContext context) {
    final progress = appState.overallProgress();
    if (progress == null) return const SizedBox.shrink();
    return _BudgetProgressBar(
      title: 'Monthly budget',
      progress: progress,
      spentLabel: appState.formatMoney(progress.spentCents),
      limitLabel: appState.formatMoney(progress.limitCents),
      remainingLabel: appState.formatMoney(progress.remainingCents),
    );
  }
}

class _BudgetProgressBar extends StatelessWidget {
  const _BudgetProgressBar({
    required this.title,
    required this.progress,
    required this.spentLabel,
    required this.limitLabel,
    required this.remainingLabel,
  });

  final String title;
  final BudgetProgress progress;
  final String spentLabel;
  final String limitLabel;
  final String remainingLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = progress.isExceeded
        ? const Color(0xFFFF453A)
        : progress.percentage > 80
            ? const Color(0xFFFF9500)
            : scheme.primary;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  progress.isExceeded
                      ? 'Over budget'
                      : '$remainingLabel left',
                  style: TextStyle(fontSize: 12, color: color),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress.fraction,
                minHeight: 8,
                color: color,
                backgroundColor: scheme.surfaceContainerHighest,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '$spentLabel spent · ${progress.percentage.toStringAsFixed(0)}%',
              style: TextStyle(
                fontSize: 12,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
