import { centsFromDecimalString, decimalStringFromCents } from "../core/money";
import { TransactionType } from "../domain/models";
import { CategorizedEntry, MonetaryEntry } from "../domain/models";

export interface CategoryJSON {
  id: string;
  name: string;
  symbolName: string;
  colorHex: string;
  type: TransactionType;
  isSystem: boolean;
}

/** A transaction category. System categories ship with the app. */
export interface Category {
  id: string;
  name: string;
  iconName: string;
  colorHex: string;
  type: TransactionType;
  isSystem: boolean;
}

export function categoryToJSON(category: Category): CategoryJSON {
  return {
    id: category.id,
    name: category.name,
    symbolName: category.iconName,
    colorHex: category.colorHex,
    type: category.type,
    isSystem: category.isSystem,
  };
}

export function categoryFromJSON(json: Record<string, unknown>): Category | null {
  const id = str(json.id);
  const name = str(json.name);
  const type = typeFromName(json.type);
  if (id === null || name === null || type === null) return null;
  return {
    id,
    name,
    iconName: str(json.symbolName) ?? "circle",
    colorHex: str(json.colorHex) ?? "#0A84FF",
    type,
    isSystem: json.isSystem === true,
  };
}

/**
 * A single income or expense. Amount is always stored as positive cents;
 * the sign is derived from `type`.
 */
export interface Transaction extends MonetaryEntry {
  id: string;
  amountCents: number;
  type: TransactionType;
  currencyCode: string;
  description: string;
  /** ISO date string, YYYY-MM-DD. */
  date: string;
  notes: string | null;
  categoryId: string | null;
  createdAt: string;
}

export function transactionToJSON(t: Transaction): Record<string, unknown> {
  return {
    id: t.id,
    amount: decimalStringFromCents(t.amountCents),
    type: t.type,
    currencyCode: t.currencyCode,
    description: t.description,
    date: t.date,
    notes: t.notes,
    categoryID: t.categoryId,
    createdAt: t.createdAt,
  };
}

export function transactionFromJSON(
  json: Record<string, unknown>,
): Transaction | null {
  const amount =
    typeof json.amount === "string"
      ? centsFromDecimalString(json.amount)
      : null;
  const type = typeFromName(json.type);
  const id = str(json.id);
  const description = str(json.description);
  const date = str(json.date);
  const currency = str(json.currencyCode);
  if (
    amount === null ||
    type === null ||
    id === null ||
    description === null ||
    date === null ||
    currency === null ||
    !/^\d{4}-\d{2}-\d{2}$/.test(date)
  ) {
    return null;
  }
  const createdAt = str(json.createdAt);
  return {
    id,
    amountCents: amount,
    type,
    currencyCode: currency,
    description,
    date,
    notes: str(json.notes),
    categoryId: str(json.categoryID),
    createdAt:
      createdAt !== null && /^\d{4}-\d{2}-\d{2}$/.test(createdAt)
        ? createdAt
        : date,
  };
}

/**
 * A monthly spending budget. A `null` `categoryId` means the budget applies
 * to total monthly spending; otherwise it is category-specific.
 */
export interface Budget {
  id: string;
  monthlyLimitCents: number;
  categoryId: string | null;
}

export function budgetToJSON(b: Budget): Record<string, unknown> {
  return {
    id: b.id,
    monthlyLimit: decimalStringFromCents(b.monthlyLimitCents),
    categoryID: b.categoryId,
  };
}

export function budgetFromJSON(
  json: Record<string, unknown>,
): Budget | null {
  const id = str(json.id);
  const limit =
    typeof json.monthlyLimit === "string"
      ? centsFromDecimalString(json.monthlyLimit)
      : null;
  if (id === null || limit === null) return null;
  return { id, monthlyLimitCents: limit, categoryId: str(json.categoryID) };
}

export function isOverallBudget(b: Budget): boolean {
  return b.categoryId === null;
}

function str(value: unknown): string | null {
  if (typeof value !== "string") return null;
  return value.length > 0 ? value : null;
}

function typeFromName(value: unknown): TransactionType | null {
  if (value === "INCOME") return TransactionType.INCOME;
  if (value === "EXPENSE") return TransactionType.EXPENSE;
  return null;
}