import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../data/import_export/json_backup_service.dart';
import '../../../data/persistence/spendly_store.dart';
import '../../app_state.dart' as presentation;

/// Settings tab: currency, appearance, month start day, export/import and
/// demo data reset.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const List<String> currencies = [
    'USD',
    'EUR',
    'GBP',
    'PLN',
    'CHF',
    'JPY',
    'CAD',
    'AUD',
    'SEK',
    'NOK',
    'DKK',
    'CZK',
  ];

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<presentation.AppState>();
    final settings = appState.settings;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SectionLabel('General'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.attach_money),
                  title: const Text('Currency'),
                  trailing: DropdownButton<String>(
                    value: settings.currencyCode,
                    underline: const SizedBox.shrink(),
                    items: [
                      for (final code in currencies)
                        DropdownMenuItem(
                          value: code,
                          child: Text(code),
                        ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        appState.store.setCurrencyCode(value);
                      }
                    },
                  ),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.dark_mode_outlined),
                  title: const Text('Appearance'),
                  trailing: DropdownButton<AppAppearance>(
                    value: settings.appearance,
                    underline: const SizedBox.shrink(),
                    items: [
                      for (final appearance in AppAppearance.values)
                        DropdownMenuItem(
                          value: appearance,
                          child: Text(_appearanceLabel(appearance)),
                        ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        appState.store.setAppearance(value);
                      }
                    },
                  ),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.calendar_month_outlined),
                  title: const Text('Month starts on day'),
                  subtitle: Text(
                    'Budget periods run from day ${settings.monthStartDay} '
                    'to the same day next month.',
                  ),
                  trailing: DropdownButton<int>(
                    value: settings.monthStartDay,
                    underline: const SizedBox.shrink(),
                    items: [
                      for (var day = 1; day <= 28; day++)
                        DropdownMenuItem(value: day, child: Text('$day')),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        appState.store.setMonthStartDay(value);
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _SectionLabel('Data'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.file_upload_outlined),
                  title: const Text('Export CSV'),
                  subtitle: const Text('Transactions as a spreadsheet file.'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _exportCsv(context, appState),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.backup_outlined),
                  title: const Text('Export JSON backup'),
                  subtitle:
                      const Text('Full backup of categories, budgets and transactions.'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _exportJson(context, appState),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.file_download_outlined),
                  title: const Text('Import JSON backup'),
                  subtitle:
                      const Text('Merges a backup into the current data.'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _importJson(context, appState),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.restart_alt,
                      color: Color(0xFFFF453A)),
                  title: const Text('Reset demo data',
                      style: TextStyle(color: Color(0xFFFF453A))),
                  subtitle: const Text(
                      'Removes all data and restores the sample dataset.'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _resetDemoData(context, appState),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Center(
            child: Text(
              'Spendly · all amounts stored as exact integer cents',
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _appearanceLabel(AppAppearance appearance) => switch (appearance) {
        AppAppearance.system => 'System',
        AppAppearance.light => 'Light',
        AppAppearance.dark => 'Dark',
      };

  Future<void> _exportCsv(
      BuildContext context, presentation.AppState appState) async {
    final csv = appState.store.exportCsv();
    final directory = await getApplicationDocumentsDirectory();
    final stamp =
        DateTime.now().toIso8601String().substring(0, 10).replaceAll('-', '');
    final file = File('${directory.path}/spendly-transactions-$stamp.csv');
    await file.writeAsString(csv, flush: true);
    if (!context.mounted) return;
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        subject: 'Spendly transactions export',
      ),
    );
  }

  Future<void> _exportJson(
      BuildContext context, presentation.AppState appState) async {
    final backup = appState.store.exportBackup();
    final directory = await getApplicationDocumentsDirectory();
    final stamp =
        DateTime.now().toIso8601String().substring(0, 10).replaceAll('-', '');
    final file = File('${directory.path}/spendly-backup-$stamp.json');
    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert(backup),
      flush: true,
    );
    if (!context.mounted) return;
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        subject: 'Spendly backup',
      ),
    );
  }

  Future<void> _importJson(
      BuildContext context, presentation.AppState appState) async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    final path = files.isEmpty ? null : files.first.path;
    if (path == null) return;

    Map<String, dynamic>? document;
    try {
      final decoded = jsonDecode(await File(path).readAsString());
      if (decoded is Map<String, dynamic>) document = decoded;
    } catch (_) {
      document = null;
    }

    if (!context.mounted) return;
    if (document == null) {
      _showMessage(context, 'Could not read that file.');
      return;
    }

    final parsed = JSONBackupService.parse(document);
    if (parsed == null) {
      if (context.mounted) {
        _showMessage(context, 'That file is not a Spendly backup.');
      }
      return;
    }

    final store = appState.store;
    final existingCategoryIds =
        store.categories.map((c) => c.id).toSet();
    final existingTransactionIds =
        store.transactions.map((t) => t.id).toSet();
    final existingBudgetIds = store.budgets.map((b) => b.id).toSet();

    var addedCategories = 0;
    for (final category in parsed.categories) {
      if (!existingCategoryIds.contains(category.id)) {
        store.insertImportedCategory(category);
        addedCategories++;
      }
    }
    var addedTransactions = 0;
    for (final transaction in parsed.transactions) {
      if (!existingTransactionIds.contains(transaction.id)) {
        store.insertImportedTransaction(transaction);
        addedTransactions++;
      }
    }
    var addedBudgets = 0;
    for (final budget in parsed.budgets) {
      if (!existingBudgetIds.contains(budget.id)) {
        store.insertImportedBudget(budget);
        addedBudgets++;
      }
    }
    store.finishImport();

    if (context.mounted) {
      _showMessage(
        context,
        'Imported $addedTransactions transactions, $addedCategories categories '
        'and $addedBudgets budgets.'
        '${parsed.warnings.isNotEmpty ? ' (${parsed.warnings.length} entries skipped.)' : ''}',
      );
    }
  }

  Future<void> _resetDemoData(
      BuildContext context, presentation.AppState appState) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset demo data?'),
        content: const Text(
          'All transactions, budgets and custom categories will be removed '
          'and the sample dataset restored.',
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
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      appState.store.resetDemoData();
      if (context.mounted) {
        _showMessage(context, 'Demo data restored.');
      }
    }
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: Theme.of(context).colorScheme.primary,
            ),
      ),
    );
  }
}
