import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../widgets/category_icons.dart';
import 'transaction_editor_screen.dart';

/// Read-only details for one transaction with edit and delete actions.
/// Pops with `true` when the transaction was deleted.
class TransactionDetailsScreen extends StatelessWidget {
  const TransactionDetailsScreen({super.key, required this.transactionId});

  final String transactionId;

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final transaction = appState.store.transactions
        .where((t) => t.id == transactionId)
        .firstOrNull;

    if (transaction == null) {
      // Deleted elsewhere; pop back to the list.
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Transaction no longer exists.')),
      );
    }

    final category = appState.store.categoryById(transaction.categoryId);
    final isIncome = transaction.type.name == 'income';
    final scheme = Theme.of(context).colorScheme;

    Future<void> confirmDelete() async {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Delete transaction?'),
          content: const Text(
            'This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFFF453A),
                minimumSize: const Size(100, 44),
              ),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete'),
            ),
          ],
        ),
      );
      if (confirmed == true && context.mounted) {
        appState.store.deleteTransaction(transaction.id);
        Navigator.of(context).pop(true);
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transaction'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Edit',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      TransactionEditorScreen(transaction: transaction),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Delete',
            onPressed: confirmDelete,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  if (category != null)
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: CategoryIcons.colorFromHex(category.colorHex)
                            .withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        CategoryIcons.iconFor(category.iconName),
                        size: 30,
                        color: CategoryIcons.colorFromHex(category.colorHex),
                      ),
                    ),
                  const SizedBox(height: 12),
                  Text(
                    '${isIncome ? '+' : '-'}${appState.formatMoney(transaction.amountCents)}',
                    style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w700,
                      color: isIncome
                          ? const Color(0xFF30D158)
                          : scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    transaction.description,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                _DetailRow(
                  label: 'Type',
                  value: transaction.type.title,
                ),
                const Divider(height: 1),
                _DetailRow(
                  label: 'Date',
                  value:
                      DateFormat.yMMMMEEEEd().format(transaction.date),
                ),
                const Divider(height: 1),
                _DetailRow(
                  label: 'Category',
                  value: category?.name ?? 'Uncategorized',
                ),
                const Divider(height: 1),
                _DetailRow(
                  label: 'Currency',
                  value: transaction.currencyCode,
                ),
                if (transaction.notes != null &&
                    transaction.notes!.isNotEmpty) ...[
                  const Divider(height: 1),
                  _DetailRow(
                    label: 'Notes',
                    value: transaction.notes!,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}
