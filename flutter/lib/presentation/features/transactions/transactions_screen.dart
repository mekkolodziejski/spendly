import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../data/models/transaction.dart';
import '../../../domain/models/transaction_type.dart';
import '../../app_state.dart';
import '../../widgets/transaction_row.dart';
import 'category_screen.dart';
import 'transaction_details_screen.dart';
import 'transaction_editor_screen.dart';

enum TransactionSort {
  dateNewest('Date (newest)'),
  dateOldest('Date (oldest)'),
  amountHighest('Amount (highest)'),
  amountLowest('Amount (lowest)');

  const TransactionSort(this.label);
  final String label;
}

enum TransactionFilter {
  all('All'),
  income('Income'),
  expense('Expenses');

  const TransactionFilter(this.label);
  final String label;
}

/// Transactions tab: searchable, filterable, sortable list with CRUD.
class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  String _query = '';
  TransactionFilter _filter = TransactionFilter.all;
  TransactionSort _sort = TransactionSort.dateNewest;

  List<Transaction> _visibleTransactions(AppState appState) {
    var transactions = [...appState.store.transactions];

    final query = _query.trim().toLowerCase();
    if (query.isNotEmpty) {
      transactions = transactions.where((transaction) {
        if (transaction.description.toLowerCase().contains(query)) {
          return true;
        }
        final notes = transaction.notes?.toLowerCase() ?? '';
        if (notes.contains(query)) return true;
        final category =
            appState.store.categoryById(transaction.categoryId)?.name;
        return category != null && category.toLowerCase().contains(query);
      }).toList();
    }

    switch (_filter) {
      case TransactionFilter.all:
        break;
      case TransactionFilter.income:
        transactions = transactions
            .where((t) => t.type == TransactionType.income)
            .toList();
      case TransactionFilter.expense:
        transactions = transactions
            .where((t) => t.type == TransactionType.expense)
            .toList();
    }

    transactions.sort((a, b) {
      switch (_sort) {
        case TransactionSort.dateNewest:
          return b.date.compareTo(a.date);
        case TransactionSort.dateOldest:
          return a.date.compareTo(b.date);
        case TransactionSort.amountHighest:
          return b.amountCents.compareTo(a.amountCents);
        case TransactionSort.amountLowest:
          return a.amountCents.compareTo(b.amountCents);
      }
    });
    return transactions;
  }

  Future<void> _openEditor({Transaction? transaction}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => TransactionEditorScreen(transaction: transaction),
      ),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            transaction == null
                ? 'Transaction added.'
                : 'Transaction updated.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final transactions = _visibleTransactions(appState);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transactions'),
        actions: [
          IconButton(
            icon: const Icon(Icons.category_outlined),
            tooltip: 'Categories',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CategoryScreen()),
              );
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openEditor(),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search description, notes, category…',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(() => _query = ''),
                      ),
                isDense: true,
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: SegmentedButton<TransactionFilter>(
                    segments: [
                      for (final filter in TransactionFilter.values)
                        ButtonSegment(
                          value: filter,
                          label: Text(filter.label),
                        ),
                    ],
                    selected: {_filter},
                    onSelectionChanged: (selection) =>
                        setState(() => _filter = selection.first),
                    style: ButtonStyle(
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                PopupMenuButton<TransactionSort>(
                  tooltip: 'Sort',
                  icon: const Icon(Icons.sort),
                  onSelected: (value) => setState(() => _sort = value),
                  itemBuilder: (context) => [
                    for (final sort in TransactionSort.values)
                      PopupMenuItem(
                        value: sort,
                        child: Row(
                          children: [
                            Icon(
                              _sort == sort
                                  ? Icons.check_circle
                                  : Icons.circle_outlined,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Text(sort.label),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: transactions.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.inbox_outlined,
                            size: 48, color: scheme.onSurfaceVariant),
                        const SizedBox(height: 12),
                        Text(
                          _query.isNotEmpty ||
                                  _filter != TransactionFilter.all
                              ? 'No matching transactions.'
                              : 'No transactions yet.\nTap + to add one.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 96),
                    itemCount: transactions.length,
                    itemBuilder: (context, index) {
                      final transaction = transactions[index];
                      return Dismissible(
                        key: ValueKey(transaction.id),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          color: const Color(0xFFFF453A),
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 24),
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),
                        onDismissed: (_) {
                          appState.store.deleteTransaction(transaction.id);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: const Text('Transaction deleted.'),
                              action: SnackBarAction(
                                label: 'Undo',
                                onPressed: () => appState.store
                                    .addTransaction(transaction),
                              ),
                            ),
                          );
                        },
                        child: TransactionRow(
                          transaction: transaction,
                          category: appState.store
                              .categoryById(transaction.categoryId),
                          appState: appState,
                          onTap: () async {
                            final deleted =
                                await Navigator.of(context).push<bool>(
                              MaterialPageRoute(
                                builder: (_) => TransactionDetailsScreen(
                                  transactionId: transaction.id,
                                ),
                              ),
                            );
                            if (deleted == true && context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Transaction deleted.'),
                                ),
                              );
                            }
                          },
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
