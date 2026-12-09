import { CurrencyFormatter } from "@/lib/core/currency-formatter";
import { fraction, isExceeded, percentage } from "@/lib/domain/budget-calculator";

/** Locale matching the app's display currency (kept simple and stable). */
export function localeFor(currencyCode: string): string {
  switch (currencyCode) {
    case "PLN":
      return "pl-PL";
    case "GBP":
      return "en-GB";
    case "CHF":
      return "de-CH";
    case "JPY":
      return "ja-JP";
    case "CAD":
      return "en-CA";
    case "AUD":
      return "en-AU";
    case "SEK":
      return "sv-SE";
    case "NOK":
      return "nb-NO";
    case "DKK":
      return "da-DK";
    case "CZK":
      return "cs-CZ";
    case "EUR":
      return "de-DE";
    default:
      return "en-US";
  }
}

export function formatterFor(currencyCode: string): CurrencyFormatter {
  return new CurrencyFormatter(currencyCode, localeFor(currencyCode));
}

export function Progress({
  spentCents,
  limitCents,
}: {
  spentCents: number;
  limitCents: number;
}) {
  const progress = { spentCents, limitCents };
  const pct = fraction(progress);
  const over = isExceeded(progress);
  const warn = !over && percentage(progress) >= 80;
  return (
    <div
      className="progress"
      role="progressbar"
      aria-valuenow={Math.round(pct * 100)}
      aria-valuemin={0}
      aria-valuemax={100}
    >
      <div
        className={`progress-fill${over ? " exceeded" : warn ? " warning" : ""}`}
        style={{ width: `${pct * 100}%` }}
      />
    </div>
  );
}