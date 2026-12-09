import SwiftUI
import SwiftData

struct CategoryEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let target: CategoryEditorTarget

    @State private var model: CategoryEditorModel

    init(target: CategoryEditorTarget) {
        self.target = target
        _model = State(initialValue: CategoryEditorModel(category: target.category))
    }

    var body: some View {
        Form {
            Section("Name") {
                TextField("Category name", text: $model.name)
                    .accessibilityIdentifier("category-name-field")
            }

            Section("Type") {
                Picker("Type", selection: $model.type) {
                    ForEach(TransactionType.allCases) { type in
                        Text(type.title).tag(type)
                    }
                }
                .pickerStyle(.segmented)
                .accessibilityLabel("Category type")
            }

            Section("Icon") {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: Theme.spacingM) {
                    ForEach(CategoryEditorModel.symbols, id: \.self) { symbol in
                        Button {
                            model.symbolName = symbol
                        } label: {
                            Image(systemName: symbol)
                                .font(.body)
                                .frame(width: 44, height: 44)
                                .background(
                                    model.symbolName == symbol
                                        ? Color.accentColor.opacity(0.2)
                                        : Color.secondary.opacity(0.1),
                                    in: RoundedRectangle(cornerRadius: 10)
                                )
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(model.symbolName == symbol ? Color.accentColor : .primary)
                        .accessibilityLabel("Icon \(symbol)")
                    }
                }
                .padding(.vertical, Theme.spacingXS)
            }

            Section("Color") {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: Theme.spacingM) {
                    ForEach(CategoryEditorModel.palette, id: \.self) { hex in
                        Button {
                            model.colorHex = hex
                        } label: {
                            ZStack {
                                Circle()
                                    .fill(Color(hex: hex))
                                    .frame(width: 36, height: 36)
                                if model.colorHex == hex {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(.white, .black.opacity(0.3))
                                }
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Color \(hex)")
                    }
                }
                .padding(.vertical, Theme.spacingXS)
            }

            if model.isEditingSystem {
                Section {
                    Label("System categories can be edited but not deleted.", systemImage: "lock.fill")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle(target.isEditing ? "Edit Category" : "New Category")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    model.save(into: modelContext)
                    dismiss()
                }
                .disabled(!model.isValid)
                .accessibilityIdentifier("save-category-button")
            }
        }
    }
}