import Foundation

/// Formats `Decimal` values as currency strings using the user's locale.
struct CurrencyFormatter {
    let currencyCode: String
    private let formatter: NumberFormatter

    init(currencyCode: String, locale: Locale = .current) {
        self.currencyCode = currencyCode
        let formatter = NumberFormatter()
        formatter.locale = locale
        formatter.numberStyle = .currency
        formatter.currencyCode = currencyCode
        self.formatter = formatter
    }

    func string(from value: Decimal) -> String {
        formatter.string(from: value as NSDecimalNumber) ?? Self.plain(value)
    }

    /// Plain decimal string with grouping, used in charts and CSV exports.
    static func plain(_ value: Decimal) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 2
        return formatter.string(from: value as NSDecimalNumber) ?? "\(value)"
    }
}