/// Progress of spending against a monthly budget limit (integer cents).
class BudgetProgress {
  final int spentCents;
  final int limitCents;

  const BudgetProgress({required this.spentCents, required this.limitCents});

  int get remainingCents => limitCents - spentCents;

  bool get isExceeded => spentCents > limitCents;

  /// Percentage of the limit spent. May exceed 100 when over budget.
  double get percentage {
    if (limitCents <= 0) return 0;
    return spentCents / limitCents * 100;
  }

  /// Clamped 0...1 fraction suitable for progress bars.
  double get fraction {
    if (limitCents <= 0) return spentCents > 0 ? 1 : 0;
    return (spentCents / limitCents).clamp(0, 1).toDouble();
  }
}

class BudgetCalculator {
  const BudgetCalculator._();

  /// Builds progress for a budget. Negative spent/limit values are clamped.
  static BudgetProgress progress({required int spentCents, required int limitCents}) =>
      BudgetProgress(
        spentCents: spentCents.clamp(0, 1 << 53),
        limitCents: limitCents.clamp(0, 1 << 53),
      );
}