import { MonthPeriod } from "../core/month-period";
import { todayUTC } from "../core/month-period";
import { TransactionType } from "../domain/models";
import {
  Budget,
  Category,
  Transaction,
  budgetFromJSON,
  budgetToJSON,
  categoryFromJSON,
  categoryToJSON,
  transactionFromJSON,
  transactionToJSON,
} from "./models";
import { StorePersistence } from "./persistence";
import { SampleDataService } from "./sample-data";
import { ParsedBackup, exportFrom, parseBackup } from "./import-export";

export interface AppSettings {
  currencyCode: string;
  appearance: Appearance;
  monthStartDay: number;
}

export enum Appearance {
  SYSTEM = "SYSTEM",
  LIGHT = "LIGHT",
  DARK = "DARK",
}

export function defaultSettings(): AppSettings {
  return {
    currencyCode: "USD",
    appearance: Appearance.SYSTEM,
    monthStartDay: 1,
  };
}

export function settingsFromJSON(
  json: Record<string, unknown> | null | undefined,
): AppSettings {
  if (!json) return defaultSettings();
  const appearanceValue = json.appearance;
  const appearance =
    appearanceValue === "LIGHT" || appearanceValue === "DARK"
      ? (appearanceValue as Appearance)
      : Appearance.SYSTEM;
  const monthStartDayRaw = json.monthStartDay;
  const monthStartDay =
    typeof monthStartDayRaw === "number" &&
    Number.isInteger(monthStartDayRaw)
      ? Math.min(Math.max(monthStartDayRaw, MonthPeriod.MIN_START_DAY), MonthPeriod.MAX_START_DAY)
      : 1;
  return {
    currencyCode:
      typeof json.currencyCode === "string" && json.currencyCode.length > 0
        ? json.currencyCode
        : "USD",
    appearance,
    monthStartDay,
  };
}

export function settingsToJSON(settings: AppSettings): Record<string, unknown> {
  return {
    currencyCode: settings.currencyCode,
    appearance: settings.appearance,
    monthStartDay: settings.monthStartDay,
  };
}

/** Immutable snapshot of everything the app displays. */
export interface AppData {
  transactions: Transaction[];
  categories: Category[];
  budgets: Budget[];
  settings: AppSettings;
}

export function emptyAppData(): AppData {
  return {
    transactions: [],
    categories: [],
    budgets: [],
    settings: defaultSettings(),
  };
}

export enum CategoryDeletionResult {
  DELETED = "DELETED",
  SYSTEM_PROTECTED = "SYSTEM_PROTECTED",
  IN_USE = "IN_USE",
}

export interface ImportSummary {
  transactions: number;
  categories: number;
  budgets: number;
  skipped: number;
}

/**
 * Single source of truth for app data. Holds categories, transactions,
 * budgets and settings; persists to JSON after every mutation.
 */
export class SpendlyStore {
  private data: AppData = emptyAppData();
  private sampleDataSeeded = false;

  constructor(private readonly persistence: StorePersistence) {
    this.load();
  }

  get snapshot(): AppData {
    return this.data;
  }

  private load(): void {
    const document = this.persistence.read();
    if (document !== null) {
      this.data = this.decode(document);
      this.sampleDataSeeded = document.sampleDataSeeded === true;
    }
    if (
      !this.sampleDataSeeded &&
      this.data.categories.length === 0 &&
      this.data.transactions.length === 0
    ) {
      this.seedInto(this.data);
      this.sampleDataSeeded = true;
      this.persist();
    }
  }

  private decode(document: Record<string, unknown>): AppData {
    const list = <T>(
      key: string,
      decode: (json: Record<string, unknown>) => T | null,
    ): T[] => {
      const array = document[key];
      if (!Array.isArray(array)) return [];
      const result: T[] = [];
      for (const element of array) {
        if (typeof element !== "object" || element === null) continue;
        const decoded = decode(element as Record<string, unknown>);
        if (decoded !== null) result.push(decoded);
      }
      return result;
    };
    return {
      transactions: list("transactions", transactionFromJSON),
      categories: list("categories", categoryFromJSON),
      budgets: list("budgets", budgetFromJSON),
      settings: settingsFromJSON(
        (document.settings as Record<string, unknown>) ?? null,
      ),
    };
  }

