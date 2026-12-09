import Foundation
import SwiftData

@Model
final class Transaction {
    @Attribute(.unique) var id: UUID
    /// Always stored as a positive value; the sign is derived from `type`.
    var amount: Decimal
    var typeRawValue: String
    var currencyCode: String
    var descriptionText: String
    var date: Date
    var notes: String?
    var createdAt: Date
    var category: Category?

    init(
        id: UUID = UUID(),
        amount: Decimal,
        type: TransactionType,
        currencyCode: String,
        description: String,
        date: Date,
        notes: String? = nil,
        category: Category? = nil,
        createdAt: Date = Date.now
    ) {
        self.id = id
        self.amount = amount
        self.typeRawValue = type.rawValue
        self.currencyCode = currencyCode
        self.descriptionText = description
        self.date = date
        self.notes = notes
        self.category = category
        self.createdAt = createdAt
    }

    var type: TransactionType {
        get { TransactionType(rawValue: typeRawValue) ?? .expense }
        set { typeRawValue = newValue.rawValue }
    }

    /// Signed amount: positive for income, negative for expenses.
    var signedAmount: Decimal {
        type == .income ? amount : -amount
    }
}

extension Transaction: MonetaryEntry, CategorizedEntry {
    var categoryName: String? { category?.name }
}