import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../data/models/category.dart';
import '../../data/models/transaction.dart';
import '../../domain/models/transaction_type.dart';
import '../app_state.dart';
import 'category_icons.dart';

/// One row in the transaction list: category icon, description, date and
/// signed amount.
class TransactionRow extends StatelessWidget {
  const TransactionRow({
    super.key,
    required this.transaction,
    required this.category,
    required this.appState,
    this.onTap,
  });

  final Transaction transaction;
  final Category? category;
  final AppState appState;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isIncome = transaction.type == TransactionType.income;
    final color =
        category != null ? CategoryIcons.colorFromHex(category!.colorHex) : scheme.secondary;

    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          shape: BoxShape.circle,
        ),
        child: Icon(
          category != null
              ? CategoryIcons.iconFor(category!.iconName)
              : Icons.help_outline,
          color: color,
          size: 22,
        ),
      ),
      title: Text(
        transaction.description,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w500),
      ),
      subtitle: Text(
        DateFormat.MMMd().format(transaction.date),
        style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
      ),
      trailing: Text(
        '${isIncome ? '+' : '-'}${appState.formatMoney(transaction.amountCents)}',
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: isIncome ? const Color(0xFF30D158) : scheme.onSurface,
        ),
      ),
    );
  }
}

/// Small pill showing a category name with its icon and color.
class CategoryChip extends StatelessWidget {
  const CategoryChip({super.key, required this.category});

  final Category category;

  @override
  Widget build(BuildContext context) {
    final color = CategoryIcons.colorFromHex(category.colorHex);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(CategoryIcons.iconFor(category.iconName),
              size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            category.name,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
