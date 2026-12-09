import { TransactionType } from "../domain/models";
import { Category, Transaction } from "./models";
import { toISODate, utcDate, daysInMonth, addMonths } from "../core/month-period";

/** Small deterministic pseudo-random generator (LCG) for sample data. */
export class SeededRandom {
  private state: number;

  constructor(seed: number) {
    this.state = seed;
  }

  next(): number {
    // 32-bit LCG (same shape as the Kotlin port, kept in safe-integer range).
    this.state = (this.state * 1103515245 + 12345) % 2147483648;
    return this.state;
  }

  intInRange(lower: number, upper: number): number {
    if (lower >= upper) return lower;
    const span = upper - lower + 1;
    return lower + (this.next() % span);
  }
}

let idCounter = 0;

/** Deterministic id for sample data so seeds are stable per install. */
function sampleId(prefix: string, index: number): string {
  return `sample-${prefix}-${index}`;
}

/** Provides default categories and demonstration data. */
export const SampleDataService = {
  defaultCategories(): Category[] {
    const defs: Array<
      [name: string, icon: string, color: string, type: TransactionType]
    > = [
      ["Groceries", "groceries", "#34C759", TransactionType.EXPENSE],
      ["Restaurants", "restaurant", "#FF9500", TransactionType.EXPENSE],
      ["Transport", "transport", "#0A84FF", TransactionType.EXPENSE],
      ["Housing", "housing", "#BF5AF2", TransactionType.EXPENSE],
      ["Utilities", "utilities", "#FFD60A", TransactionType.EXPENSE],
      ["Entertainment", "entertainment", "#FF375F", TransactionType.EXPENSE],
      ["Health", "health", "#FF453A", TransactionType.EXPENSE],
      ["Shopping", "shopping", "#5E5CE6", TransactionType.EXPENSE],
      ["Other", "other", "#98989D", TransactionType.EXPENSE],
      ["Salary", "salary", "#30D158", TransactionType.INCOME],
      ["Freelance", "freelance", "#64D2FF", TransactionType.INCOME],
      ["Investments", "investments", "#0A84FF", TransactionType.INCOME],
      ["Other Income", "otherIncome", "#98989D", TransactionType.INCOME],
    ];
    return defs.map(([name, iconName, colorHex, type], index) => ({
      id: sampleId("cat", index),
      name,
      iconName,
      colorHex,
      type,
      isSystem: true,
    }));
  },

  /** Seeds four months of deterministic demonstration activity. */
  sampleTransactions(
    byName: Map<string, Category>,
    currencyCode: string,
    today: Date,
  ): Transaction[] {
    const result: Transaction[] = [];
    const random = new SeededRandom(42);
    let counter = 0;

    const add = (
      name: string,
      type: TransactionType,
      day: number,
      monthOffset: number,
      amountLower: number,
      amountUpper: number,
      description: string,
      notes: string | null = null,
    ) => {
      const category = byName.get(name);
      if (!category) return;
      const anchor = addMonths(
        utcDate(today.getUTCFullYear(), today.getUTCMonth(), 1),
        -monthOffset,
      );
      const limit = daysInMonth(
        anchor.getUTCFullYear(),
        anchor.getUTCMonth(),
      );
      const clampedDay = Math.min(Math.max(day, 1), limit);
      const date = utcDate(
        anchor.getUTCFullYear(),
        anchor.getUTCMonth(),
        clampedDay,
      );
      if (date.getTime() > today.getTime()) return;
      const cents = random.intInRange(amountLower, amountUpper) * 100;
      result.push({
        id: sampleId("tx", counter++),
        amountCents: cents,
        type,
        currencyCode,
        description,
        date: toISODate(date),
        notes,
        categoryId: category.id,
        createdAt: toISODate(date),
      });
    };

    for (let monthOffset = 0; monthOffset <= 3; monthOffset++) {
      add("Salary", TransactionType.INCOME, 1, monthOffset, 5100, 5300, "Monthly salary");
      if (monthOffset % 2 === 0) {
        add("Freelance", TransactionType.INCOME, 14, monthOffset, 600, 1100, "Freelance project");
      }
      if (monthOffset === 1) {
        add("Investments", TransactionType.INCOME, 20, monthOffset, 120, 340, "Dividend payout");
      }

      add("Housing", TransactionType.EXPENSE, 1, monthOffset, 1200, 1200, "Rent");
      add("Utilities", TransactionType.EXPENSE, 5, monthOffset, 120, 190, "Electricity & water");

      for (const day of [3, 9, 16, 23, 28]) {
        add("Groceries", TransactionType.EXPENSE, day, monthOffset, 35, 130, "Grocery run");
      }
      for (const day of [5, 12, 19, 26]) {
        add("Restaurants", TransactionType.EXPENSE, day, monthOffset, 15, 80, "Eating out");
      }
      for (const day of [2, 8, 15, 21, 27]) {
        add("Transport", TransactionType.EXPENSE, day, monthOffset, 4, 38, "Transit & fuel");
      }
      for (const day of [7, 20]) {
        add("Entertainment", TransactionType.EXPENSE, day, monthOffset, 12, 48, "Movies & games");
      }
      for (const day of [11, 24]) {
        add("Shopping", TransactionType.EXPENSE, day, monthOffset, 25, 160, "Shopping");
      }
      if (monthOffset % 2 === 1) {
        add("Health", TransactionType.EXPENSE, 17, monthOffset, 40, 95, "Pharmacy", "Repeat prescription");
      }
    }

    return result.sort((a, b) => a.date.localeCompare(b.date));
  },
};