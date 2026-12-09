import 'package:uuid/uuid.dart';

import '../../core/money.dart';

/// A monthly spending budget. A `null` [categoryId] means the budget applies
/// to total monthly spending; otherwise it is category-specific.
class Budget {
  Budget({
    String? id,
    required this.monthlyLimitCents,
    this.categoryId,
  }) : id = id ?? const Uuid().v4();

  final String id;
  final int monthlyLimitCents;
  final String? categoryId;

  bool get isOverall => categoryId == null;

  Budget copyWith({int? monthlyLimitCents, String? categoryId, bool clearCategory = false}) {
    return Budget(
      id: id,
      monthlyLimitCents: monthlyLimitCents ?? this.monthlyLimitCents,
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'monthlyLimit': decimalStringFromCents(monthlyLimitCents),
        'categoryID': categoryId,
      };

  static Budget? fromJson(Map<String, dynamic> json) {
    final id = json['id'] as String?;
    final limit = centsFromDecimalString('${json['monthlyLimit']}');
    if (id == null || limit == null) return null;
    return Budget(
      id: id,
      monthlyLimitCents: limit,
      categoryId: json['categoryID'] as String?,
    );
  }
}