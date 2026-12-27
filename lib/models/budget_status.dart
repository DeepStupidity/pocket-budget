import 'package:flutter/foundation.dart';

/// Monthly budget threshold status evaluated with exact integer arithmetic.
enum BudgetLevel {
  noBudget,
  onTrack,
  warning80,
  exceeded100,
}

/// Immutable evaluation of monthly spending against an optional monthly budget.
@immutable
class BudgetSummary {
  const BudgetSummary({
    required this.spentMinor,
    required this.budgetMinor,
    required this.level,
    required this.remainingMinor,
    required this.overBudgetMinor,
    required this.percentUsed,
    required this.progressFraction,
  });

  final int spentMinor;
  final int? budgetMinor;
  final BudgetLevel level;
  final int? remainingMinor;
  final int? overBudgetMinor;
  final int? percentUsed;

  /// Clamped `0.0..1.0` ratio strictly for UI progress-bar width rendering.
  final double progressFraction;

  /// Evaluates [spentMinor] against [budgetMinor] using exact [BigInt] math.
  ///
  /// Never uses floating-point arithmetic for threshold checks or percentages.
  static BudgetSummary evaluate({
    required int spentMinor,
    required int? budgetMinor,
  }) {
    if (budgetMinor == null || budgetMinor <= 0) {
      return BudgetSummary(
        spentMinor: spentMinor,
        budgetMinor: null,
        level: BudgetLevel.noBudget,
        remainingMinor: null,
        overBudgetMinor: null,
        percentUsed: null,
        progressFraction: 0.0,
      );
    }

    final effectiveSpent = spentMinor < 0 ? 0 : spentMinor;
    final bigSpent = BigInt.from(effectiveSpent);
    final bigBudget = BigInt.from(budgetMinor);

    final BudgetLevel level;
    if (bigSpent >= bigBudget) {
      level = BudgetLevel.exceeded100;
    } else if (bigSpent * BigInt.from(100) >= bigBudget * BigInt.from(80)) {
      level = BudgetLevel.warning80;
    } else {
      level = BudgetLevel.onTrack;
    }

    final remainingMinor = budgetMinor - effectiveSpent;
    final overBudgetMinor =
        effectiveSpent > budgetMinor ? effectiveSpent - budgetMinor : 0;
    final percentUsed = ((bigSpent * BigInt.from(100)) ~/ bigBudget).toInt();
    final progressFraction = bigSpent >= bigBudget
        ? 1.0
        : ((bigSpent * BigInt.from(10000)) ~/ bigBudget)
                .toInt()
                .clamp(0, 10000) /
            10000.0;

    return BudgetSummary(
      spentMinor: spentMinor,
      budgetMinor: budgetMinor,
      level: level,
      remainingMinor: remainingMinor,
      overBudgetMinor: overBudgetMinor,
      percentUsed: percentUsed,
      progressFraction: progressFraction,
    );
  }

  /// Returns the newly crossed warning/limit threshold between [before] and
  /// [after], or `null` if no upward threshold crossing occurred.
  static BudgetLevel? crossedThreshold({
    required BudgetLevel before,
    required BudgetLevel after,
  }) {
    if (after == BudgetLevel.exceeded100 &&
        before != BudgetLevel.exceeded100) {
      return BudgetLevel.exceeded100;
    }
    if (after == BudgetLevel.warning80 && before == BudgetLevel.onTrack) {
      return BudgetLevel.warning80;
    }
    return null;
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is BudgetSummary &&
            other.spentMinor == spentMinor &&
            other.budgetMinor == budgetMinor &&
            other.level == level &&
            other.remainingMinor == remainingMinor &&
            other.overBudgetMinor == overBudgetMinor &&
            other.percentUsed == percentUsed &&
            other.progressFraction == progressFraction;
  }

  @override
  int get hashCode => Object.hash(
        spentMinor,
        budgetMinor,
        level,
        remainingMinor,
        overBudgetMinor,
        percentUsed,
        progressFraction,
      );
}
