import SwiftUI
import SwiftData

/// Identifies what the budget editor should present.
enum BudgetEditorTarget: Identifiable {
    case new(Category?)
    case edit(Budget)

    var id: String {
        switch self {
        case .new(let category): "new-\(category?.id.uuidString ?? "overall")"
        case .edit(let budget): budget.id.uuidString
        }
    }

    var budget: Budget? {
        if case .edit(let budget) = self { return budget }
        return nil
    }

    var isEditing: Bool { budget != nil }
}

struct BudgetEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let target: BudgetEditorTarget
    let availableCategories: [Category]
    let allowsOverallBudget: Bool

    @State private var model: BudgetEditorModel

    init(target: BudgetEditorTarget, availableCategories: [Category], allowsOverallBudget: Bool = true) {
        self.target = target
        self.availableCategories = availableCategories
        self.allowsOverallBudget = allowsOverallBudget
        _model = State(initialValue: BudgetEditorModel(
            budget: target.budget,
            availableCategories: availableCategories
        ))
    }

    var body: some View {
        NavigationStack {
            Form {
                if !model.isEditing {
                    Section("Scope") {
                        Picker("Category", selection: $model.category) {
                            if allowsOverallBudget {
                                Text("Total Monthly Spending").tag(Category?.none)
                            }
                            ForEach(availableCategories) { category in
                                Label(category.name, systemImage: category.symbolName)
                                    .tag(Category?.some(category))
                            }
                        }
                        .accessibilityLabel("Budget category")
                    }
                }

                Section("Monthly Limit") {
                    TextField("0.00", text: $model.amountText)
                        .keyboardType(.decimalPad)
                        .accessibilityIdentifier("budget-amount-field")
                }

                if let error = model.validationError, !model.amountText.isEmpty {
                    Section {
                        Label(error, systemImage: "exclamationmark.triangle.fill")
                            .font(.footnote)
                            .foregroundStyle(.orange)
                    }
                }
            }
            .navigationTitle(target.isEditing ? "Edit Budget" : "New Budget")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        model.save(into: modelContext)
                        dismiss()
                    }
                    .disabled(model.validationError != nil)
                    .accessibilityIdentifier("save-budget-button")
                }
            }
        }
    }
}