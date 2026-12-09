import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../data/models/category.dart';
import '../../../data/persistence/spendly_store.dart';
import '../../../domain/models/transaction_type.dart';
import '../../app_state.dart';
import '../../widgets/category_icons.dart';

/// Categories management: list, create, edit and safe deletion.
class CategoryScreen extends StatelessWidget {
  const CategoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final categories = appState.store.categories;
    final expenses =
        categories.where((c) => c.type == TransactionType.expense).toList();
    final income =
        categories.where((c) => c.type == TransactionType.income).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Categories')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showEditor(context, null),
        child: const Icon(Icons.add),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 96),
        children: [
          _Section(
            title: 'Expense categories',
            categories: expenses,
            onEdit: (category) => _showEditor(context, category),
          ),
          _Section(
            title: 'Income categories',
            categories: income,
            onEdit: (category) => _showEditor(context, category),
          ),
        ],
      ),
    );
  }

  void _showEditor(BuildContext context, Category? category) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: _CategoryEditorSheet(category: category),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.categories,
    required this.onEdit,
  });

  final String title;
  final List<Category> categories;
  final ValueChanged<Category> onEdit;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
        ),
        Card(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              for (final category in categories)
                ListTile(
                  leading: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: CategoryIcons.colorFromHex(category.colorHex)
                          .withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      CategoryIcons.iconFor(category.iconName),
                      size: 20,
                      color: CategoryIcons.colorFromHex(category.colorHex),
                    ),
                  ),
                  title: Text(category.name),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (category.isSystem)
                        const Padding(
                          padding: EdgeInsets.only(right: 8),
                          child: Icon(Icons.lock_outline, size: 16),
                        ),
                      IconButton(
                        icon: const Icon(Icons.edit_outlined, size: 20),
                        onPressed: () => onEdit(category),
                      ),
                      if (!category.isSystem)
                        IconButton(
                          icon: const Icon(Icons.delete_outline, size: 20),
                          onPressed: () =>
                              _confirmDelete(context, category),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _confirmDelete(BuildContext context, Category category) async {
    final appState = context.read<AppState>();
    final result = appState.store.deleteCategory(category.id);
    if (!context.mounted) return;
    final message = switch (result) {
      CategoryDeletionResult.deleted => 'Category "${category.name}" deleted.',
      CategoryDeletionResult.systemProtected =>
        'System categories cannot be deleted.',
      CategoryDeletionResult.inUse =>
        'Category is used by transactions and cannot be deleted.',
    };
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

/// Bottom sheet form for creating or editing a category.
class _CategoryEditorSheet extends StatefulWidget {
  const _CategoryEditorSheet({this.category});

  final Category? category;

  @override
  State<_CategoryEditorSheet> createState() => _CategoryEditorSheetState();
}

class _CategoryEditorSheetState extends State<_CategoryEditorSheet> {
  final _nameController = TextEditingController();
  late String _iconName;
  late Color _color;
  late TransactionType _type;

  static const List<Color> _palette = [
    Color(0xFF34C759),
    Color(0xFFFF9500),
    Color(0xFF0A84FF),
    Color(0xFFBF5AF2),
    Color(0xFFFFD60A),
    Color(0xFFFF375F),
    Color(0xFFFF453A),
    Color(0xFF5E5CE6),
    Color(0xFF30D158),
    Color(0xFF64D2FF),
    Color(0xFF98989D),
  ];

  @override
  void initState() {
    super.initState();
    final category = widget.category;
    _nameController.text = category?.name ?? '';
    _iconName = category?.iconName ?? 'circle';
    _color = category != null
        ? CategoryIcons.colorFromHex(category.colorHex)
        : _palette.first;
    _type = category?.type ?? TransactionType.expense;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _save() {
    final appState = context.read<AppState>();
    final name = _nameController.text.trim();
    if (name.isEmpty) return;

    final colorHex = CategoryIcons.hexFromColor(_color);
    if (widget.category == null) {
      appState.store.addCategory(Category(
        name: name,
        iconName: _iconName,
        colorHex: colorHex,
        type: _type,
      ));
    } else {
      appState.store.updateCategory(widget.category!.copyWith(
        name: name,
        iconName: _iconName,
        colorHex: colorHex,
        type: _type,
      ));
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.category != null;
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isEditing ? 'Edit Category' : 'New Category',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Name'),
            autofocus: !isEditing,
          ),
          const SizedBox(height: 16),
          SegmentedButton<TransactionType>(
            segments: [
              ButtonSegment(
                value: TransactionType.expense,
                label: const Text('Expense'),
              ),
              ButtonSegment(
                value: TransactionType.income,
                label: const Text('Income'),
              ),
            ],
            selected: {_type},
            onSelectionChanged: (selection) =>
                setState(() => _type = selection.first),
          ),
          const SizedBox(height: 16),
          const Text('Icon'),
          const SizedBox(height: 8),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final name in CategoryIcons.availableNames)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: InkWell(
                      onTap: () => setState(() => _iconName = name),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 44,
                        decoration: BoxDecoration(
                          color: _iconName == name
                              ? _color.withValues(alpha: 0.2)
                              : null,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _iconName == name
                                ? _color
                                : Theme.of(context).colorScheme.outlineVariant,
                          ),
                        ),
                        child: Icon(
                          CategoryIcons.iconFor(name),
                          color: _iconName == name
                              ? _color
                              : Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text('Color'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final color in _palette)
                GestureDetector(
                  onTap: () => setState(() => _color = color),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _color == color
                            ? Theme.of(context).colorScheme.onSurface
                            : Colors.transparent,
                        width: 2.5,
                      ),
                    ),
                    child: _color == color
                        ? const Icon(Icons.check,
                            size: 18, color: Colors.white)
                        : null,
                  ),
                ),
            ],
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
