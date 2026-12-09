/** UTC-midnight date helpers keep month math timezone-independent. */
export function utcDate(year: number, month: number, day: number): Date {
  return new Date(Date.UTC(year, month, day));
}

export function parseISODate(iso: string): Date | null {
  const match = /^(\d{4})-(\d{2})-(\d{2})$/.exec(iso);
  if (!match) return null;
  const year = Number(match[1]);
  const month = Number(match[2]);
  const day = Number(match[3]);
  if (month < 1 || month > 12) return null;
  if (day < 1 || day > daysInMonth(year, month - 1)) return null;
  const date = utcDate(year, month - 1, day);
  return Number.isNaN(date.getTime()) ? null : date;
}

export function toISODate(date: Date): string {
  const year = date.getUTCFullYear();
  const month = String(date.getUTCMonth() + 1).padStart(2, "0");
  const day = String(date.getUTCDate()).padStart(2, "0");
  return `${year}-${month}-${day}`;
}

export function addDays(date: Date, days: number): Date {
  return new Date(date.getTime() + days * 86_400_000);
}

export function addMonths(date: Date, months: number): Date {
  const year = date.getUTCFullYear();
  const month = date.getUTCMonth() + months;
  const day = Math.min(date.getUTCDate(), daysInMonth(year, month));
  return utcDate(year, month, day);
}

export function daysInMonth(year: number, month: number): number {
  return new Date(Date.UTC(year, month + 1, 0)).getUTCDate();
}

export function todayUTC(): Date {
  const now = new Date();
  return utcDate(
    now.getFullYear(),
    now.getMonth(),
    now.getDate(),
  );
}

/**
 * A month window defined by a reference date and a configurable start day.
 *
 * With `startDay == 1` the period matches a calendar month. With e.g.
 * `startDay == 25`, the period containing December 10, 2026 runs from
 * November 25 to December 25 (end exclusive).
 */
export class MonthPeriod {
  static readonly MIN_START_DAY = 1;
  static readonly MAX_START_DAY = 28;

  readonly referenceDate: Date;
  readonly startDay: number;

  constructor(referenceDate: Date, startDay = 1) {
    if (
      startDay < MonthPeriod.MIN_START_DAY ||
      startDay > MonthPeriod.MAX_START_DAY
    ) {
      throw new Error(
        `startDay must be between ${MonthPeriod.MIN_START_DAY} and ${MonthPeriod.MAX_START_DAY}`,
      );
    }
    this.referenceDate = referenceDate;
    this.startDay = startDay;
  }

  /** The period immediately before this one. */
  static previous(period: MonthPeriod): MonthPeriod {
    return new MonthPeriod(addDays(period.startDate, -1), period.startDay);
  }

  /**
   * `count` consecutive periods ending with the period containing
   * `endingAt`, oldest first.
   */
  static series(
    endingAt: Date,
    count: number,
    startDay = 1,
  ): MonthPeriod[] {
    const periods: MonthPeriod[] = [];
    let current = new MonthPeriod(endingAt, startDay);
    const bounded = Math.max(0, Math.min(count, 120));
    for (let i = 0; i < bounded; i++) {
      periods.push(current);
      current = MonthPeriod.previous(current);
    }
    return periods.reverse();
  }

  /** First day of the period (inclusive). */
  get startDate(): Date {
    const candidate = utcDate(
      this.referenceDate.getUTCFullYear(),
      this.referenceDate.getUTCMonth(),
      this.startDay,
    );
    return this.referenceDate.getTime() < candidate.getTime()
      ? addMonths(candidate, -1)
      : candidate;
  }

  /** First day after the period (exclusive). */
  get endDate(): Date {
    return addMonths(this.startDate, 1);
  }

  contains(date: Date): boolean {
    return (
      date.getTime() >= this.startDate.getTime() &&
      date.getTime() < this.endDate.getTime()
    );
  }

  get title(): string {
    if (this.startDay === 1) {
      return new Intl.DateTimeFormat("en-US", {
        month: "long",
        year: "numeric",
        timeZone: "UTC",
      }).format(this.referenceDate);
    }
    const lastDay = addDays(this.endDate, -1);
    const fmt = new Intl.DateTimeFormat("en-US", {
      day: "numeric",
      month: "short",
      timeZone: "UTC",
    });
    return `${fmt.format(this.startDate)} – ${fmt.format(lastDay)}`;
  }
}