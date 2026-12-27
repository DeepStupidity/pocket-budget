import 'package:flutter/foundation.dart';

import 'expense_category.dart';

/// Immutable spending summary for a single [ExpenseCategory] within a month.
@immutable
class CategoryBreakdownItem {
  const CategoryBreakdownItem({
    required this.category,
    required this.totalMinor,
    required this.count,
    required this.percentOfTotal,
    required this.shareFraction,
  });

  /// Spending category.
  final ExpenseCategory category;

  /// Exact integer sum for this category in the target month (minor units).
  final int totalMinor;

  /// Number of positive-amount expenses in this category in the target month.
  final int count;

  /// Whole integer percentage `0..100` computed with exact [BigInt] rounding.
  final int percentOfTotal;

  /// Clamped `0.0..1.0` ratio strictly for UI progress-bar / geometry rendering.
  final double shareFraction;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is CategoryBreakdownItem &&
            other.category == category &&
            other.totalMinor == totalMinor &&
            other.count == count &&
            other.percentOfTotal == percentOfTotal &&
            other.shareFraction == shareFraction;
  }

  @override
  int get hashCode => Object.hash(
        category,
        totalMinor,
        count,
        percentOfTotal,
        shareFraction,
      );
}
