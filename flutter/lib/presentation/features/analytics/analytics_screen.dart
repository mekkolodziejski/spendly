import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../widgets/category_icons.dart';
import '../../../core/month_period.dart';

/// Analytics tab with five charts: category pie, daily bars, income vs
/// expenses, balance trend and top categories.
class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final period = appState.currentPeriod;

    return Scaffold(
      appBar: AppBar(title: const Text('Analytics')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            period.title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 12),
          _CategoryPieChart(appState: appState, period: period),
          const SizedBox(height: 16),
          _ChartCard(
            title: 'Daily spending',
            child: _DailySpendingChart(appState: appState, period: period),
          ),
          const SizedBox(height: 16),
          _ChartCard(
            title: 'Income vs expenses (6 months)',
            child: _IncomeExpenseChart(appState: appState),
          ),
          const SizedBox(height: 16),
          _ChartCard(
            title: 'Balance trend (30 days)',
            child: _BalanceTrendChart(appState: appState),
          ),
          const SizedBox(height: 16),
          _TopCategoriesChart(appState: appState, period: period),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
  }
}

class _CategoryPieChart extends StatelessWidget {
  const _CategoryPieChart({required this.appState, required this.period});

  final AppState appState;
  final MonthPeriod period;

  @override
  Widget build(BuildContext context) {
    final spending = appState.categorySpending(period);
    final scheme = Theme.of(context).colorScheme;

    if (spending.isEmpty) {
      return _ChartCard(
        title: 'Spending by category',
        child: SizedBox(
          height: 120,
          child: Center(
            child: Text(
              'No expenses this period.',
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
          ),
        ),
      );
    }

    final palette = <Color>[
      for (final category in appState.store.categories)
        CategoryIcons.colorFromHex(category.colorHex),
    ];
    final fallback = [
      scheme.primary,
      const Color(0xFFFF9500),
      const Color(0xFF34C759),
      const Color(0xFFBF5AF2),
      const Color(0xFFFF375F),
    ];

    final total = spending.fold(0, (sum, item) => sum + item.amountCents);

    return _ChartCard(
      title: 'Spending by category',
      child: Row(
        children: [
          SizedBox(
            width: 160,
            height: 160,
            child: PieChart(
              PieChartData(
                sectionsSpace: 2,
                centerSpaceRadius: 36,
                sections: [
                  for (var i = 0; i < spending.length; i++)
                    PieChartSectionData(
                      value: spending[i].amountCents.toDouble(),
                      color: i < palette.length
                          ? palette[i]
                          : fallback[i % fallback.length],
                      radius: 52,
                      showTitle: false,
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < spending.length && i < 6; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: i < palette.length
                                ? palette[i]
                                : fallback[i % fallback.length],
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            spending[i].categoryName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                        Text(
                          total > 0
                              ? '${(spending[i].amountCents / total * 100).toStringAsFixed(0)}%'
                              : '',
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DailySpendingChart extends StatelessWidget {
  const _DailySpendingChart({required this.appState, required this.period});

  final AppState appState;
  final MonthPeriod period;

  @override
  Widget build(BuildContext context) {
    final daily = appState.dailySpending(period);
    final scheme = Theme.of(context).colorScheme;

    if (daily.isEmpty) {
      return const SizedBox(
        height: 180,
        child: Center(child: Text('No data.')),
      );
    }

    final maxCents =
        daily.fold(0, (max, item) => item.amountCents > max ? item.amountCents : max);
    final maxY = (maxCents / 100).ceilToDouble() < 10
        ? 10.0
        : (maxCents / 100).toDouble();

    return SizedBox(
      height: 200,
      child: BarChart(
        BarChartData(
          maxY: maxY,
          gridData: FlGridData(
            drawVerticalLine: false,
            getDrawingHorizontalLine: (value) => FlLine(
              color: scheme.outlineVariant.withValues(alpha: 0.5),
              strokeWidth: 1,
            ),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 40,
                getTitlesWidget: (value, meta) => Text(
                  value.toInt().toString(),
                  style: TextStyle(fontSize: 10, color: scheme.onSurfaceVariant),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 24,
                interval: (daily.length / 5).ceilToDouble().clamp(1, 999),
                getTitlesWidget: (value, meta) {
                  final index = value.toInt();
                  if (index < 0 || index >= daily.length) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      '${daily[index].day.day}',
                      style:
                          TextStyle(fontSize: 10, color: scheme.onSurfaceVariant),
                    ),
                  );
                },
              ),
            ),
          ),
          barGroups: [
            for (var i = 0; i < daily.length; i++)
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: daily[i].amountCents / 100.0,
                    color: scheme.primary,
                    width: daily.length > 20 ? 3 : 8,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _IncomeExpenseChart extends StatelessWidget {
  const _IncomeExpenseChart({required this.appState});

  final AppState appState;

  @override
  Widget build(BuildContext context) {
    final totals = appState.monthlyTotals(count: 6);
    final scheme = Theme.of(context).colorScheme;

    final maxValue = totals.fold(0, (max, item) {
      final value = item.incomeCents > item.expensesCents
          ? item.incomeCents
          : item.expensesCents;
      return value > max ? value : max;
    });
    final maxY = (maxValue / 100).ceilToDouble() < 100
        ? 100.0
        : (maxValue / 100).toDouble();

    return SizedBox(
      height: 200,
      child: BarChart(
        BarChartData(
          maxY: maxY,
          alignment: BarChartAlignment.spaceAround,
          gridData: FlGridData(
            drawVerticalLine: false,
            getDrawingHorizontalLine: (value) => FlLine(
              color: scheme.outlineVariant.withValues(alpha: 0.5),
              strokeWidth: 1,
            ),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 44,
                getTitlesWidget: (value, meta) => Text(
                  value >= 1000
                      ? '${(value / 1000).toStringAsFixed(value % 1000 == 0 ? 0 : 1)}k'
                      : value.toInt().toString(),
                  style: TextStyle(fontSize: 10, color: scheme.onSurfaceVariant),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 24,
                getTitlesWidget: (value, meta) {
                  final index = value.toInt();
                  if (index < 0 || index >= totals.length) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      DateFormat.MMM().format(totals[index].period.startDate),
                      style:
                          TextStyle(fontSize: 10, color: scheme.onSurfaceVariant),
                    ),
                  );
                },
              ),
            ),
          ),
          barGroups: [
            for (var i = 0; i < totals.length; i++)
              BarChartGroupData(
                x: i,
                barsSpace: 3,
                barRods: [
                  BarChartRodData(
                    toY: totals[i].incomeCents / 100.0,
                    color: const Color(0xFF30D158),
                    width: 8,
                    borderRadius: BorderRadius.circular(2),
                  ),
                  BarChartRodData(
                    toY: totals[i].expensesCents / 100.0,
                    color: const Color(0xFFFF453A),
                    width: 8,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _BalanceTrendChart extends StatelessWidget {
  const _BalanceTrendChart({required this.appState});

  final AppState appState;

  @override
  Widget build(BuildContext context) {
    final trend = appState.balanceTrend(days: 30);
    final scheme = Theme.of(context).colorScheme;

    if (trend.isEmpty) {
      return const SizedBox(
        height: 180,
        child: Center(child: Text('No data.')),
      );
    }

    final balances = trend.map((point) => point.balanceCents / 100.0).toList();
    final minY = balances.reduce((a, b) => a < b ? a : b);
    final maxY = balances.reduce((a, b) => a > b ? a : b);
    final padding = ((maxY - minY).abs() * 0.1).clamp(10.0, 1000.0);

    return SizedBox(
      height: 200,
      child: LineChart(
        LineChartData(
          minY: minY - padding,
          maxY: maxY + padding,
          gridData: FlGridData(
            drawVerticalLine: false,
            getDrawingHorizontalLine: (value) => FlLine(
              color: scheme.outlineVariant.withValues(alpha: 0.5),
              strokeWidth: 1,
            ),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 44,
                getTitlesWidget: (value, meta) => Text(
                  value.toInt().toString(),
                  style: TextStyle(fontSize: 10, color: scheme.onSurfaceVariant),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 24,
                interval: 7,
                getTitlesWidget: (value, meta) {
                  final index = value.toInt();
                  if (index < 0 || index >= trend.length) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      DateFormat.Md().format(trend[index].day),
                      style:
                          TextStyle(fontSize: 10, color: scheme.onSurfaceVariant),
                    ),
                  );
                },
              ),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: [
                for (var i = 0; i < trend.length; i++)
                  FlSpot(i.toDouble(), trend[i].balanceCents / 100.0),
              ],
              isCurved: true,
              barWidth: 2.5,
              color: scheme.primary,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                color: scheme.primary.withValues(alpha: 0.12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopCategoriesChart extends StatelessWidget {
  const _TopCategoriesChart({required this.appState, required this.period});

  final AppState appState;
  final MonthPeriod period;

  @override
  Widget build(BuildContext context) {
    final spending = appState.categorySpending(period).take(5).toList();
    final scheme = Theme.of(context).colorScheme;

    if (spending.isEmpty) {
      return _ChartCard(
        title: 'Top categories',
        child: SizedBox(
          height: 80,
          child: Center(
            child: Text(
              'No expenses this period.',
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
          ),
        ),
      );
    }

    final maxCents = spending.first.amountCents;

    return _ChartCard(
      title: 'Top categories',
      child: Column(
        children: [
          for (final item in spending)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  SizedBox(
                    width: 96,
                    child: Text(
                      item.categoryName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(5),
                      child: LinearProgressIndicator(
                        value: maxCents > 0
                            ? item.amountCents / maxCents
                            : 0,
                        minHeight: 10,
                        color: scheme.primary,
                        backgroundColor: scheme.surfaceContainerHighest,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 80,
                    child: Text(
                      appState.formatMoney(item.amountCents),
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
