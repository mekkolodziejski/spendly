import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/validation.dart';
import '../../../data/models/category.dart';
import '../../../data/models/transaction.dart';
import '../../../domain/models/transaction_type.dart';
import '../../app_state.dart';
import '../../widgets/category_icons.dart';

/// Create/edit form for a transaction. Returns true via Navigator.pop when
/// the transaction was saved.
class TransactionEditorScreen extends StatefulWidget {
  const TransactionEditorScreen({super.key, this.transaction});

  final Transaction? transaction;

  bool get isEditing => transaction != null;

  @override
  State<TransactionEditorScreen> createState() => _TransactionEditorScreenState();
}

class _TransactionEditorScreenState extends State<TransactionEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _notesController = TextEditingController();

  late TransactionType _type;
  late DateTime _date;
  String? _categoryId;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final transaction = widget.transaction;
    _type = transaction?.type ?? TransactionType.expense;
    _date = transaction?.date ?? DateTime.now();
    _categoryId = transaction?.categoryId;
    _amountController.text =
        transaction != null ? _plainAmount(transaction.amountCents) : '';
    _descriptionController.text = transaction?.description ?? '';
    _notesController.text = transaction?.notes ?? '';
  }

  String _plainAmount(int cents) {
    final whole = cents ~/ 100;
    final fraction = (cents % 100).toString().padLeft(2, '0');
    return '$whole.$fraction';
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  void _save() {
    final appState = context.read<AppState>();
    final error = TransactionValidator.validate(
      amountText: _amountController.text,
      description: _descriptionController.text,
      hasCategory: _categoryId != null,
      date: _date,
    );
    if (error != null) {
      setState(() => _errorMessage = error.message);
      return;
    }

    final amountCents =
        parseAmountCents(_amountController.text) ?? 0;
    final description = _descriptionController.text.trim();
    final notes = _notesController.text.trim();

    if (widget.isEditing) {
      final updated = widget.transaction!.copyWith(
        amountCents: amountCents,
        type: _type,
        description: description,
        date: _date,
        notes: notes.isEmpty ? null : notes,
        categoryId: _categoryId,
      );
      appState.store.updateTransaction(updated);
    } else {
      appState.store.addTransaction(Transaction(
        amountCents: amountCents,
        type: _type,
        currencyCode: appState.settings.currencyCode,
        description: description,
        date: _date,
        notes: notes.isEmpty ? null : notes,
        categoryId: _categoryId,
      ));
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final categories = appState.store.categories
        .where((category) => category.type == _type)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Edit Transaction' : 'New Transaction'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SegmentedButton<TransactionType>(
              segments: [
                ButtonSegment(
                  value: TransactionType.expense,
                  label: const Text('Expense'),
                  icon: const Icon(Icons.arrow_upward),
                ),
                ButtonSegment(
                  value: TransactionType.income,
                  label: const Text('Income'),
                  icon: const Icon(Icons.arrow_downward),
                ),
              ],
              selected: {_type},
              onSelectionChanged: (selection) {
                setState(() {
                  _type = selection.first;
                  // Drop a category that belongs to the other type.
                  final category = appState.store.categoryById(_categoryId);
                  if (category != null && category.type != _type) {
                    _categoryId = null;
                  }
                });
              },
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _amountController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
              ],
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
              ),
              decoration: const InputDecoration(
                labelText: 'Amount',
                prefixIcon: Icon(Icons.attach_money),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Enter an amount.';
                }
                if (parseAmountCents(value) == null) {
                  return 'Enter a valid number.';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _descriptionController,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Description',
                prefixIcon: Icon(Icons.description_outlined),
              ),
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Description can\'t be empty.'
                  : null,
            ),
            const SizedBox(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_today_outlined),
              title: const Text('Date'),
              trailing: Text(_date.toString().split(' ').first),
              onTap: _pickDate,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Category',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 8),
            if (categories.isEmpty)
              Text(
                'No categories of this type. Create one from the Categories screen.',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 13,
                ),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final category in categories)
                    _CategoryChoice(
                      category: category,
                      selected: category.id == _categoryId,
                      onTap: () =>
                          setState(() => _categoryId = category.id),
                    ),
                ],
              ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _notesController,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Notes (optional)',
                alignLabelWithHint: true,
              ),
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 16),
              Text(
                _errorMessage!,
                style: const TextStyle(color: Color(0xFFFF453A)),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _save,
              child: Text(widget.isEditing ? 'Save Changes' : 'Add Transaction'),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryChoice extends StatelessWidget {
  const _CategoryChoice({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final Category category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = CategoryIcons.colorFromHex(category.colorHex);
    return ChoiceChip(
      selected: selected,
      avatar: Icon(
        CategoryIcons.iconFor(category.iconName),
        size: 16,
        color: selected ? color : null,
      ),
      label: Text(category.name),
      onSelected: (_) => onTap(),
    );
  }
}
