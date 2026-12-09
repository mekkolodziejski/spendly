import SwiftUI
import Charts
import SwiftData

struct AnalyticsView: View {
    @Environment(SettingsStore.self) private var settings
    @Query(sort: \Transaction.date, order: .reverse) private var transactions: [Transaction]
    @Query(sort: \Category.name) private var categories: [Category]
    @State private var viewModel = AnalyticsViewModel()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Theme.spacingL) {
                    Picker("Range", selection: $viewModel.rangeInMonths) {
                        ForEach(AnalyticsViewModel.rangeOptions, id: \.self) { months in
                            Text("\(months)M").tag(months)
                        }
                    }
                    .pickerStyle(.segmented)
                    .accessibilityLabel("Analytics time range")

                    if transactions.isEmpty {
                        ContentUnavailableView {
                            Label("No Data Yet", systemImage: "chart.bar.xaxis")
                        } description: {
                            Text("Add transactions to see analytics.")
                        }
                        .padding(.top, Theme.spacingL)
                    } else {
                        charts
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, Theme.spacingL)
            }
            .navigationTitle("Analytics")
        }
    }

    @ViewBuilder
    private var charts: some View {
        let periods = viewModel.periods(startDay: settings.monthStartDay)
        let rangeEntries = transactions.filter { transaction in
            periods.contains { $0.contains(transaction.date) }
        }
        let monthly = FinancialCalculator.monthlyTotals(transactions, periods: periods)
        let categorySpending = Array(FinancialCalculator.spendingByCategory(rangeEntries).prefix(8))
        let currentPeriod = periods.last
        let currentPeriodEntries = rangeEntries.filter { transaction in
            currentPeriod?.contains(transaction.date) ?? false
        }
        let daily = FinancialCalculator.dailySpending(currentPeriodEntries)

        ChartCard(title: "Income vs Expenses", systemImage: "chart.bar.fill") {
            Chart {
                ForEach(monthly) { totals in
                    BarMark(
                        x: .value("Month", totals.period.startDate, unit: .month),
                        y: .value("Amount", chartValue(totals.income))
                    )
                    .foregroundStyle(by: .value("Type", "Income"))
                    BarMark(
                        x: .value("Month", totals.period.startDate, unit: .month),
                        y: .value("Amount", chartValue(totals.expenses))
                    )
                    .foregroundStyle(by: .value("Type", "Expenses"))
                }
            }
            .chartForegroundStyleScale(["Income": Theme.income, "Expenses": Theme.expense])
        }

        ChartCard(title: "Spending Trend", systemImage: "chart.xyaxis.line") {
            Chart {
                ForEach(monthly) { totals in
                    LineMark(
                        x: .value("Month", totals.period.startDate, unit: .month),
                        y: .value("Expenses", chartValue(totals.expenses))
                    )
                    .interpolationMethod(.catmullRom)
                    .foregroundStyle(Theme.expense)
                    PointMark(
                        x: .value("Month", totals.period.startDate, unit: .month),
                        y: .value("Expenses", chartValue(totals.expenses))
                    )
                    .foregroundStyle(Theme.expense)
                }
            }
        }

        ChartCard(title: "Category Breakdown", systemImage: "chart.pie.fill") {
            if categorySpending.isEmpty {
                Text("No expenses in the selected range.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Chart(categorySpending) { item in
                    BarMark(
                        x: .value("Amount", chartValue(item.amount)),
                        y: .value("Category", item.categoryName)
                    )
                    .foregroundStyle(color(for: item.categoryName))
                    .annotation(position: .trailing) {
                        Text(settings.currencyFormatter.string(from: item.amount))
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }

        ChartCard(title: "Daily Spending (Current Month)", systemImage: "calendar") {
            if daily.isEmpty {
                Text("No expenses in the current month.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Chart(daily) { item in
                    BarMark(
                        x: .value("Day", item.day, unit: .day),
                        y: .value("Amount", chartValue(item.amount))
                    )
                    .foregroundStyle(Theme.expense.opacity(0.85))
                }
            }
        }

        ChartCard(title: "Monthly Net Result", systemImage: "arrow.left.arrow.right.square.fill") {
            Chart(monthly) { totals in
                BarMark(
                    x: .value("Month", totals.period.startDate, unit: .month),
                    y: .value("Net", chartValue(totals.net))
                )
                .foregroundStyle(totals.net >= 0 ? Theme.income : Theme.expense)
            }
        }
    }

    private func chartValue(_ decimal: Decimal) -> Double {
        NSDecimalNumber(decimal: decimal).doubleValue
    }

    private func color(for categoryName: String) -> Color {
        categories.first { $0.name == categoryName }?.color ?? .accentColor
    }
}