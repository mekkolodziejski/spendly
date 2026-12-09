import SwiftUI

// MARK: - Month switcher

struct MonthSwitcher: View {
    let title: String
    let canGoForward: Bool
    let onPrevious: () -> Void
    let onNext: () -> Void

    var body: some View {
        HStack {
            Button(action: onPrevious) {
                Image(systemName: "chevron.left.circle.fill")
                    .font(.title2)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Previous month")

            Spacer()

            Text(title)
                .font(.headline)
                .multilineTextAlignment(.center)

            Spacer()

            Button(action: onNext) {
                Image(systemName: "chevron.right.circle.fill")
                    .font(.title2)
            }
            .buttonStyle(.plain)
            .disabled(!canGoForward)
            .accessibilityLabel("Next month")
        }
        .padding(.horizontal, Theme.spacingS)
    }
}

// MARK: - Summary grid

struct SummaryCard: View {
    let title: String
    let value: String
    var valueColor: Color = .primary
    let systemImage: String

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.spacingS) {
            Label(title, systemImage: systemImage)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.title3.weight(.bold).monospacedDigit())
                .foregroundStyle(valueColor)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
        .accessibilityElement(children: .combine)
    }
}

struct SummaryGrid: View {
    let balance: String
    let income: String
    let expenses: String
    let net: String
    let netColor: Color

    private let columns = [GridItem(.flexible(), spacing: Theme.spacing), GridItem(.flexible(), spacing: Theme.spacing)]

    var body: some View {
        LazyVGrid(columns: columns, spacing: Theme.spacing) {
            SummaryCard(title: "Total Balance", value: balance, systemImage: "wallet.bifold.fill")
            SummaryCard(title: "Income", value: income, valueColor: Theme.income, systemImage: "arrow.down.circle.fill")
            SummaryCard(title: "Expenses", value: expenses, valueColor: Theme.expense, systemImage: "arrow.up.circle.fill")
            SummaryCard(title: "Net Result", value: net, valueColor: netColor, systemImage: "equal.circle.fill")
        }
    }
}

// MARK: - Budget progress

struct BudgetProgressRow: View {
    let title: String
    let progress: BudgetProgress
    let currencyFormatter: CurrencyFormatter
    var color: Color = .accentColor

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.spacingS) {
            HStack {
                Text(title)
                    .font(.subheadline.weight(.medium))
                Spacer()
                Text("\(currencyFormatter.string(from: progress.spent)) / \(currencyFormatter.string(from: progress.limit))")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            ProgressView(value: progress.fraction)
                .tint(progress.isExceeded ? Theme.expense : color)
            HStack {
                if progress.isExceeded {
                    Label("Over budget by \(currencyFormatter.string(from: -progress.remaining))", systemImage: "exclamationmark.triangle.fill")
                        .font(.caption)
                        .foregroundStyle(Theme.expense)
                } else {
                    Text("\(currencyFormatter.string(from: progress.remaining)) remaining")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text("\(Int(NSDecimalNumber(decimal: progress.percentage).doubleValue.rounded()))%")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

struct BudgetProgressCard: View {
    let overallProgress: BudgetProgress?
    let categoryProgresses: [(title: String, progress: BudgetProgress)]
    let currencyFormatter: CurrencyFormatter

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.spacing) {
            HStack {
                Label("Budget", systemImage: "chart.pie.fill")
                    .font(.headline)
                Spacer()
            }
            if let overallProgress {
                BudgetProgressRow(title: "Total Spending", progress: overallProgress, currencyFormatter: currencyFormatter)
                ForEach(categoryProgresses.prefix(3), id: \.title) { item in
                    BudgetProgressRow(
                        title: item.title,
                        progress: item.progress,
                        currencyFormatter: currencyFormatter,
                        color: .orange
                    )
                }
            } else {
                Text("No monthly budget set. Add one in the Budgets tab.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .card()
    }
}

// MARK: - Category spending

struct CategorySpendingCard: View {
    let spending: [CategorySpending]
    let total: Decimal
    let currencyFormatter: CurrencyFormatter
    let categoryColors: [String: Color]

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.spacing) {
            Label("Spending by Category", systemImage: "chart.pie.fill")
                .font(.headline)
            if spending.isEmpty {
                Text("No expenses in this period.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(spending.prefix(5)) { item in
                    CategorySpendingRow(
                        item: item,
                        total: total,
                        currencyFormatter: currencyFormatter,
                        color: categoryColors[item.categoryName] ?? .accentColor
                    )
                }
            }
        }
        .card()
    }
}

struct CategorySpendingRow: View {
    let item: CategorySpending
    let total: Decimal
    let currencyFormatter: CurrencyFormatter
    let color: Color

    private var fraction: Double {
        guard total > 0 else { return 0 }
        return min(max(NSDecimalNumber(decimal: item.amount / total).doubleValue, 0), 1)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.spacingXS) {
            HStack {
                Text(item.categoryName)
                    .font(.subheadline)
                Spacer()
                Text(currencyFormatter.string(from: item.amount))
                    .font(.subheadline.monospacedDigit().weight(.medium))
            }
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.secondary.opacity(0.15))
                    Capsule()
                        .fill(color)
                        .frame(width: max(geometry.size.width * fraction, 4))
                }
            }
            .frame(height: 6)
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Recent transactions

struct RecentTransactionsCard: View {
    let transactions: [Transaction]
    let currencyFormatter: CurrencyFormatter

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.spacing) {
            Label("Recent Transactions", systemImage: "clock.fill")
                .font(.headline)
            if transactions.isEmpty {
                Text("No transactions yet.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(transactions) { transaction in
                    NavigationLink(value: transaction) {
                        TransactionRow(transaction: transaction, currencyFormatter: currencyFormatter)
                    }
                    .buttonStyle(.plain)
                    if transaction.id != transactions.last?.id {
                        Divider()
                    }
                }
            }
        }
        .card()
    }
}