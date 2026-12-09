import { getStore } from "@/lib/server/db";
import { MonthPeriod } from "@/lib/core/month-period";
import { FinancialCalculator } from "@/lib/domain/financial-calculator";
import { isOverallBudget } from "@/lib/data/models";
import { BudgetsClient } from "@/components/BudgetsClient";
import { Progress, formatterFor } from "@/components/ui";

export const dynamic = "force-dynamic";

export default function BudgetsPage() {
  const store = getStore();
  const data = store.snapshot;
  const period = new MonthPeriod(new Date(), data.settings.monthStartDay);
  const fmt = formatterFor(data.settings.currencyCode);

  const inPeriod = FinancialCalculator.entriesInPeriod(period, data.transactions);
  const spentByCategory = new Map<string, number>();
  let totalSpent = 0;
  for (const t of inPeriod) {
    if (t.type === "EXPENSE") {
      totalSpent += t.amountCents;
      if (t.categoryId) {
        spentByCategory.set(
          t.categoryId,
          (spentByCategory.get(t.categoryId) ?? 0) + t.amountCents,
        );
      }
    }
  }

  const overall = data.budgets.find(isOverallBudget) ?? null;
  const categoryBudgets = data.budgets
    .filter((b) => !isOverallBudget(b))
    .map((budget) => ({
      budget,
      category: store.categoryById(budget.categoryId),
      spentCents: spentByCategory.get(budget.categoryId ?? "") ?? 0,
    }));

  return (
    <main className="container">
      <div>
        <h1 className="page-title">Budgets</h1>
        <p className="page-subtitle">{period.title}</p>
      </div>

      <div className="card">
        <h2>Overall monthly budget</h2>
        {overall ? (
          <>
            <Progress spentCents={totalSpent} limitCents={overall.monthlyLimitCents} />
            <p className="stat-note">
              {fmt.format(totalSpent)} of {fmt.format(overall.monthlyLimitCents)} spent
              {totalSpent > overall.monthlyLimitCents ? (
                <span className="text-expense"> — over budget</span>
              ) : (
                <span className="text-muted">
                  {" "}
                  · {fmt.format(overall.monthlyLimitCents - totalSpent)} left
                </span>
              )}
            </p>
            <div style={{ marginTop: 10 }}>
              <BudgetsClient
                budgetId={overall.id}
                limitCents={overall.monthlyLimitCents}
                categoryId={null}
              />
            </div>
          </>
        ) : (
          <p className="empty">No overall budget set.</p>
        )}
      </div>

      <div className="card">
        <h2>Category budgets</h2>
        {categoryBudgets.length === 0 && (
          <p className="empty">No category budgets yet.</p>
        )}
        <div className="row-list">
          {categoryBudgets.map(({ budget, category, spentCents }) => (
            <div className="row-item" key={budget.id} style={{ flexWrap: "wrap" }}>
              <span className="row-main">
                <span className="row-title">{category?.name ?? "Unknown"}</span>
                <br />
                <span className="row-sub">
                  {fmt.format(spentCents)} of {fmt.format(budget.monthlyLimitCents)}
                </span>
                <div style={{ marginTop: 6 }}>
                  <Progress spentCents={spentCents} limitCents={budget.monthlyLimitCents} />
                </div>
              </span>
              <BudgetsClient
                budgetId={budget.id}
                limitCents={budget.monthlyLimitCents}
                categoryId={budget.categoryId}
              />
            </div>
          ))}
        </div>
      </div>

      <BudgetsClient
        budgetId={null}
        limitCents={null}
        categoryId={null}
        categories={data.categories.filter((c) => c.type === "EXPENSE")}
      />
    </main>
  );
}