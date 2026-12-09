import Foundation

struct BudgetProgress: Equatable {
    let spent: Decimal
    let limit: Decimal

    var remaining: Decimal { limit - spent }
    var isExceeded: Bool { spent > limit }

    /// Percentage of the limit spent. May exceed 100 when over budget.
    var percentage: Decimal {
        guard limit > 0 else { return 0 }
        return (spent / limit) * 100
    }

    /// Clamped 0...1 fraction suitable for progress bars.
    var fraction: Double {
        guard limit > 0 else { return spent > 0 ? 1 : 0 }
        let value = NSDecimalNumber(decimal: spent / limit).doubleValue
        return min(max(value, 0), 1)
    }
}

enum BudgetCalculator {
    /// Builds progress for a budget. Negative spent/limit values are clamped to zero.
    static func progress(spent: Decimal, limit: Decimal) -> BudgetProgress {
        BudgetProgress(spent: max(spent, Decimal.zero), limit: max(limit, Decimal.zero))
    }
}