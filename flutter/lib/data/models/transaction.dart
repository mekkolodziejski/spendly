import 'package:uuid/uuid.dart';

import '../../core/money.dart';
import '../../domain/models/monetary_entry.dart';
import '../../domain/models/transaction_type.dart';

/// A single income or expense. Amount is always stored as positive cents;
/// the sign is derived from [type].
class Transaction implements CategorizedEntry {
  Transaction({
    String? id,
    required this.amountCents,
    required this.type,
    required this.currencyCode,
    required this.description,
    required this.date,
    this.notes,
    this.categoryId,
    DateTime? createdAt,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now();

  final String id;
  @override
  final int amountCents;
  @override
  final TransactionType type;
  final String currencyCode;
  final String description;
  @override
  final DateTime date;
  final String? notes;
  final String? categoryId;
  final DateTime createdAt;

  /// Positive for income, negative for expenses.
  @override
  int get signedCents =>
      type == TransactionType.income ? amountCents : -amountCents;

  /// Set by the store when serializing with the resolved category name.
  @override
  String? categoryName;

  Transaction copyWith({
    int? amountCents,
    TransactionType? type,
    String? currencyCode,
    String? description,
    DateTime? date,
    String? notes,
    String? categoryId,
    bool clearCategory = false,
  }) {
    return Transaction(
      id: id,
      amountCents: amountCents ?? this.amountCents,
      type: type ?? this.type,
      currencyCode: currencyCode ?? this.currencyCode,
      description: description ?? this.description,
      date: date ?? this.date,
      notes: clearCategory ? null : (notes ?? this.notes),
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'amount': decimalStringFromCents(amountCents),
        'type': type.name,
        'currencyCode': currencyCode,
        'description': description,
        'date': date.toIso8601String(),
        'notes': notes,
        'categoryID': categoryId,
        'categoryName': categoryName,
        'createdAt': createdAt.toIso8601String(),
      };

  static Transaction? fromJson(Map<String, dynamic> json) {
    final amount = centsFromDecimalString('${json['amount']}');
    final type = TransactionType.fromName(json['type'] as String?);
    final id = json['id'] as String?;
    final description = json['description'] as String?;
    final dateValue = DateTime.tryParse('${json['date']}');
    final currency = json['currencyCode'] as String?;
    if (amount == null || type == null || id == null || description == null ||
        dateValue == null || currency == null) {
      return null;
    }
    return Transaction(
      id: id,
      amountCents: amount,
      type: type,
      currencyCode: currency,
      description: description,
      date: dateValue,
      notes: json['notes'] as String?,
      categoryId: json['categoryID'] as String?,
      createdAt: DateTime.tryParse('${json['createdAt']}') ?? dateValue,
    );
  }
}