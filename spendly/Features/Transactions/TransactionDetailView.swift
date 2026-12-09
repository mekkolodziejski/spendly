import SwiftUI
import SwiftData

struct TransactionDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(SettingsStore.self) private var settings
    @Query(sort: \Category.name) private var categories: [Category]

    let transaction: Transaction

    @State private var showEditor = false
    @State private var showDeleteConfirmation = false

    var body: some View {
        List {
            Section {
                VStack(spacing: Theme.spacingS) {
                    Image(systemName: transaction.category?.symbolName ?? "questionmark.circle.fill")
                        .font(.largeTitle)
                        .foregroundStyle(transaction.category?.color ?? Color.secondary)
                    Text(settings.currencyFormatter.string(from: transaction.signedAmount))
                        .font(.largeTitle.weight(.bold).monospacedDigit())
                        .foregroundStyle(transaction.type == .income ? Theme.income : Theme.expense)
                    Text(transaction.type.title)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, Theme.spacingS)
                .accessibilityElement(children: .combine)
            }

            Section("Details") {
                LabeledContent("Date", value: transaction.date.formatted(date: .long, time: .omitted))
                LabeledContent("Category", value: transaction.category?.name ?? "None")
                LabeledContent("Currency", value: transaction.currencyCode)
                LabeledContent("Description", value: transaction.descriptionText)
                if let notes = transaction.notes, !notes.isEmpty {
                    LabeledContent("Notes", value: notes)
                }
                LabeledContent("Created", value: transaction.createdAt.formatted(date: .abbreviated, time: .shortened))
            }
        }
        .navigationTitle("Transaction")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showEditor = true
                } label: {
                    Image(systemName: "pencil")
                }
                .accessibilityLabel("Edit transaction")
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button(role: .destructive) {
                    showDeleteConfirmation = true
                } label: {
                    Image(systemName: "trash")
                }
                .accessibilityLabel("Delete transaction")
            }
        }
        .confirmationDialog("Delete this transaction?", isPresented: $showDeleteConfirmation, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                delete()
            }
        } message: {
            Text("\"\(transaction.descriptionText)\" will be permanently removed.")
        }
        .sheet(isPresented: $showEditor) {
            TransactionEditorView(
                target: .edit(transaction),
                categories: categories,
                currencyCode: settings.currencyCode
            )
        }
    }

    private func delete() {
        modelContext.delete(transaction)
        try? modelContext.save()
        dismiss()
    }
}