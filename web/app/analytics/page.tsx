import { getStore } from "@/lib/server/db";
import { MonthPeriod, addDays, toISODate, todayUTC } from "@/lib/core/month-period";
import { FinancialCalculator } from "@/lib/domain/financial-calculator";
import { signedCents } from "@/lib/domain/models";
import {
  PieChart,
  DailyBarChart,
  MonthlyGroupedBarChart,
  BalanceLineChart,
  TopCategoriesChart,
} from "@/components/Charts";
import { formatterFor } from "@/components/ui";

export const dynamic = "force-dynamic";

export default function AnalyticsPage() {
  const store = getStore();
  const data = store.snapshot;
  const fmt = formatterFor(data.settings.currencyCode);
  const today = todayUTC();
  const period = new MonthPeriod(today, data.settings.monthStartDay);

  const colorByName = new Map(
    data.categories.map((c) => [c.name, c.colorHex] as const),
  );

  // 1. Spending by category (current period).
  const inPeriod = FinancialCalculator.entriesInPeriod(period, data.transactions);
  const categorized = inPeriod.map((t) => ({
    ...t,
    categoryName: store.categoryById(t.categoryId)?.name ?? null,
  }));
  const spending = FinancialCalculator.spendingByCategory(categorized);

  // 2. Daily spending (last 30 days).
  const thirtyDaysAgo = addDays(today, -29);
  const daily = FinancialCalculator.dailySpending(
    FinancialCalculator.entriesInInterval(thirtyDaysAgo, addDays(today, 1), data.transactions),
  );

  // 3. Income vs expenses over 6 months.
  const months = MonthPeriod.series(today, 6, data.settings.monthStartDay);
  const monthlyTotals = FinancialCalculator.monthlyTotals(data.transactions, months);

  // 4. Balance trend over the last 30 days (running balance per day).
  const startBalance = FinancialCalculator.totalBalance(
    data.transactions.filter((t) => t.date < toISODate(thirtyDaysAgo)),
  );
  const trendPoints: Array<{ day: string; balanceCents: number }> = [];
  let running = startBalance;
  for (let i = 0; i < 30; i++) {
    const day = addDays(thirtyDaysAgo, i);
    const iso = toISODate(day);
    running += data.transactions
      .filter((t) => t.date === iso)
      .reduce((sum, t) => sum + signedCents(t), 0);
    trendPoints.push({ day: iso, balanceCents: running });
  }

  return (
    <main className="container">
      <div>
        <h1 className="page-title">Analytics</h1>
        <p className="page-subtitle">{period.title}</p>
      </div>

      <div className="card">
        <h2>Spending by category</h2>
        <PieChart slices={spending} colorByName={colorByName} format={(c) => fmt.format(c)} />
      </div>

      <div className="card">
        <h2>Daily spending (last 30 days)</h2>
        <DailyBarChart days={daily} format={(c) => fmt.format(c)} />
      </div>

      <div className="card">
        <h2>Income vs expenses (6 months)</h2>
        <MonthlyGroupedBarChart totals={monthlyTotals} format={(c) => fmt.format(c)} />
      </div>

      <div className="card">
        <h2>Balance trend (30 days)</h2>
        <BalanceLineChart points={trendPoints} format={(c) => fmt.format(c)} />
      </div>

      <div className="card">
        <h2>Top categories</h2>
        <TopCategoriesChart
          slices={spending}
          colorByName={colorByName}
          format={(c) => fmt.format(c)}
        />
      </div>
    </main>
  );
}