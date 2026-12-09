import Foundation
import Observation
import SwiftUI

enum AppearanceMode: String, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: "System"
        case .light: "Light"
        case .dark: "Dark"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}

enum SupportedCurrency: String, CaseIterable, Identifiable {
    case USD, EUR, GBP, PLN, CHF, JPY, CAD, AUD, SEK, NOK, DKK, CZK

    var id: String { rawValue }

    var displayName: String { "\(rawValue) — \(Self.names[rawValue] ?? rawValue)" }

    private static let names: [String: String] = [
        "USD": "US Dollar",
        "EUR": "Euro",
        "GBP": "British Pound",
        "PLN": "Polish Zloty",
        "CHF": "Swiss Franc",
        "JPY": "Japanese Yen",
        "CAD": "Canadian Dollar",
        "AUD": "Australian Dollar",
        "SEK": "Swedish Krona",
        "NOK": "Norwegian Krone",
        "DKK": "Danish Krone",
        "CZK": "Czech Koruna",
    ]
}

/// User preferences persisted in UserDefaults.
@Observable
final class SettingsStore {
    private let defaults: UserDefaults

    var currencyCode: String {
        didSet { defaults.set(currencyCode, forKey: Keys.currencyCode) }
    }

    var appearance: AppearanceMode {
        didSet { defaults.set(appearance.rawValue, forKey: Keys.appearance) }
    }

    /// Day of the month on which monthly periods start (1...28).
    var monthStartDay: Int {
        didSet { defaults.set(monthStartDay, forKey: Keys.monthStartDay) }
    }

    private enum Keys {
        static let currencyCode = "settings.currencyCode"
        static let appearance = "settings.appearance"
        static let monthStartDay = "settings.monthStartDay"
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults

        let storedCurrency = defaults.string(forKey: Keys.currencyCode) ?? ""
        if SupportedCurrency(rawValue: storedCurrency) != nil {
            currencyCode = storedCurrency
        } else {
            currencyCode = "USD"
        }

        appearance = AppearanceMode(rawValue: defaults.string(forKey: Keys.appearance) ?? "") ?? .system

        let storedDay = defaults.object(forKey: Keys.monthStartDay) as? Int ?? 1
        monthStartDay = min(max(storedDay, MonthPeriod.minimumStartDay), MonthPeriod.maximumStartDay)
    }

    var currencyFormatter: CurrencyFormatter {
        CurrencyFormatter(currencyCode: currencyCode)
    }
}