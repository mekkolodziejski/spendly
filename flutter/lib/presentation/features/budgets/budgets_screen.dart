import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/money.dart';
import '../../../data/models/budget.dart';
import '../../app_state.dart';
import '../../widgets/category_icons.dart';

/// Budgets tab: overall and per-category monthly limits with progress.
class BudgetsScreen extends StatelessWidget {
  const BudgetsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final overall = appState.store.overallBudget;
    final categoryProgress = appState.categoryProgress();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Budgets'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Add budget',
            onPressed: () => _showEditor(context, null),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Period: ${appState.currentPeriod.title}',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 12),
          if (overall != null)
            _BudgetCard(
              title: 'Total monthly spending',
              subtitle: null,
              colorHex: null,
              iconName: null,
              spentCents: appState.expensesCents,
              limitCents: overall.monthlyLimitCents,
              onEdit: () => _showEditor(context, overall),
              onDelete: () => _confirmDelete(context, overall),
            )
          else
            Card(
              child: ListTile(
                leading: const Icon(Icons.savings_outlined),
                title: const Text('No overall budget'),
                subtitle: const Text('Set a limit for total monthly spending.'),
                trailing: TextButton(
                  onPressed: () => _showEditor(context, null),
                  child: const Text('Add'),
                ),
              ),
            ),
          const SizedBox(height: 20),
          Text(
            'Category budgets',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          if (categoryProgress.isEmpty)
            Card(
              child: ListTile(
                leading: const Icon(Icons.category_outlined),
                title: const Text('No category budgets'),
                subtitle:
                    const Text('Limit spending for individual categories.'),
                trailing: TextButton(
                  onPressed: () => _showEditor(context, null),
                  child: const Text('Add'),
                ),
              ),
            )
          else
            Card(
              child: Column(
                children: [
                  for (final item in categoryProgress)
                    _BudgetCard(
                      title: item.category.name,
                      subtitle: null,
                      colorHex: item.category.colorHex,
                      iconName: item.category.iconName,
                      spentCents: item.progress.spentCents,
                      limitCents: item.budget.monthlyLimitCents,
                      onEdit: () => _showEditor(context, item.budget),
                      onDelete: () => _confirmDelete(context, item.budget),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  void _showEditor(BuildContext context, Budget? budget) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: _BudgetEditorSheet(budget: budget),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, Budget budget) async {
    final appState = context.read<AppState>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete budget?'),
        content: const Text('This action cannot be undone.'),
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
    if (confirmed == true) {
      appState.store.deleteBudget(budget.id);
    }
  }
}

class _BudgetCard extends StatelessWidget {
  const _BudgetCard({
    required this.title,
    required this.subtitle,
    required this.colorHex,
    required this.iconName,
    required this.spentCents,
    required this.limitCents,
    required this.onEdit,
    required this.onDelete,
  });

  final String title;
  final String? subtitle;
  final String? colorHex;
  final String? iconName;
  final int spentCents;
  final int limitCents;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final fraction =
        limitCents <= 0 ? 0.0 : (spentCents / limitCents).clamp(0, 1.4);
    final exceeded = spentCents > limitCents;
    final color = exceeded
        ? const Color(0xFFFF453A)
        : fraction > 0.8
            ? const Color(0xFFFF9500)
            : scheme.primary;

    Widget? leading;
    if (colorHex != null && iconName != null) {
      final categoryColor = CategoryIcons.colorFromHex(colorHex!);
      leading = Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: categoryColor.withValues(alpha: 0.15),
          shape: BoxShape.circle,
        ),
        child: Icon(
          CategoryIcons.iconFor(iconName!),
          size: 20,
          color: categoryColor,
        ),
      );
    }

    return Column(
      children: [
        ListTile(
          leading: leading,
          title: Text(title),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: LinearProgressIndicator(
                    value: (fraction / 1.4).clamp(0, 1).toDouble(),
                    minHeight: 7,
                    color: color,
                    backgroundColor: scheme.surfaceContainerHighest,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${appState.formatMoney(spentCents)} of ${appState.formatMoney(limitCents)}'
                  '${exceeded ? ' · over by ${appState.formatMoney(spentCents - limitCents)}' : ''}',
                  style: TextStyle(fontSize: 12, color: color),
                ),
              ],
            ),
          ),
          trailing: PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'edit') onEdit();
              if (value == 'delete') onDelete();
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'edit', child: Text('Edit')),
              PopupMenuItem(value: 'delete', child: Text('Delete')),
            ],
          ),
        ),
        const Divider(height: 1, indent: 16, endIndent: 16),
      ],
    );
  }
}

/// Bottom sheet form for creating or editing a budget.
class _BudgetEditorSheet extends StatefulWidget {
  const _BudgetEditorSheet({this.budget});

  final Budget? budget;

  @override
  State<_BudgetEditorSheet> createState() => _BudgetEditorSheetState();
}

class _BudgetEditorSheetState extends State<_BudgetEditorSheet> {
  final _amountController = TextEditingController();
  String? _categoryId;

  @override
  void initState() {
    super.initState();
    _amountController.text = widget.budget != null
        ? decimalStringFromCents(widget.budget!.monthlyLimitCents)
        : '';
    _categoryId = widget.budget?.categoryId;
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _save() {
    final appState = context.read<AppState>();
    final cents = centsFromDecimalString(_amountController.text);
    if (cents == null || cents <= 0) return;

    if (widget.budget == null) {
      appState.store.addBudget(Budget(
        monthlyLimitCents: cents,
        categoryId: _categoryId,
      ));
    } else {
      appState.store.updateBudget(widget.budget!.copyWith(
        monthlyLimitCents: cents,
        categoryId: _categoryId,
      ));
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final isEditing = widget.budget != null;
    final expenseCategories = appState.store.categories
        .where((c) => c.type.name == 'expense')
        .toList();

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isEditing ? 'Edit Budget' : 'New Budget',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _amountController,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Monthly limit',
              prefixIcon: Icon(Icons.attach_money),
            ),
            autofocus: !isEditing,
          ),
          const SizedBox(height: 16),
          const Text('Applies to'),
          const SizedBox(height: 8),
          DropdownButtonFormField<String?>(
            initialValue: _categoryId,
            decoration: const InputDecoration(labelText: 'Category'),
            items: [
              const DropdownMenuItem<String?>(
                value: null,
                child: Text('Total monthly spending'),
              ),
              for (final category in expenseCategories)
                DropdownMenuItem<String?>(
                  value: category.id,
                  child: Text(category.name),
                ),
            ],
            onChanged: (value) => setState(() => _categoryId = value),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: _save,
                  child: Text(isEditing ? 'Save' : 'Add'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
