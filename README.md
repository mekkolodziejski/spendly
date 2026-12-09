# Spendly

![CI](https://github.com/mekkolodziejski/spendly/actions/workflows/ci.yml/badge.svg)
![Swift](https://img.shields.io/badge/Swift-6.4-F05138?logo=swift&logoColor=white)
![Platforms](https://img.shields.io/badge/platforms-iOS%20%C2%B7%20Flutter%20%C2%B7%20Android%20%C2%B7%20Web-000000)

A polished native iOS personal finance application built with **SwiftUI**, **SwiftData** and the **Charts** framework. Spendly runs completely offline — all data is stored on-device — and demonstrates professional Swift development practices: modular MVVM architecture, exact `Decimal`-based money handling, dependency injection, Swift Concurrency, and an automated test suite.

> Portfolio-grade reference application. No third-party dependencies.

## Features

### Dashboard
- Total balance, monthly income, monthly expenses and net result
- Month switcher (current month and previous months)
- Recent transactions, spending by category, budget progress

### Transactions
- Income and expense transactions with amount, currency, description, category, date and optional notes
- Create, edit, delete
- Search (description, category, notes), filter by type / category / date range, sort by date and amount
- Full input validation with user-facing error messages

### Categories
- Default income and expense categories shipped with the app
- Create and edit custom categories with SF Symbol icons and colors
- Safe deletion: system categories are protected, and categories still referenced by transactions cannot be deleted

### Budgets
- Total monthly spending budget and per-category budgets
- Spending progress, remaining amount, percentage and exceeded-budget highlighting
- Configurable month start day (e.g. budgets can run from the 25th to the 24th)

### Analytics
- Income vs expenses (grouped bars)
- Monthly spending trend (line)
- Category breakdown (horizontal bars)
- Daily spending for the current month
- Historical monthly net-result comparison
- All charts react to the selected 3 / 6 / 12-month range

### Transaction Details
- Dedicated detail screen with all metadata, edit and delete actions

### Settings
- Currency selection (12 common ISO 4217 currencies)
- Appearance (system / light / dark)
- Start-of-month configuration (day 1–28)
- Export transactions to CSV, export/import JSON backups
- Reset demonstration data

### Data
- SwiftData persistence — data survives restarts
- Sample demonstration data seeded on first launch (4 months of activity)
- CSV export (RFC 4180 escaping) and documented JSON backup format with validation, duplicate handling and per-record error reporting

## Architecture

Modular MVVM with a clean separation between presentation, domain and persistence:

```
spendly/
  App/                    # @main entry point, root tab view, bootstrap
  Core/
    DesignSystem/         # Theme, reusable rows, card styling
    Extensions/           # Date, Color(hex:), Category UI helpers
    Utilities/            # MonthPeriod, CurrencyFormatter, validation, AmountParser
  Domain/
    Models/               # TransactionType, MonetaryEntry protocols
    Services/             # FinancialCalculator, BudgetCalculator (pure, Decimal-based)
    Protocols/            # Repository abstractions
  Data/
    Persistence/          # SwiftData models, container factory, sample data
    Repositories/         # SwiftData repository implementations
    ImportExport/         # CSVExporter, JSONBackupService
  Features/
    Dashboard/            # View + @Observable view model + components
    Transactions/         # List, editor, detail, filter/sort view model
    Categories/           # List, editor (symbol/color pickers)
    Budgets/              # List, editor, progress rows
    Analytics/            # Charts screen + view model
    Settings/             # Preferences, export/import, SettingsStore
```

Key decisions:

- **Money is `Decimal` everywhere.** No `Double` touches monetary values; parsing avoids `NSNumber`/`Double` round-trips to keep values exact (e.g. `0.1 + 0.2 == 0.3`).
- **`MonthPeriod`** implements consistent monthly calculation rules with a configurable start day; period boundaries are half-open `[start, end)`.
- **Domain services are pure functions** over the `MonetaryEntry` / `CategorizedEntry` protocols, so calculations are unit-testable without SwiftData.
- **Repositories** (`TransactionRepositoryProtocol`, `CategoryRepositoryProtocol`, `BudgetRepositoryProtocol`) abstract persistence behind injectable SwiftData-backed implementations.
- **`@Observable` view models** (Observation framework) hold UI state; views stay small and composable.
- **Graceful failure**: container creation errors, import errors and validation errors all surface as user-facing messages instead of crashes.

## Data Model

| Model | Fields | Notes |
|---|---|---|
| `Transaction` | `id: UUID`, `amount: Decimal` (always positive), `type` (income/expense), `currencyCode`, `descriptionText`, `date`, `notes?`, `createdAt`, `category?` | Sign is derived from type. `category` uses `.nullify` delete rule. |
| `Category` | `id: UUID`, `name`, `symbolName` (SF Symbol), `colorHex`, `type`, `isSystem`, inverse `transactions` | System categories cannot be deleted. |
| `Budget` | `id: UUID`, `monthlyLimit: Decimal`, `category?` | `category == nil` means the total monthly budget. |

Schema versioning is prepared in `ModelContainerFactory` (`schemaVersion`, single configuration) — add a `VersionedSchema` + `MigrationPlan` when the schema changes.

## JSON Backup Format

Exports are UTF-8 JSON documents:

```json
{
  "format": "spendly.backup",
  "version": 1,
  "exportedAt": "2026-12-08T21:00:00Z",
  "categories": [
    { "id": "UUID", "name": "Groceries", "symbolName": "cart.fill",
      "colorHex": "#34C759", "type": "expense", "isSystem": false }
  ],
  "transactions": [
    { "id": "UUID", "amount": "12.34", "type": "expense", "currencyCode": "USD",
      "description": "Coffee", "date": "2026-12-08T10:00:00Z", "notes": null,
      "categoryID": "UUID", "categoryName": "Groceries",
      "createdAt": "2026-12-08T10:00:00Z" }
  ],
  "budgets": [
    { "id": "UUID", "monthlyLimit": "600", "categoryID": "UUID" }
  ]
}
```

Import rules:

- Amounts and limits are **decimal strings** to preserve exact precision.
- Records whose `id` already exists are counted as **duplicates and skipped**.
- Categories are matched by `id`, falling back to case-insensitive `name + type`.
- Invalid records (bad amount, empty description, unknown category, zero budget limit) are **reported individually** and never fail the whole import.
- Unsupported `format` or `version` values throw descriptive errors.

## Requirements

- Xcode 27.0 or later (developed with Xcode 27.2, Swift 6.4) — the project
  uses the Xcode 27 project format
- iOS 26.0+
- No third-party dependencies

## Setup

1. Clone the repository.
2. Open `spendly.xcodeproj` in Xcode.
3. Select the `spendly` scheme and an iOS 26+ simulator (or a device — adjust the signing team in *Signing & Capabilities*).
4. Build & run. Demonstration data is seeded automatically on first launch; you can reset it from **Settings → Reset Demonstration Data**.

## Testing

```bash
# Unit + UI tests
xcodebuild test \
  -project spendly.xcodeproj \
  -scheme spendly \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro'
```

Test suites:

- `spendlyTests` — financial calculations (including decimal-precision and date-boundary edge cases), budget math, transaction validation, amount parsing, CSV/JSON import-export, repository and persistence behavior, sample-data seeding/reset.
- `spendlyUITests` — tab navigation, dashboard summary, add-transaction workflow, transaction detail, settings screen.

## Screenshots

| Dashboard | Budgets |
|---|---|
| ![Dashboard](1.png) | ![Budgets](2.png) |

| Analytics | Settings |
|---|---|
| ![Analytics](3.png) | ![Settings](4.png) |

## Other Platforms

The same app is also implemented in two additional stacks, each in its own
folder with its own README and test suite:

- [`flutter/`](flutter/README.md) — Flutter rewrite (provider + fl_chart),
  verified on iOS simulator and Android emulator.
- [`kotlin/`](kotlin/README.md) — native Kotlin / Jetpack Compose rewrite
  (Material 3, hand-drawn Canvas charts), verified on an Android emulator.
- [`web/`](web/README.md) — Next.js / Node rewrite (App Router, server
  actions, hand-drawn SVG charts), file-backed JSON persistence.

All four share the same architecture and money model: integer-cents math,
half-open month periods, JSON persistence with deterministic sample data.

## License

Spendly is available under the MIT license. See [LICENSE](LICENSE) for more information.