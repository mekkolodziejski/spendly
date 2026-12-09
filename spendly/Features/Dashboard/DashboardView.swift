import SwiftUI
import SwiftData

struct DashboardView: View {
    @Environment(SettingsStore.self) private var settings
    @Query(sort: \Transaction.date, order: .reverse) private var transactions: [Transaction]
    @Query(sort: \Category.name) private var categories: [Category]
    @Query private var budgets: [Budget]
    @State private var viewModel = DashboardViewModel()

    var body: some View {
        NavigationStack {
            let period = viewModel.period(startDay: settings.monthStartDay)
            let monthEntries = transactions.filter { period.contains($0.date) }
            let monthExpenses = FinancialCalculator.expenses(monthEntries)
            let monthIncome = FinancialCalculator.income(monthEntries)

            ScrollView {
                VStack(spacing: Theme.spacing) {
                    MonthSwitcher(
                        title: period.title,
                        canGoForward: viewModel.canGoForward,
                        onPrevious: viewModel.goBackward,
                        onNext: viewModel.goForward
                    )

                    SummaryGrid(
                        balance: settings.currencyFormatter.string(from: FinancialCalculator.totalBalance(transactions)),
                        income: settings.currencyFormatter.string(from: monthIncome),
                        expenses: settings.currencyFormatter.string(from: monthExpenses),
                        net: settings.currencyFormatter.string(from: monthIncome - monthExpenses),
                        netColor: monthIncome - monthExpenses >= 0 ? Theme.income : Theme.expense
                    )

                    BudgetProgressCard(
                        overallProgress: overallBudgetProgress(monthExpenses: monthExpenses),
                        categoryProgresses: categoryBudgetProgresses(monthEntries: monthEntries),
                        currencyFormatter: settings.currencyFormatter
                    )

                    CategorySpendingCard(
                        spending: FinancialCalculator.spendingByCategory(monthEntries),
                        total: monthExpenses,
                        currencyFormatter: settings.currencyFormatter,
                        categoryColors: categoryColors
                    )

                    RecentTransactionsCard(
                        transactions: Array(transactions.prefix(5)),
                        currencyFormatter: settings.currencyFormatter
                    )
                }
                .padding(.horizontal)
                .padding(.bottom, Theme.spacingL)
            }
            .navigationTitle("Spendly")
            .navigationDestination(for: Transaction.self) { transaction in
                TransactionDetailView(transaction: transaction)
            }
        }
    }

    private var categoryColors: [String: Color] {
        Dictionary(categories.map { ($0.name, $0.color) }, uniquingKeysWith: { first, _ in first })
    }

    private func overallBudgetProgress(monthExpenses: Decimal) -> BudgetProgress? {
        guard let overall = budgets.first(where: { $0.category == nil }) else { return nil }
        return BudgetCalculator.progress(spent: monthExpenses, limit: overall.monthlyLimit)
    }

    private func categoryBudgetProgresses(monthEntries: [Transaction]) -> [(title: String, progress: BudgetProgress)] {
        let categoryBudgets = budgets.compactMap(\.category)
        return categoryBudgets.compactMap { category in
            guard let budget = budgets.first(where: { $0.category?.id == category.id }) else { return nil }
            let spent = FinancialCalculator.expenses(monthEntries.filter { $0.category?.id == category.id })
            let progress = BudgetCalculator.progress(spent: spent, limit: budget.monthlyLimit)
            return (title: category.name, progress: progress)
        }
    }
}

#Preview {
    DashboardView()
        .environment(SettingsStore())
        .modelContainer(for: [Transaction.self, Category.self, Budget.self], inMemory: true)
}