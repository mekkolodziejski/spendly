/** Progress of spending against a monthly budget limit (integer cents). */
export interface BudgetProgress {
  spentCents: number;
  limitCents: number;
}

export function budgetProgress(
  spentCentsRaw: number,
  limitCentsRaw: number,
): BudgetProgress {
  return {
    spentCents: Math.max(0, Math.min(spentCentsRaw, Number.MAX_SAFE_INTEGER / 4)),
    limitCents: Math.max(0, Math.min(limitCentsRaw, Number.MAX_SAFE_INTEGER / 4)),
  };
}

export function remainingCents(progress: BudgetProgress): number {
  return progress.limitCents - progress.spentCents;
}

export function isExceeded(progress: BudgetProgress): boolean {
  return progress.spentCents > progress.limitCents;
}

/** Percentage of the limit spent. May exceed 100 when over budget. */
export function percentage(progress: BudgetProgress): number {
  if (progress.limitCents <= 0) return 0;
  return (progress.spentCents / progress.limitCents) * 100;
}

/** Clamped 0...1 fraction suitable for progress bars. */
export function fraction(progress: BudgetProgress): number {
  if (progress.limitCents <= 0) {
    return progress.spentCents > 0 ? 1 : 0;
  }
  return Math.min(Math.max(progress.spentCents / progress.limitCents, 0), 1);
}