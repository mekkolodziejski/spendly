import Foundation

enum TransactionValidationError: Error, Equatable, LocalizedError {
    case missingAmount
    case invalidAmount
    case amountOutOfRange
    case emptyDescription
    case missingCategory
    case invalidDate

    var errorDescription: String? {
        switch self {
        case .missingAmount:
            "Enter an amount."
        case .invalidAmount:
            "Amount must be a positive number."
        case .amountOutOfRange:
            "Amount is too large."
        case .emptyDescription:
            "Description can't be empty."
        case .missingCategory:
            "Choose a category."
        case .invalidDate:
            "Choose a valid date."
        }
    }
}

enum TransactionValidator {
    static let maximumAmount: Decimal = 999_999_999_999

    /// Validates transaction input and throws a user-facing error on failure.
    static func validate(
        amountText: String,
        description: String,
        hasCategory: Bool,
        date: Date,
        locale: Locale = .current
    ) throws {
        let trimmedAmount = amountText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedAmount.isEmpty else {
            throw TransactionValidationError.missingAmount
        }
        guard let amount = AmountParser.parse(trimmedAmount, locale: locale) else {
            throw TransactionValidationError.invalidAmount
        }
        guard amount > 0 else {
            throw TransactionValidationError.invalidAmount
        }
        guard amount <= maximumAmount else {
            throw TransactionValidationError.amountOutOfRange
        }
        guard !description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw TransactionValidationError.emptyDescription
        }
        guard hasCategory else {
            throw TransactionValidationError.missingCategory
        }
        guard date != .distantPast else {
            throw TransactionValidationError.invalidDate
        }
    }
}

/// Locale-aware parsing of user-entered monetary amounts.
enum AmountParser {
    /// Parses a locale-formatted amount string into an exact `Decimal`.
    ///
    /// `NumberFormatter` is used for validation, but the value is rebuilt from
    /// the original string to avoid `Double` round-trips that would break
    /// monetary precision (e.g. 1234.56 becoming 1234.5599999999998).
    static func parse(_ string: String, locale: Locale = .current) -> Decimal? {
        let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        let formatter = NumberFormatter()
        formatter.locale = locale
        formatter.numberStyle = .decimal
        formatter.allowsFloats = true
        formatter.usesGroupingSeparator = true
        guard formatter.number(from: trimmed) != nil else { return nil }

        var normalized = trimmed.replacingOccurrences(of: formatter.groupingSeparator, with: "")
        // Locales use different space characters (or nothing) as grouping separators.
        for separator in ["\u{00A0}", "\u{202F}", " "] {
            normalized = normalized.replacingOccurrences(of: separator, with: "")
        }
        if formatter.decimalSeparator != "." {
            normalized = normalized.replacingOccurrences(of: formatter.decimalSeparator, with: ".")
        }
        guard let decimal = Decimal(string: normalized), decimal.isFinite else { return nil }
        return decimal
    }
}