import SwiftUI
import SwiftData

struct TransactionEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(SettingsStore.self) private var settings

    let target: TransactionEditorTarget
    let categories: [Category]

    @State private var model: TransactionEditorModel
    @State private var saveFailedMessage: String?

    init(target: TransactionEditorTarget, categories: [Category], currencyCode: String) {
        self.target = target
        self.categories = categories
        _model = State(initialValue: TransactionEditorModel(
            transaction: target.transaction,
            categories: categories,
            currencyCode: currencyCode
        ))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Type", selection: $model.type) {
                        ForEach(TransactionType.allCases) { type in
                            Text(type.title).tag(type)
                        }
                    }
                    .pickerStyle(.segmented)
                    .accessibilityLabel("Transaction type")
                }

                Section("Amount") {
                    HStack {
                        TextField("0.00", text: $model.amountText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .accessibilityIdentifier("transaction-amount-field")
                        Text(settings.currencyCode)
                            .foregroundStyle(.secondary)
                    }

                    DatePicker("Date", selection: $model.date, displayedComponents: .date)

                    Picker("Category", selection: $model.category) {
                        Text("Select Category").tag(Category?.none)
                        ForEach(model.categories(of: model.type, in: categories)) { category in
                            Label(category.name, systemImage: category.symbolName)
                                .tag(Category?.some(category))
                        }
                    }
                }

                Section("Details") {
                    TextField("Description", text: $model.descriptionText)
                        .accessibilityIdentifier("transaction-description-field")

                    TextField("Notes (optional)", text: $model.notes, axis: .vertical)
                        .lineLimit(3...6)
                }

                if let error = model.validationError(), !model.amountText.isEmpty || !model.descriptionText.isEmpty {
                    Section {
                        Label(error.errorDescription ?? "Invalid input", systemImage: "exclamationmark.triangle.fill")
                            .font(.footnote)
                            .foregroundStyle(.orange)
                    }
                }
            }
            .navigationTitle(target.isEditing ? "Edit Transaction" : "New Transaction")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .accessibilityIdentifier("save-transaction-button")
                }
            }
            .onChange(of: model.type) {
                model.syncCategory(with: categories)
            }
            .alert("Could Not Save", isPresented: Binding(
                get: { saveFailedMessage != nil },
                set: { if !$0 { saveFailedMessage = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(saveFailedMessage ?? "")
            }
        }
    }

    private func save() {
        do {
            try model.save(into: modelContext)
            dismiss()
        } catch let error as TransactionValidationError {
            saveFailedMessage = error.errorDescription
        } catch {
            saveFailedMessage = error.localizedDescription
        }
    }
}