import Foundation
import Observation
import SwiftData

/// Form state for creating or editing a category.
@Observable
final class CategoryEditorModel {
    static let symbols: [String] = [
        "cart.fill", "fork.knife", "car.fill", "house.fill", "bolt.fill",
        "gamecontroller.fill", "cross.case.fill", "bag.fill", "banknote.fill",
        "laptopcomputer", "chart.line.uptrend.xyaxis", "gift.fill", "airplane",
        "cup.and.saucer.fill", "film.fill", "dumbbell.fill", "book.fill",
        "wrench.and.screwdriver.fill", "scissors", "pawprint.fill",
        "creditcard.fill", "dollarsign.circle.fill", "square.grid.2x2.fill",
        "ellipsis.circle.fill",
    ]

    static let palette: [String] = [
        "#FF453A", "#FF9500", "#FFD60A", "#34C759", "#64D2FF", "#0A84FF",
        "#5E5CE6", "#BF5AF2", "#FF375F", "#A2845E", "#40C8E0", "#98989D",
    ]

    var name: String
    var type: TransactionType
    var symbolName: String
    var colorHex: String

    let isEditingSystem: Bool
    private let existing: Category?

    init(category: Category?) {
        self.existing = category
        if let category {
            name = category.name
            type = category.type
            symbolName = category.symbolName
            colorHex = category.colorHex
            isEditingSystem = category.isSystem
        } else {
            name = ""
            type = .expense
            symbolName = "circle.fill"
            colorHex = "#0A84FF"
            isEditingSystem = false
        }
    }

    var isEditing: Bool { existing != nil }

    var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var isValid: Bool { !trimmedName.isEmpty }

    func save(into context: ModelContext) {
        guard isValid else { return }
        if let existing {
            existing.name = trimmedName
            existing.type = type
            existing.symbolName = symbolName
            existing.colorHex = colorHex
        } else {
            let category = Category(
                name: trimmedName,
                symbolName: symbolName,
                colorHex: colorHex,
                type: type,
                isSystem: false
            )
            context.insert(category)
        }
        try? context.save()
    }
}