import { decimalStringFromCents } from "./money";

/** Formats integer cents as currency strings for a given locale and currency. */
export const CURRENCY_SYMBOLS: Record<string, string> = {
  USD: "$",
  EUR: "€",
  GBP: "£",
  PLN: "zł",
  CHF: "CHF",
  JPY: "¥",
  CAD: "CA$",
  AUD: "A$",
  SEK: "kr",
  NOK: "kr",
  DKK: "kr",
  CZK: "Kč",
};

export function symbolFor(code: string): string {
  return CURRENCY_SYMBOLS[code] ?? code;
}

export class CurrencyFormatter {
  constructor(
    readonly currencyCode: string,
    readonly locale: string = "en-US",
  ) {}

  /** Formats a signed amount (negative values render with a minus sign). */
  format(cents: number): string {
    const value = cents / 100;
    const code = CURRENCY_SYMBOLS[this.currencyCode]
      ? this.currencyCode
      : "USD";
    try {
      return new Intl.NumberFormat(this.locale, {
        style: "currency",
        currency: code,
        minimumFractionDigits: 2,
        maximumFractionDigits: 2,
      }).format(value);
    } catch {
      return `${symbolFor(code)}${value.toFixed(2)}`;
    }
  }

  /** Plain decimal string with grouping, used in charts and CSV exports. */
  plain(cents: number): string {
    return decimalStringFromCents(cents);
  }
}