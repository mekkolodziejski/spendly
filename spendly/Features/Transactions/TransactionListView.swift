import SwiftUI
import SwiftData

struct TransactionListView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(SettingsStore.self) private var settings
    @Query(sort: \Transaction.date, order: .reverse) private var transactions: [Transaction]
    @Query(sort: \Category.name) private var categories: [Category]
    @State private var viewModel = TransactionListViewModel()
    @State private var editorTarget: TransactionEditorTarget?
    @State private var showCategories = false

    var body: some View {
        NavigationStack {
            Group {
                if transactions.isEmpty {
                    ContentUnavailableView {
                        Label("No Transactions", systemImage: "list.bullet.rectangle.portrait")
                    } description: {
                        Text("Add your first income or expense to get started.")
                    }
                } else {
                    List {
                        ForEach(visibleTransactions) { transaction in
                            NavigationLink(value: transaction) {
                                TransactionRow(transaction: transaction, currencyFormatter: settings.currencyFormatter)
                            }
                        }
                        .onDelete(perform: delete)
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("Transactions")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showCategories = true
                    } label: {
                        Image(systemName: "tag.fill")
                    }
                    .accessibilityLabel("Manage categories")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    TransactionFilterMenu(viewModel: viewModel, categories: categories)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        editorTarget = .new
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Add transaction")
                    .accessibilityIdentifier("add-transaction")
                }
            }
            .searchable(text: $viewModel.searchText, prompt: "Search transactions")
            .sheet(item: $editorTarget) { target in
                TransactionEditorView(target: target, categories: categories, currencyCode: settings.currencyCode)
            }
            .sheet(isPresented: $showCategories) {
                CategoryListView()
            }
            .navigationDestination(for: Transaction.self) { transaction in
                TransactionDetailView(transaction: transaction)
            }
        }
    }

    private var visibleTransactions: [Transaction] {
        viewModel.filtered(transactions, startDay: settings.monthStartDay)
    }

    private func delete(at offsets: IndexSet) {
        let visible = visibleTransactions
        for index in offsets where visible.indices.contains(index) {
            modelContext.delete(visible[index])
        }
        try? modelContext.save()
    }
}