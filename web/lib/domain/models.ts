/** Transaction kind. Income counts positively, expenses negatively. */
export enum TransactionType {
  INCOME = "INCOME",
  EXPENSE = "EXPENSE",
}

export const TRANSACTION_TYPE_TITLES: Record<TransactionType, string> = {
  [TransactionType.INCOME]: "Income",
  [TransactionType.EXPENSE]: "Expense",
};

export function isCredit(type: TransactionType): boolean {
  return type === TransactionType.INCOME;
}

/**
 * Minimal monetary record consumed by the financial calculation layer.
 * Keeps domain calculations independent from persistence types.
 */
export interface MonetaryEntry {
  amountCents: number;
  type: TransactionType;
  /** ISO date string, YYYY-MM-DD. */
  date: string;
}

export interface CategorizedEntry extends MonetaryEntry {
  categoryName: string | null;
}

/** Signed amount: positive for income, negative for expenses. */
export function signedCents(entry: MonetaryEntry): number {
  return isCredit(entry.type) ? entry.amountCents : -entry.amountCents;
}

/** Sort orders used by the transactions list. */
export type TransactionSort =
  | "date-desc"
  | "date-asc"
  | "amount-desc"
  | "amount-asc";

/** Lightweight entry for tests and calculations. */
export interface SimpleEntry extends CategorizedEntry {}