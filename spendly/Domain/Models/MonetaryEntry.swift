import Foundation

/// Minimal monetary record consumed by the financial calculation layer.
/// Keeps domain calculations independent from persistence types.
protocol MonetaryEntry {
    var amount: Decimal { get }
    var type: TransactionType { get }
    var date: Date { get }
}

protocol CategorizedEntry: MonetaryEntry {
    var categoryName: String? { get }
}