# Spendly — Kotlin / Jetpack Compose

Native Android port of Spendly, a personal finance app. Same feature set and
architecture as the iOS (SwiftUI) and Flutter versions, built with Kotlin and
Jetpack Compose (Material 3).

## Features

- **Dashboard** — total balance, current-period income/expenses, monthly budget
  progress, recent transactions.
- **Transactions** — full CRUD, search (description/notes/category), filter
  (all/income/expenses), sort (date/amount), swipe-free delete via details.
- **Categories** — system categories are protected; custom categories support
  icon + color pickers; deletion is blocked while a category is in use.
- **Budgets** — one overall monthly budget plus per-category budgets with
  progress bars and over-budget warnings.
- **Analytics** — five charts drawn with Compose Canvas: spending by category
  (pie), daily spending (bars), income vs expenses over 6 months (grouped
  bars), 30-day balance trend (line), top categories (progress rows).
- **Transaction details** — full record view with edit/delete.
- **Settings** — currency selector, appearance (system/light/dark), configurable
  month start day (1–28), JSON backup export/import via the Storage Access
  Framework, demo data reset.

## Architecture

Mirrors the other ports:

```
app/src/main/java/pixelpulse/spendly/
├── SpendlyApplication.kt   # holds the store, CompositionLocal provider
├── MainActivity.kt         # single activity, Compose entry point
├── core/                   # Money (integer cents), AmountParser,
│                           # MonthPeriod, CurrencyFormatter, Validation
├── domain/                 # pure calculations: FinancialCalculator,
│                           # BudgetCalculator, MonetaryEntry contracts
├── data/                   # Transaction/Category/Budget models with JSON
│                           # (de)serialization, SpendlyStore (StateFlow),
│                           # StorePersistence (file/memory), SampleData,
│                           # ImportExport, CSVExporter
└── ui/                     # theme, charts (Canvas), shared widgets, screens
    └── screens/            # Dashboard, Transactions, Categories, Editor,
                            # Details, Budgets, Analytics, Settings + NavHost
```

Key decisions (same as the iOS/Flutter versions):

- Money is stored and computed as **integer cents** (`Long`); floating point is
  only used for display formatting and chart geometry.
- `MonthPeriod` uses half-open `[start, end)` intervals with a configurable
  start day (1–28).
- `SpendlyStore` is the single source of truth: an immutable `AppData` snapshot
  in a `StateFlow`, persisted to `files/spendly.json` after every mutation.
  Sample data is seeded deterministically on first launch.
- JSON backups are validated on import (`format == "spendly.backup"`); entries
  with existing ids are skipped, invalid entries produce warnings.
- Android's `org.json` turns `null` values into the string `"null"` via
  `optString`, so all decoders use a NULL-aware `stringField` helper.

## Stack

- Kotlin 2.x with **built-in Kotlin support in AGP 9** (no separate
  `org.jetbrains.kotlin.android` plugin) + Compose compiler plugin.
- Jetpack Compose (Material 3) via Compose BOM.
- `androidx.navigation:navigation-compose` for the 5-tab shell.
- `kotlinx-coroutines` for `StateFlow`.
- No third-party chart library — charts are hand-drawn with `Canvas`.

## Building

```bash
./gradlew :app:assembleDebug        # APK
./gradlew :app:testDebugUnitTest    # unit tests (43 tests)
```

Requirements: JDK 17+, Android SDK (compileSdk 37.2 via the AGP 9 minor-version
DSL, build-tools 36+), and an `local.properties` with `sdk.dir` (already
gitignored).

Verified on a Pixel 9a emulator (debug APK): all five tabs, the transaction
editor, details screen and analytics charts render correctly, and data seeded
by the app persists across restarts.

## Tests

`app/src/test/java/pixelpulse/spendly/` mirrors the Flutter/iOS unit suites:

- `core/MoneyTest`, `core/AmountParserTest`, `core/MonthPeriodTest`
- `domain/CalculatorsTest` (financial + budget math)
- `data/StoreTest` (store CRUD, seeding, deletion rules, import/export,
  CSV escaping, NULL-field decoding regressions)
