import Foundation
import Observation

enum TransactionTypeFilter: String, CaseIterable, Identifiable {
    case all
    case income
    case expense

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: "All Types"
        case .income: "Income"
        case .expense: "Expenses"
        }
    }
}

enum DateRangeFilter: String, CaseIterable, Identifiable {
    case all
    case currentMonth
    case previousMonth
    case last30Days

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: "All Time"
        case .currentMonth: "Current Month"
        case .previousMonth: "Previous Month"
        case .last30Days: "Last 30 Days"
        }
    }
}

enum TransactionSortOption: String, CaseIterable, Identifiable {
    case dateDescending
    case dateAscending
    case amountDescending
    case amountAscending

    var id: String { rawValue }

    var title: String {
        switch self {
        case .dateDescending: "Date (Newest)"
        case .dateAscending: "Date (Oldest)"
        case .amountDescending: "Amount (High–Low)"
        case .amountAscending: "Amount (Low–High)"
        }
    }
}

/// Filter, search and sort state for the transaction list.
@Observable
final class TransactionListViewModel {
    var searchText = ""
    var typeFilter: TransactionTypeFilter = .all
    var categoryFilter: Category?
    var rangeFilter: DateRangeFilter = .all
    var sortOption: TransactionSortOption = .dateDescending

    var hasActiveFilters: Bool {
        typeFilter != .all || categoryFilter != nil || rangeFilter != .all
    }

    func filtered(
        _ transactions: [Transaction],
        startDay: Int,
        now: Date = Date.now,
        calendar: Calendar = .current
    ) -> [Transaction] {
        var result = transactions

        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !query.isEmpty {
            result = result.filter { transaction in
                transaction.descriptionText.lowercased().contains(query)
                    || (transaction.category?.name.lowercased().contains(query) ?? false)
                    || (transaction.notes?.lowercased().contains(query) ?? false)
            }
        }

        switch typeFilter {
        case .all:
            break
        case .income:
            result = result.filter { $0.type == .income }
        case .expense:
            result = result.filter { $0.type == .expense }
        }

        if let categoryFilter {
            result = result.filter { $0.category?.id == categoryFilter.id }
        }

        switch rangeFilter {
        case .all:
            break
        case .currentMonth:
            let period = MonthPeriod(referenceDate: now, startDay: startDay)
            result = result.filter { period.contains($0.date) }
        case .previousMonth:
            let period = MonthPeriod.previous(MonthPeriod(referenceDate: now, startDay: startDay))
            result = result.filter { period.contains($0.date) }
        case .last30Days:
            let cutoff = calendar.date(byAdding: .day, value: -30, to: now) ?? now
            result = result.filter { $0.date >= cutoff }
        }

        switch sortOption {
        case .dateDescending:
            result.sort { $0.date > $1.date }
        case .dateAscending:
            result.sort { $0.date < $1.date }
        case .amountDescending:
            result.sort { $0.amount > $1.amount }
        case .amountAscending:
            result.sort { $0.amount < $1.amount }
        }

        return result
    }
}