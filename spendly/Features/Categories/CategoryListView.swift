import SwiftUI
import SwiftData

/// Identifies what the category editor should present.
enum CategoryEditorTarget: Identifiable {
    case new
    case edit(Category)

    var id: String {
        switch self {
        case .new: "new"
        case .edit(let category): category.id.uuidString
        }
    }

    var category: Category? {
        if case .edit(let category) = self { return category }
        return nil
    }

    var isEditing: Bool { category != nil }
}

struct CategoryRow: View {
    let category: Category

    var body: some View {
        HStack(spacing: Theme.spacingM) {
            ZStack {
                Circle()
                    .fill(category.color.opacity(0.15))
                Image(systemName: category.symbolName)
                    .font(.subheadline)
                    .foregroundStyle(category.color)
            }
            .frame(width: 34, height: 34)

            VStack(alignment: .leading, spacing: 2) {
                Text(category.name)
                    .font(.body.weight(.medium))
                if category.isSystem {
                    Text("System category")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            Text("\(category.transactions.count)")
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Capsule().fill(Color.secondary.opacity(0.12)))
        }
        .accessibilityElement(children: .combine)
    }
}

struct CategoryListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Category.name) private var categories: [Category]
    @State private var editorTarget: CategoryEditorTarget?
    @State private var blockedDeletionName: String?

    var body: some View {
        NavigationStack {
            List {
                ForEach(TransactionType.allCases) { type in
                    let items = categories.filter { $0.type == type }
                    if !items.isEmpty {
                        Section(type.title) {
                            ForEach(items) { category in
                                NavigationLink(value: category) {
                                    CategoryRow(category: category)
                                }
                                .contextMenu {
                                    if !category.isSystem {
                                        Button(role: .destructive) {
                                            attemptDelete(category)
                                        } label: {
                                            Label("Delete", systemImage: "trash")
                                        }
                                    }
                                }
                                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                    if !category.isSystem {
                                        Button(role: .destructive) {
                                            attemptDelete(category)
                                        } label: {
                                            Label("Delete", systemImage: "trash")
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Categories")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        editorTarget = .new
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Add category")
                }
            }
            .sheet(item: $editorTarget) { target in
                CategoryEditorView(target: target)
            }
            .navigationDestination(for: Category.self) { category in
                CategoryEditorView(target: .edit(category))
            }
            .alert("Category In Use", isPresented: Binding(
                get: { blockedDeletionName != nil },
                set: { if !$0 { blockedDeletionName = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("\"\(blockedDeletionName ?? "")\" is still used by transactions and can't be deleted.")
            }
        }
    }

    private func attemptDelete(_ category: Category) {
        guard !category.isSystem else { return }
        guard category.transactions.isEmpty else {
            blockedDeletionName = category.name
            return
        }
        modelContext.delete(category)
        try? modelContext.save()
    }
}