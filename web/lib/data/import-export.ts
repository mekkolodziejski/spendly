import type { AppData } from "./store";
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
import { decimalStringFromCents } from "../core/money";

export interface ParsedBackup {
  categories: Category[];
  transactions: Transaction[];
  budgets: Budget[];
  warnings: string[];
}

/** Builds and validates the JSON backup format used by export/import. */
export const IMPORT_EXPORT = {
  FORMAT_VERSION: 1,

  exportFrom(data: AppData): Record<string, unknown> {
    return {
      format: "spendly.backup",
      version: IMPORT_EXPORT.FORMAT_VERSION,
      exportedAt: new Date().toISOString(),
      categories: data.categories.map(categoryToJSON),
      transactions: data.transactions.map(transactionToJSON),
      budgets: data.budgets.map(budgetToJSON),
    };
  },

  /**
   * Validates a decoded backup document. Returns null when the document is
   * not a Spendly backup, otherwise the parsed collections plus warnings
   * for skipped invalid entries.
   */
  parse(document: Record<string, unknown>): ParsedBackup | null {
    if (document.format !== "spendly.backup") return null;
    const version = document.version;
    if (typeof version !== "number" || version < 1 || version > IMPORT_EXPORT.FORMAT_VERSION) {
      return null;
    }

    const warnings: string[] = [];
    const categories: Category[] = [];
    const transactions: Transaction[] = [];
    const budgets: Budget[] = [];

    const collect = <T>(
      key: string,
      decode: (json: Record<string, unknown>) => T | null,
      into: T[],
    ) => {
      const array = document[key];
      if (!Array.isArray(array)) return;
      for (const element of array) {
        if (typeof element !== "object" || element === null) continue;
        const decoded = decode(element as Record<string, unknown>);
        if (decoded !== null) {
          into.push(decoded);
        } else {
          warnings.push("Skipped an invalid entry.");
        }
      }
    };

    collect("categories", categoryFromJSON, categories);
    collect("transactions", transactionFromJSON, transactions);
    collect("budgets", budgetFromJSON, budgets);

    return { categories, transactions, budgets, warnings };
  },

  parseText(text: string): ParsedBackup | null {
    try {
      const document = JSON.parse(text) as Record<string, unknown>;
      if (typeof document !== "object" || document === null) return null;
      return this.parse(document);
    } catch {
      return null;
    }
  },
};

export function exportFrom(data: AppData): Record<string, unknown> {
  return IMPORT_EXPORT.exportFrom(data);
}

export function parseBackup(text: string): ParsedBackup | null {
  return IMPORT_EXPORT.parseText(text);
}

/** Exports transactions as CSV with RFC 4180 escaping. */
export const CSVExporter = {
  HEADER: "Date,Type,Amount,Currency,Description,Category,Notes",

  export(
    transactions: Transaction[],
    categories: Category[],
  ): string {
    const lines = [CSVExporter.HEADER];
    const sorted = [...transactions].sort((a, b) =>
      a.date.localeCompare(b.date),
    );
    for (const transaction of sorted) {
      const fields = [
        transaction.date,
        transaction.type,
        decimalStringFromCents(transaction.amountCents),
        transaction.currencyCode,
        transaction.description,
        categories.find((c) => c.id === transaction.categoryId)?.name ?? "",
        transaction.notes ?? "",
      ];
      lines.push(fields.map(csvEscape).join(","));
    }
    return lines.join("\n");
  },

  /** Fields containing commas, quotes or newlines are quoted. */
  escape(field: string): string {
    return csvEscape(field);
  },
};

function csvEscape(field: string): string {
  if (/[",\n\r]/.test(field)) {
    return `"${field.split('"').join('""')}"`;
  }
  return field;
}