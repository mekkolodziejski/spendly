/**
 * Monetary amounts are stored as integer cents so all math is exact.
 * No floating point ever touches stored values; doubles are only used for
 * display formatting and chart rendering.
 */

/**
 * Parses a decimal string such as "12.34" into cents. Values with more
 * than two decimal places are rounded half-up. Returns null for
 * malformed input.
 */
export function centsFromDecimalString(input: string): number | null {
  let text = input.trim();
  if (text.length === 0) return null;

  const negative = text.startsWith("-");
  if (negative) text = text.slice(1);

  if (!/^\d+(\.\d+)?$/.test(text)) return null;

  const dot = text.indexOf(".");
  const whole = dot < 0 ? text : text.slice(0, dot);
  const fraction = dot < 0 ? "" : text.slice(dot + 1);

  const wholeCents = Number(whole);
  if (!Number.isSafeInteger(wholeCents)) return null;

  let cents = wholeCents * 100;
  if (fraction.length > 0) {
    const padded = fraction.padEnd(3, "0");
    const firstTwo = Number(padded.slice(0, 2));
    const thirdDigit = Number(padded[2]);
    cents += firstTwo + (thirdDigit >= 5 ? 1 : 0);
  }
  return negative ? -cents : cents;
}

/** Formats cents as a plain decimal string, e.g. 1234 -> "12.34". */
export function decimalStringFromCents(cents: number): string {
  const negative = cents < 0;
  const absolute = Math.abs(cents);
  const whole = Math.floor(absolute / 100);
  const fraction = String(absolute % 100).padStart(2, "0");
  return `${negative ? "-" : ""}${whole}.${fraction}`;
}