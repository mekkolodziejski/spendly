import Foundation
import Observation
import SwiftData

/// Form state for creating or editing a transaction.
@Observable
final class TransactionEditorModel {
    var amountText: String
    var type: TransactionType
    var date: Date
    var descriptionText: String
    var notes: String
    var category: Category?

    let currencyCode: String
    private let existing: Transaction?

    init(transaction: Transaction?, categories: [Category], currencyCode: String) {
        self.existing = transaction
        self.currencyCode = currencyCode

        if let transaction {
            amountText = (transaction.amount as NSDecimalNumber).stringValue
            type = transaction.type
            date = transaction.date
            descriptionText = transaction.descriptionText
            notes = transaction.notes ?? ""
            category = transaction.category
        } else {
            amountText = ""
            type = .expense
            date = .now
            descriptionText = ""
            notes = ""
            category = categories.first { $0.type == .expense }
        }
    }

    var isEditing: Bool { existing != nil }

    func categories(of type: TransactionType, in all: [Category]) -> [Category] {
        all.filter { $0.type == type }
    }

    /// Resets the category when the user switches type and the current
    /// category no longer matches.
    func syncCategory(with all: [Category]) {
        if let category, category.type != type {
            self.category = nil
        }
        if category == nil {
            category = all.first { $0.type == type }
        }
    }

    func validationError() -> TransactionValidationError? {
        do {
            try TransactionValidator.validate(
                amountText: amountText,
                description: descriptionText,
                hasCategory: category != nil,
                date: date
            )
            return nil
        } catch let error as TransactionValidationError {
            return error
        } catch {
            return nil
        }
    }

    func save(into context: ModelContext) throws {
        try TransactionValidator.validate(
            amountText: amountText,
            description: descriptionText,
            hasCategory: category != nil,
            date: date
        )
        guard let amount = AmountParser.parse(amountText) else {
            throw TransactionValidationError.invalidAmount
        }

        let transaction: Transaction
        if let existing {
            transaction = existing
        } else {
            transaction = Transaction(
                amount: amount,
                type: type,
                currencyCode: currencyCode,
                description: "",
                date: date
            )
            context.insert(transaction)
        }

        transaction.amount = amount
        transaction.type = type
        transaction.descriptionText = descriptionText.trimmingCharacters(in: .whitespacesAndNewlines)
        transaction.date = date
        let trimmedNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        transaction.notes = trimmedNotes.isEmpty ? nil : trimmedNotes
        transaction.category = category

        try context.save()
    }
}