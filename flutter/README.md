# Spendly — Flutter

A Flutter port of the Spendly personal finance app (the native SwiftUI version
lives in the repository root). Same feature set, same exact-money guarantees.

## Features

- **Dashboard** — total balance, monthly income/expenses, overall budget
  progress and recent transactions.
- **Transactions** — full CRUD with search, type filter, four sort orders,
  swipe-to-delete with undo, and a details screen.
- **Categories** — system categories are locked; custom categories support
  icon/color picking and safe deletion (blocked while in use).
- **Budgets** — one overall limit plus per-category limits, each with a
  progress bar and over-budget highlighting.
- **Analytics** — five charts (fl_chart): spending by category (pie), daily
  spending (bars), income vs expenses over 6 months, 30-day balance trend
  (line) and top categories.
- **Settings** — currency, light/dark/system appearance, configurable month
  start day (1–28), CSV export, JSON backup export/import and demo data reset.

## Money handling

All amounts are stored as **integer cents**. Parsing converts the user's
locale-aware decimal string directly into cents (no `double` round-trip), and
formatting only converts to `double` at display time. This keeps totals exact
even for values beyond IEEE-754 precision.

## Architecture

```
lib/
  core/            money, currency formatting, month periods, validation
  domain/          models + pure calculation services (no Flutter deps)
  data/            persistence models, JSON store, import/export, sample data
  presentation/    AppState view-model, theme, widgets, feature screens
```

State flows through `provider`: `SpendlyStore` (single source of truth,
persists to a JSON document) is wrapped by `AppState`, which exposes derived
presentation data.

## Running

```bash
flutter pub get
flutter run                  # iOS simulator, Android emulator or device
```

Verified on iOS simulator and Android emulator (Pixel 9a, debug APK).

## Tests

```bash
flutter analyze      # zero issues
flutter test         # 54 unit + widget tests
```

Unit tests cover money parsing/formatting, validation, month periods,
financial and budget calculations, the store (seeding, CRUD, category
protection, reset) and backup/CSV round-trips. Widget tests cover the
dashboard, tab navigation, the add-transaction flow, editor validation and
search.