  private seedInto(data: AppData): void {
    const categories = [...data.categories, ...SampleDataService.defaultCategories()];
    const byName = new Map(categories.map((c) => [c.name, c]));
    const transactions = [
      ...data.transactions,
      ...SampleDataService.sampleTransactions(
        byName,
        data.settings.currencyCode,
        todayUTC(),
      ),
    ];
    const budgets = [...data.budgets];
    const groceries = byName.get("Groceries");
    const restaurants = byName.get("Restaurants");
    const transport = byName.get("Transport");
    if (groceries) budgets.push({ id: sampleBudgetId("g"), monthlyLimitCents: 60_000, categoryId: groceries.id });
    if (restaurants) budgets.push({ id: sampleBudgetId("r"), monthlyLimitCents: 30_000, categoryId: restaurants.id });
    if (transport) budgets.push({ id: sampleBudgetId("t"), monthlyLimitCents: 25_000, categoryId: transport.id });
    budgets.push({ id: sampleBudgetId("o"), monthlyLimitCents: 300_000, categoryId: null });
    this.data = { ...data, categories, transactions, budgets };
  }

  private persist(): void {
    const data = this.data;
    this.persistence.write({
      version: 1,
      sampleDataSeeded: this.sampleDataSeeded,
      settings: settingsToJSON(data.settings),
      categories: data.categories.map(categoryToJSON),
      transactions: data.transactions.map(transactionToJSON),
      budgets: data.budgets.map(budgetToJSON),
    });
  }

  private mutate(block: (data: AppData) => AppData): void {
    this.data = block(this.data);
    this.persist();
  }

  // MARK: - Reads

  categoryById(id: string | null): Category | null {
    if (id === null) return null;
    return this.data.categories.find((c) => c.id === id) ?? null;
  }

  transactionsInPeriod(period: MonthPeriod): Transaction[] {
    return this.data.transactions.filter((t) => {
      const date = new Date(`${t.date}T00:00:00Z`);
      return period.contains(date);
    });
  }

  get overallBudget(): Budget | null {
    return this.data.budgets.find((b) => b.categoryId === null) ?? null;
  }

  get categoryBudgets(): Budget[] {
    return this.data.budgets.filter((b) => b.categoryId !== null);
  }

  // MARK: - Transactions

  addTransaction(transaction: Transaction): void {
    this.mutate((d) => ({
      ...d,
      transactions: [...d.transactions, transaction],
    }));
  }

  updateTransaction(updated: Transaction): void {
    this.mutate((d) => ({
      ...d,
      transactions: d.transactions.map((t) =>
        t.id === updated.id ? updated : t,
      ),
    }));
  }

  deleteTransaction(id: string): void {
    this.mutate((d) => ({
      ...d,
      transactions: d.transactions.filter((t) => t.id !== id),
    }));
  }

  // MARK: - Categories

  addCategory(category: Category): void {
    this.mutate((d) => ({ ...d, categories: [...d.categories, category] }));
  }

  updateCategory(updated: Category): void {
    this.mutate((d) => ({
      ...d,
      categories: d.categories.map((c) =>
        c.id === updated.id ? updated : c,
      ),
    }));
  }

  /** Deletes a custom category that is not referenced by transactions. */
  deleteCategory(id: string): CategoryDeletionResult {
    const category = this.categoryById(id);
    if (category === null) return CategoryDeletionResult.DELETED;
    if (category.isSystem) return CategoryDeletionResult.SYSTEM_PROTECTED;
    if (this.data.transactions.some((t) => t.categoryId === id)) {
      return CategoryDeletionResult.IN_USE;
    }
    this.mutate((d) => ({
      ...d,
      categories: d.categories.filter((c) => c.id !== id),
      budgets: d.budgets.filter((b) => b.categoryId !== id),
    }));
    return CategoryDeletionResult.DELETED;
  }

  // MARK: - Budgets

  addBudget(budget: Budget): void {
    this.mutate((d) => ({ ...d, budgets: [...d.budgets, budget] }));
  }

