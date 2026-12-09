# Spendly — Next.js / Node

Web port of Spendly, a personal finance app. Same feature set and money model
as the iOS (SwiftUI), Flutter and Kotlin ports, built with **Next.js (App
Router, server components + server actions)** and plain CSS — no UI or chart
libraries.

## Features

- **Dashboard** — total balance, current-period income/expenses, monthly
  budget progress, spending pie, recent transactions.
- **Transactions** — full CRUD via dialogs, search (description/notes/
  category), filter (all/income/expenses, category), sort (date/amount),
  URL-driven state so filtered views are shareable.
- **Categories** — system categories are protected; custom categories with
  icon + color pickers; deletion blocked while a category is in use.
- **Budgets** — one overall monthly budget plus per-category budgets with
  progress bars and over-budget warnings.
- **Analytics** — five charts drawn as hand-rolled SVG: spending by category
  (pie), daily spending (bars), income vs expenses over 6 months (grouped
  bars), 30-day balance trend (line), top categories.
- **Transaction details** — full record view with edit/delete.
- **Settings** — currency selector, appearance (system/light/dark, with a
  no-flash inline script for system mode), configurable month start day
  (1–28), JSON backup export/import, CSV export, demo data reset.

## Architecture

```
web/
├── app/
│   ├── layout.tsx              # shell: header + nav, theme bootstrap
│   ├── page.tsx                # Dashboard
│   ├── actions.ts              # "use server" mutations (CRUD, settings, import/reset)
│   ├── transactions/           # list (search/filter/sort via searchParams) + [id] details
│   ├── categories/ budgets/ analytics/ settings/
│   └── api/export/route.ts     # JSON backup + CSV download
├── components/                 # client components: editors, charts (SVG), nav, settings
├── lib/
│   ├── core/                   # Money (integer cents), AmountParser,
│   │                           # MonthPeriod, CurrencyFormatter, Validation
│   ├── domain/                 # pure calculations: FinancialCalculator, BudgetCalculator
│   ├── data/                   # models with JSON (de)serialization, SpendlyStore,
│   │                           # SampleData, ImportExport, CSVExporter
│   └── server/db.ts            # process-wide store singleton + file persistence
└── test/                       # node:test unit suites (run via tsx)
```

Key decisions (same as the other ports):

- Money is stored and computed as **integer cents**; floating point is only
  used for display formatting and chart geometry.
- `MonthPeriod` uses half-open `[start, end)` intervals with a configurable
  start day (1–28); all date math is UTC-based to avoid timezone drift.
- `SpendlyStore` is the single source of truth, persisted to
  `data/spendly.json` (gitignored) after every mutation. Sample data is
  seeded deterministically on first launch.
- Pages are server components rendered per request (`dynamic = "force-dynamic"`);
  mutations go through server actions with `revalidatePath`.
- The classic caching model is used (`cacheComponents: false` in
  `next.config.ts`) because the app reads a local file and must always show
  fresh data.

## Stack

- Next.js 16 (App Router, Turbopack), React 19, TypeScript strict.
- No chart library — charts are hand-drawn SVG components.
- No CSS framework — a single `globals.css` with light/dark custom properties.
- Tests: `node:test` + `tsx` (no test framework dependency).

## Building

```bash
npm install
npm run dev        # development server
npm run build      # production build
npm start          # serve the production build
npm test           # 40 unit tests
```

Requires Node 20+. Data lives in `data/spendly.json` and is created on first
run with deterministic sample data.

## Tests

`test/` mirrors the Flutter/Kotlin unit suites:

- `money.test`, `amount-parser.test`, `month-period.test`
- `calculators.test` (financial + budget math)
- `store.test` (CRUD, seeding, deletion rules, settings, CSV escaping)
- `import-export.test` (backup round-trip, duplicate skipping, validation)