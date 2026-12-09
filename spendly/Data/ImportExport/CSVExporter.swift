import Foundation

/// Exports transactions as CSV. Amounts are written as plain decimal strings
/// (no grouping separators) and dates as ISO 8601 for machine readability.
enum CSVExporter {
    nonisolated static let header = "Date,Type,Amount,Currency,Description,Category,Notes"

    nonisolated static func export(_ transactions: [Transaction]) -> String {
        var lines = [header]
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        for transaction in transactions.sorted(by: { $0.date < $1.date }) {
            let fields = [
                formatter.string(from: transaction.date),
                transaction.type.rawValue,
                (transaction.amount as NSDecimalNumber).stringValue,
                transaction.currencyCode,
                transaction.descriptionText,
                transaction.category?.name ?? "",
                transaction.notes ?? "",
            ]
            lines.append(fields.map(escape).joined(separator: ","))
        }
        return lines.joined(separator: "\n")
    }

    /// RFC 4180 escaping: fields containing commas, quotes or newlines are quoted.
    nonisolated static func escape(_ field: String) -> String {
        if field.contains(where: { $0 == "," || $0 == "\"" || $0 == "\n" || $0 == "\r" }) {
            return "\"" + field.replacingOccurrences(of: "\"", with: "\"\"") + "\""
        }
        return field
    }
}