  updateBudget(updated: Budget): void {
    this.mutate((d) => ({
      ...d,
      budgets: d.budgets.map((b) => (b.id === updated.id ? updated : b)),
    }));
  }

  deleteBudget(id: string): void {
    this.mutate((d) => ({
      ...d,
      budgets: d.budgets.filter((b) => b.id !== id),
    }));
  }

  // MARK: - Settings

  setCurrencyCode(code: string): void {
    if (this.data.settings.currencyCode === code) return;
    this.mutate((d) => ({
      ...d,
      settings: { ...d.settings, currencyCode: code },
    }));
  }

  setAppearance(appearance: Appearance): void {
    if (this.data.settings.appearance === appearance) return;
    this.mutate((d) => ({
      ...d,
      settings: { ...d.settings, appearance },
    }));
  }

  setMonthStartDay(day: number): void {
    const clamped = Math.min(
      Math.max(day, MonthPeriod.MIN_START_DAY),
      MonthPeriod.MAX_START_DAY,
    );
    if (this.data.settings.monthStartDay === clamped) return;
    this.mutate((d) => ({
      ...d,
      settings: { ...d.settings, monthStartDay: clamped },
    }));
  }

  // MARK: - Import / export / reset

  exportBackup(): Record<string, unknown> {
    return exportFrom(this.data);
  }

  /** Merges a parsed backup, skipping entries whose ids already exist. */
  importBackup(parsed: ParsedBackup): ImportSummary {
    const existingCategories = new Set(
      this.data.categories.map((c) => c.id),
    );
    const existingTransactions = new Set(
      this.data.transactions.map((t) => t.id),
    );
    const existingBudgets = new Set(this.data.budgets.map((b) => b.id));

    let addedCategories = 0;
    let addedTransactions = 0;
    let addedBudgets = 0;

    this.mutate((d) => {
      const categories = [...d.categories];
      for (const category of parsed.categories) {
        if (!existingCategories.has(category.id)) {
          categories.push(category);
          addedCategories++;
        }
      }
      const transactions = [...d.transactions];
      for (const transaction of parsed.transactions) {
        if (!existingTransactions.has(transaction.id)) {
          transactions.push(transaction);
          addedTransactions++;
        }
      }
      const budgets = [...d.budgets];
      for (const budget of parsed.budgets) {
        if (!existingBudgets.has(budget.id)) {
          budgets.push(budget);
          addedBudgets++;
        }
      }
      return { ...d, categories, transactions, budgets };
    });
    return {
      transactions: addedTransactions,
      categories: addedCategories,
      budgets: addedBudgets,
      skipped: parsed.warnings.length,
    };
  }

  /** Parses a backup document; null when it is not a Spendly backup. */
  parseBackup(text: string): ParsedBackup | null {
    return parseBackup(text);
  }

  /** Removes transactions, budgets and custom categories, then reseeds. */
  resetDemoData(): void {
    this.mutate((d) => {
      const categories = d.categories.filter((c) => c.isSystem);
      const byName = new Map(categories.map((c) => [c.name, c]));
      const budgets: Budget[] = [];
      const groceries = byName.get("Groceries");
      const restaurants = byName.get("Restaurants");
      const transport = byName.get("Transport");
      if (groceries) budgets.push({ id: sampleBudgetId("g"), monthlyLimitCents: 60_000, categoryId: groceries.id });
      if (restaurants) budgets.push({ id: sampleBudgetId("r"), monthlyLimitCents: 30_000, categoryId: restaurants.id });
      if (transport) budgets.push({ id: sampleBudgetId("t"), monthlyLimitCents: 25_000, categoryId: transport.id });
      budgets.push({ id: sampleBudgetId("o"), monthlyLimitCents: 300_000, categoryId: null });
      return {
        ...d,
        categories,
        transactions: SampleDataService.sampleTransactions(
          byName,
          d.settings.currencyCode,
          todayUTC(),
        ),
        budgets,
      };
    });
    this.sampleDataSeeded = true;
    this.persist();
  }
}

let budgetCounter = 0;
function sampleBudgetId(prefix: string): string {
  return `sample-budget-${prefix}-${budgetCounter++}`;
}