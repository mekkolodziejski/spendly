import Foundation
import Observation
import SwiftData

/// Form state for creating or editing a monthly budget.
@Observable
final class BudgetEditorModel {
    var amountText: String
    var category: Category?

    let existing: Budget?

    init(budget: Budget?, availableCategories: [Category]) {
        self.existing = budget
        if let budget {
            amountText = (budget.monthlyLimit as NSDecimalNumber).stringValue
            category = budget.category
        } else {
            amountText = ""
            category = availableCategories.first
        }
    }

    var isEditing: Bool { existing != nil }

    var validationError: String? {
        let trimmed = amountText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "Enter a monthly limit." }
        guard let amount = AmountParser.parse(trimmed) else { return "Limit must be a positive number." }
        guard amount > 0 else { return "Limit must be a positive number." }
        guard amount <= TransactionValidator.maximumAmount else { return "Limit is too large." }
        return nil
    }

    func save(into context: ModelContext) {
        guard validationError == nil, let amount = AmountParser.parse(amountText) else { return }
        if let existing {
            existing.monthlyLimit = amount
        } else {
            context.insert(Budget(monthlyLimit: amount, category: category))
        }
        try? context.save()
    }
}