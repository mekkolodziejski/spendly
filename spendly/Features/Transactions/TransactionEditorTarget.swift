import SwiftUI

/// Identifies what the transaction editor should present.
enum TransactionEditorTarget: Identifiable {
    case new
    case edit(Transaction)

    var id: String {
        switch self {
        case .new: "new"
        case .edit(let transaction): transaction.id.uuidString
        }
    }

    var transaction: Transaction? {
        if case .edit(let transaction) = self { return transaction }
        return nil
    }

    var isEditing: Bool { transaction != nil }
}

struct TransactionFilterMenu: View {
    @Bindable var viewModel: TransactionListViewModel
    let categories: [Category]

    var body: some View {
        Menu {
            Picker("Type", selection: $viewModel.typeFilter) {
                ForEach(TransactionTypeFilter.allCases) { filter in
                    Text(filter.title).tag(filter)
                }
            }

            Picker("Category", selection: $viewModel.categoryFilter) {
                Text("All Categories").tag(Category?.none)
                ForEach(categories) { category in
                    Text(category.name).tag(Category?.some(category))
                }
            }

            Picker("Date Range", selection: $viewModel.rangeFilter) {
                ForEach(DateRangeFilter.allCases) { filter in
                    Text(filter.title).tag(filter)
                }
            }

            Picker("Sort By", selection: $viewModel.sortOption) {
                ForEach(TransactionSortOption.allCases) { option in
                    Text(option.title).tag(option)
                }
            }
        } label: {
            Image(systemName: viewModel.hasActiveFilters
                  ? "line.3.horizontal.decrease.circle.fill"
                  : "line.3.horizontal.decrease.circle")
        }
        .accessibilityLabel("Filter and sort transactions")
    }
}