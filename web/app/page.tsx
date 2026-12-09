import Link from "next/link";
import { getStore } from "@/lib/server/db";
import { MonthPeriod } from "@/lib/core/month-period";
import { FinancialCalculator } from "@/lib/domain/financial-calculator";
import { isOverallBudget } from "@/lib/data/models";
import { isCredit } from "@/lib/domain/models";
import { CategoryBadge } from "@/components/CategoryBadge";
import { PieChart } from "@/components/Charts";
import { Progress, formatterFor } from "@/components/ui";

export const dynamic = "force-dynamic";

export default function DashboardPage() {
  const store = getStore();
  const data = store.snapshot;
  const period = new MonthPeriod(new Date(), data.settings.monthStartDay);
  const fmt = formatterFor(data.settings.currencyCode);

  const inPeriod = FinancialCalculator.entriesInPeriod(period, data.transactions);
  const balance = FinancialCalculator.totalBalance(data.transactions);
  const income = FinancialCalculator.income(inPeriod);
  const expenses = FinancialCalculator.expenses(inPeriod);
  const net = income - expenses;

  const colorByName = new Map(
    data.categories.map((c) => [c.name, c.colorHex] as const),
  );
  const spending = FinancialCalculator.spendingByCategory(
    inPeriod.map((t) => ({
      ...t,
      categoryName: store.categoryById(t.categoryId)?.name ?? null,
    })),
  );

  const recent = [...data.transactions]
    .sort((a, b) => b.date.localeCompare(a.date) || b.createdAt.localeCompare(a.createdAt))
    .slice(0, 6);

  const overall = data.budgets.find(isOverallBudget);
  const overallSpent = overall
    ? FinancialCalculator.expenses(FinancialCalculator.entriesInPeriod(period, data.transactions))
    : 0;

  return (
    <main className="container">
      <div>
        <h1 className="page-title">Dashboard</h1>
        <p className="page-subtitle">{period.title}</p>
      </div>

      <div className="grid-2">
        <div className="card">
          <p className="stat-label">Total balance</p>
          <p className={`stat-value ${balance >= 0 ? "" : "text-expense"}`}>
            {fmt.format(balance)}
          </p>
        </div>
        <div className="card">
          <p className="stat-label">Net this period</p>
          <p className={`stat-value ${net >= 0 ? "text-income" : "text-expense"}`}>
            {fmt.format(net)}
          </p>
          <p className="stat-note">
            <span className="text-income">{fmt.format(income)}</span> in ·{" "}
            <span className="text-expense">{fmt.format(expenses)}</span> out
          </p>
        </div>
      </div>

      {overall && (
        <div className="card">
          <h2>Monthly budget</h2>
          <Progress spentCents={overallSpent} limitCents={overall.monthlyLimitCents} />
          <p className="stat-note">
            {fmt.format(overallSpent)} of {fmt.format(overall.monthlyLimitCents)} spent
            {overallSpent > overall.monthlyLimitCents ? (
              <span className="text-expense"> — over budget</span>
            ) : null}
          </p>
        </div>
      )}

      <div className="grid-2">
        <div className="card">
          <h2>Spending by category</h2>
          <PieChart
            slices={spending}
            colorByName={colorByName}
            format={(c) => fmt.format(c)}
          />
        </div>
        <div className="card">
          <h2>Recent transactions</h2>
          <div className="row-list">
            {recent.length === 0 && <p className="empty">No transactions yet.</p>}
            {recent.map((t) => {
              const category = store.categoryById(t.categoryId);
              return (
                <Link key={t.id} href={`/transactions/${t.id}`} className="row-item clickable">
                  {category && <CategoryBadge category={category} />}
                  <span className="row-main">
                    <span className="row-title">{t.description}</span>
                    <br />
                    <span className="row-sub">
                      {category?.name ?? "Uncategorized"} · {t.date}
                    </span>
                  </span>
                  <span className={`row-amount ${isCredit(t.type) ? "text-income" : "text-expense"}`}>
                    {isCredit(t.type) ? "+" : "−"}
                    {fmt.format(t.amountCents)}
                  </span>
                </Link>
              );
            })}
          </div>
        </div>
      </div>
    </main>
  );
}