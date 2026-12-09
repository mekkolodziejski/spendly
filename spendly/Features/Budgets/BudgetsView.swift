import SwiftUI
import SwiftData

struct BudgetsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(SettingsStore.self) private var settings
    @Query private var budgets: [Budget]
    @Query(sort: \Transaction.date, order: .reverse) private var transactions: [Transaction]
    @Query(sort: \Category.name) private var categories: [Category]

    @State private var editorTarget: BudgetEditorTarget?

    private var expenseCategories: [Category] {
        categories.filter { $0.type == .expense }
    }

    private var budgetedCategoryIDs: Set<UUID> {
        Set(budgets.compactMap { $0.category?.id })
    }

    private var unbudgetedCategories: [Category] {
        expenseCategories.filter { !budgetedCategoryIDs.contains($0.id) }
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Monthly Budget") {
                    if let overall = budgets.first(where: { $0.category == nil }) {
                        BudgetProgressRow(
                            title: "Total Spending",
                            progress: overallProgress(for: overall),
                            currencyFormatter: settings.currencyFormatter
                        )
                        .contentShape(Rectangle())
                        .onTapGesture { editorTarget = .edit(overall) }
                    } else {
                        Button {
                            editorTarget = .new(nil)
                        } label: {
                            Label("Set Total Monthly Budget", systemImage: "plus.circle.fill")
                        }
                    }
                }

                Section("Category Budgets") {
                    if categoryBudgets.isEmpty {
                        Text("No category budgets yet.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(categoryBudgets, id: \.budget.id) { item in
                            BudgetProgressRow(
                                title: item.title,
                                progress: item.progress,
                                currencyFormatter: settings.currencyFormatter,
                                color: item.color
                            )
                            .contentShape(Rectangle())
                            .onTapGesture { editorTarget = .edit(item.budget) }
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    delete(item.budget)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                    }

                    if !unbudgetedCategories.isEmpty {
                        Button {
                            editorTarget = .new(unbudgetedCategories.first)
                        } label: {
                            Label("Add Category Budget", systemImage: "plus.circle.fill")
                        }
                    }
                }
            }
            .navigationTitle("Budgets")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        editorTarget = .new(unbudgetedCategories.first)
                    } label: {
                        Image(systemName: "plus")
                    }
                    .disabled(unbudgetedCategories.isEmpty)
                    .accessibilityLabel("Add budget")
                }
            }
            .sheet(item: $editorTarget) { target in
                BudgetEditorView(
                    target: target,
                    availableCategories: expenseCategories,
                    allowsOverallBudget: budgets.first(where: { $0.category == nil }) == nil
                )
            }
        }
    }

    // MARK: - Data

    private var currentPeriod: MonthPeriod {
        MonthPeriod(referenceDate: Date.now, startDay: settings.monthStartDay)
    }

    private var currentMonthExpenses: Decimal {
        let period = currentPeriod
        return FinancialCalculator.expenses(transactions.filter { period.contains($0.date) })
    }

    private func overallProgress(for budget: Budget) -> BudgetProgress {
        BudgetCalculator.progress(spent: currentMonthExpenses, limit: budget.monthlyLimit)
    }

    private var categoryBudgets: [(budget: Budget, title: String, color: Color, progress: BudgetProgress)] {
        let period = currentPeriod
        let monthExpenses = transactions.filter { period.contains($0.date) }
        return budgets
            .filter { $0.category != nil }
            .sorted { ($0.category?.name ?? "") < ($1.category?.name ?? "") }
            .compactMap { budget in
                guard let category = budget.category else { return nil }
                let spent = FinancialCalculator.expenses(
                    monthExpenses.filter { $0.category?.id == category.id }
                )
                return (
                    budget: budget,
                    title: category.name,
                    color: category.color,
                    progress: BudgetCalculator.progress(spent: spent, limit: budget.monthlyLimit)
                )
            }
    }

    private func delete(_ budget: Budget) {
        modelContext.delete(budget)
        try? modelContext.save()
    }
}