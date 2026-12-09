import { MonthPeriod, parseISODate } from "../core/month-period";
import {
  MonetaryEntry,
  CategorizedEntry,
  isCredit,
  signedCents,
} from "./models";

export interface CategorySpending {
  categoryName: string;
  amountCents: number;
}

export interface DailySpending {
  /** ISO date string. */
  day: string;
  amountCents: number;
}

export interface MonthlyTotals {
  period: MonthPeriod;
  incomeCents: number;
  expensesCents: number;
}

/**
 * Pure financial calculations on integer cents.
 * Income counts positively, expenses negatively; no floating point involved.
 */
export const FinancialCalculator = {
  totalBalance(entries: Iterable<MonetaryEntry>): number {
    let total = 0;
    for (const entry of entries) total += signedCents(entry);
    return total;
  },

  income(entries: Iterable<MonetaryEntry>): number {
    let total = 0;
    for (const entry of entries) {
      if (isCredit(entry.type)) total += entry.amountCents;
    }
    return total;
  },

  expenses(entries: Iterable<MonetaryEntry>): number {
    let total = 0;
    for (const entry of entries) {
      if (!isCredit(entry.type)) total += entry.amountCents;
    }
    return total;
  },

  net(entries: Iterable<MonetaryEntry>): number {
    return this.income(entries) - this.expenses(entries);
  },

  entriesInPeriod<T extends MonetaryEntry>(
    period: MonthPeriod,
    entries: Iterable<T>,
  ): T[] {
    return [...entries].filter((entry) => {
      const date = parseISODate(entry.date);
      return date !== null && period.contains(date);
    });
  },

  entriesInInterval<T extends MonetaryEntry>(
    start: Date,
    end: Date,
    entries: Iterable<T>,
  ): T[] {
    return [...entries].filter((entry) => {
      const date = parseISODate(entry.date);
      return (
        date !== null &&
        date.getTime() >= start.getTime() &&
        date.getTime() < end.getTime()
      );
    });
  },

  /** Expense totals grouped by category, sorted by amount descending. */
  spendingByCategory(
    entries: Iterable<CategorizedEntry>,
  ): CategorySpending[] {
    const totals = new Map<string, number>();
    for (const entry of entries) {
      if (!isCredit(entry.type)) {
        const key = entry.categoryName ?? "Uncategorized";
        totals.set(key, (totals.get(key) ?? 0) + entry.amountCents);
      }
    }
    return [...totals.entries()]
      .map(([categoryName, amountCents]) => ({ categoryName, amountCents }))
      .sort((a, b) => b.amountCents - a.amountCents);
  },

  /** Expense totals aggregated per calendar day, sorted chronologically. */
  dailySpending(entries: Iterable<MonetaryEntry>): DailySpending[] {
    const totals = new Map<string, number>();
    for (const entry of entries) {
      if (!isCredit(entry.type)) {
        totals.set(entry.date, (totals.get(entry.date) ?? 0) + entry.amountCents);
      }
    }
    return [...totals.entries()]
      .sort(([a], [b]) => a.localeCompare(b))
      .map(([day, amountCents]) => ({ day, amountCents }));
  },

  /** Totals for each of the given periods, in the order provided. */
  monthlyTotals(
    entries: MonetaryEntry[],
    periods: MonthPeriod[],
  ): MonthlyTotals[] {
    return periods.map((period) => {
      const inPeriod = this.entriesInPeriod(period, entries);
      return {
        period,
        incomeCents: this.income(inPeriod),
        expensesCents: this.expenses(inPeriod),
      };
    });
  },
};