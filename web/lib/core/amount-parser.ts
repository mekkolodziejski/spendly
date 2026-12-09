import { centsFromDecimalString } from "./money";

/** Resolves a locale's decimal and grouping separators via Intl. */
export function localeSeparators(
  locale: string,
): { decimal: string; grouping: string } {
  try {
    const parts = new Intl.NumberFormat(locale).formatToParts(1234567.5);
    let decimal = ".";
    let grouping = ",";
    for (const part of parts) {
      if (part.type === "decimal") decimal = part.value;
      if (part.type === "group") grouping = part.value;
    }
    return { decimal, grouping };
  } catch {
    return { decimal: ".", grouping: "," };
  }
}

/** Locale-aware parsing of user-entered amounts into exact integer cents. */
export function parseCents(text: string, locale = "en-US"): number | null {
  const trimmed = text.trim();
  if (trimmed.length === 0) return null;

  const { decimal, grouping } = localeSeparators(locale);

  let normalized = trimmed.split(grouping).join("");
  for (const separator of ["\u00A0", "\u202F", " "]) {
    normalized = normalized.split(separator).join("");
  }  if (decimal !== ".") {
    normalized = normalized.split(decimal).join(".");
  }
  return centsFromDecimalString(normalized);
}

export enum TransactionValidationError {
  MISSING_AMOUNT = "Enter an amount.",
  INVALID_AMOUNT = "Amount must be a positive number.",
  AMOUNT_OUT_OF_RANGE = "Amount is too large.",
  EMPTY_DESCRIPTION = "Description can't be empty.",
  MISSING_CATEGORY = "Choose a category.",
  INVALID_DATE = "Choose a valid date.",
}

export const MAXIMUM_AMOUNT_CENTS = 99_999_999_999_900;

export interface TransactionInput {
  amountText: string;
  description: string;
  hasCategory: boolean;
  date: string | null;
}

/** Validates transaction input and returns the first error found, or null. */
export function validateTransaction(
  input: TransactionInput,
  locale = "en-US",
): TransactionValidationError | null {
  const trimmed = input.amountText.trim();
  if (trimmed.length === 0) return TransactionValidationError.MISSING_AMOUNT;
  const cents = parseCents(trimmed, locale);
  if (cents === null || cents <= 0)
    return TransactionValidationError.INVALID_AMOUNT;
  if (cents > MAXIMUM_AMOUNT_CENTS)
    return TransactionValidationError.AMOUNT_OUT_OF_RANGE;
  if (input.description.trim().length === 0)
    return TransactionValidationError.EMPTY_DESCRIPTION;
  if (!input.hasCategory) return TransactionValidationError.MISSING_CATEGORY;
  if (input.date === null) return TransactionValidationError.INVALID_DATE;
  return null;
}