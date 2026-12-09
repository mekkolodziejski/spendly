import { test } from "node:test";
import assert from "node:assert/strict";
import { FinancialCalculator } from "../lib/domain/financial-calculator";
import { budgetProgress, fraction, isExceeded, percentage, remainingCents } from "../lib/domain/budget-calculator";
import { MonthPeriod, parseISODate } from "../lib/core/month-period";
import { TransactionType } from "../lib/domain/models";

const expense = (date: string, cents: number, categoryName: string | null = "Food") => ({
  amountCents: cents,
  type: TransactionType.EXPENSE,
  date,
  categoryName,
});
const income = (date: string, cents: number) => ({
  amountCents: cents,
  type: TransactionType.INCOME,
  date,
  categoryName: null,
});

test("total balance signs income and expenses", () => {
  const entries = [income("2026-06-01", 500000), expense("2026-06-02", 120000)];
  assert.equal(FinancialCalculator.totalBalance(entries), 380000);
});

test("income and expenses split", () => {
  const entries = [income("2026-06-01", 500000), expense("2026-06-02", 120000), expense("2026-06-03", 30000)];
  assert.equal(FinancialCalculator.income(entries), 500000);
  assert.equal(FinancialCalculator.expenses(entries), 150000);
  assert.equal(FinancialCalculator.net(entries), 350000);
});

test("entriesInPeriod filters by month window", () => {
  const period = new MonthPeriod(parseISODate("2026-06-15")!);
  const entries = [
    income("2026-05-31", 100),
    income("2026-06-01", 200),
    income("2026-06-30", 300),
    income("2026-07-01", 400),
  ];
  const inPeriod = FinancialCalculator.entriesInPeriod(period, entries);
  assert.equal(inPeriod.length, 2);
});

test("spendingByCategory groups and sorts descending", () => {
  const entries = [
    expense("2026-06-01", 5000, "Food"),
    expense("2026-06-02", 9000, "Rent"),
    expense("2026-06-03", 2000, "Food"),
    income("2026-06-04", 100000),
  ];
  const result = FinancialCalculator.spendingByCategory(entries);
  assert.equal(result.length, 2);
  assert.equal(result[0].categoryName, "Rent");
  assert.equal(result[0].amountCents, 9000);
  assert.equal(result[1].amountCents, 7000);
});

test("dailySpending aggregates per day", () => {
  const entries = [
    expense("2026-06-01", 1000),
    expense("2026-06-01", 500),
    expense("2026-06-02", 2000),
  ];
  const result = FinancialCalculator.dailySpending(entries);
  assert.equal(result.length, 2);
  assert.equal(result[0].amountCents, 1500);
});

test("monthlyTotals covers each period", () => {
  const periods = MonthPeriod.series(parseISODate("2026-06-15")!, 2);
  const entries = [income("2026-05-15", 100000), income("2026-06-15", 200000)];
  const totals = FinancialCalculator.monthlyTotals(entries, periods);
  assert.equal(totals[0].incomeCents, 100000);
  assert.equal(totals[1].incomeCents, 200000);
});

test("budget progress math", () => {
  const progress = budgetProgress(7500, 10000);
  assert.equal(percentage(progress), 75);
  assert.equal(remainingCents(progress), 2500);
  assert.ok(!isExceeded(progress));
  assert.equal(fraction(progress), 0.75);

  const over = budgetProgress(12000, 10000);
  assert.ok(isExceeded(over));
  assert.equal(fraction(over), 1);
  assert.equal(percentage(over), 120);
});

test("zero limit does not divide by zero", () => {
  assert.equal(percentage(budgetProgress(500, 0)), 0);
  assert.equal(fraction(budgetProgress(500, 0)), 1);
  assert.equal(fraction(budgetProgress(0, 0)), 0);
});