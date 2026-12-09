import Foundation
import SwiftData

/// A monthly spending budget. A `nil` category means the budget applies
/// to total monthly spending; otherwise it is category-specific.
@Model
final class Budget {
    @Attribute(.unique) var id: UUID
    var monthlyLimit: Decimal
    var category: Category?

    init(id: UUID = UUID(), monthlyLimit: Decimal, category: Category? = nil) {
        self.id = id
        self.monthlyLimit = monthlyLimit
        self.category = category
    }

    var isOverall: Bool { category == nil }
}