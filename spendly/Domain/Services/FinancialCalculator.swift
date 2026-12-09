import Foundation

struct CategorySpending: Identifiable, Equatable {
    let categoryName: String
    let amount: Decimal

    var id: String { categoryName }
}

struct DailySpending: Identifiable, Equatable {
    let day: Date
    let amount: Decimal

    var id: Date { day }
}

struct MonthlyTotals: Identifiable, Equatable {
    let period: MonthPeriod
    let income: Decimal
    let expenses: Decimal

    var net: Decimal { income - expenses }
    var id: String { period.id }
}

/// Pure financial calculations on `Decimal` values.
/// Income counts positively, expenses negatively; no floating point is involved.
enum FinancialCalculator {
    static func signedAmount(of entry: any MonetaryEntry) -> Decimal {
        entry.type == .income ? entry.amount : -entry.amount
    }

    static func totalBalance(_ entries: [any MonetaryEntry]) -> Decimal {
        entries.reduce(Decimal.zero) { $0 + signedAmount(of: $1) }
    }

    static func income(_ entries: [any MonetaryEntry]) -> Decimal {
        entries.filter { $0.type == .income }.reduce(Decimal.zero) { $0 + $1.amount }
    }

    static func expenses(_ entries: [any MonetaryEntry]) -> Decimal {
        entries.filter { $0.type == .expense }.reduce(Decimal.zero) { $0 + $1.amount }
    }

    static func net(_ entries: [any MonetaryEntry]) -> Decimal {
        income(entries) - expenses(entries)
    }

    static func entries(in period: MonthPeriod, from entries: [any MonetaryEntry]) -> [any MonetaryEntry] {
        entries.filter { period.contains($0.date) }
    }

    static func entries(in interval: DateInterval, from entries: [any MonetaryEntry]) -> [any MonetaryEntry] {
        entries.filter { interval.contains($0.date) }
    }

    /// Expense totals grouped by category, sorted by amount descending.
    static func spendingByCategory(_ entries: [any CategorizedEntry]) -> [CategorySpending] {
        var totals: [String: Decimal] = [:]
        for entry in entries where entry.type == .expense {
            let key = entry.categoryName ?? "Uncategorized"
            totals[key, default: Decimal.zero] += entry.amount
        }
        return totals
            .map { CategorySpending(categoryName: $0.key, amount: $0.value) }
            .sorted { $0.amount > $1.amount }
    }

    /// Expense totals aggregated per calendar day, sorted chronologically.
    static func dailySpending(_ entries: [any MonetaryEntry], calendar: Calendar = .current) -> [DailySpending] {
        var totals: [Date: Decimal] = [:]
        for entry in entries where entry.type == .expense {
            let day = calendar.startOfDay(for: entry.date)
            totals[day, default: Decimal.zero] += entry.amount
        }
        return totals
            .map { DailySpending(day: $0.key, amount: $0.value) }
            .sorted { $0.day < $1.day }
    }

    /// Totals for each of the given periods, in the order provided.
    static func monthlyTotals(_ entries: [any MonetaryEntry], periods: [MonthPeriod]) -> [MonthlyTotals] {
        periods.map { period in
            let inPeriod = FinancialCalculator.entries(in: period, from: entries)
            return MonthlyTotals(period: period, income: income(inPeriod), expenses: expenses(inPeriod))
        }
    }
}