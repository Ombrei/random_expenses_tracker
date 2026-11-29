import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../data/services/csv_service.dart';
import '../../../core/app_state.dart';

/// CSV export/share and interactive column-mapped CSV bank statement import.
class CsvIoView extends StatefulWidget {
  const CsvIoView({super.key});

  @override
  State<CsvIoView> createState() => _CsvIoViewState();
}

class _CsvIoViewState extends State<CsvIoView> {
  CsvPreviewData? _preview;
  CsvColumnMapping? _mapping;
  String? _defaultAccountId;
  String? _pickedFileName;
  bool _isBusy = false;
  String? _statusMessage;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final accounts = context.read<AppState>().accounts;
    if (_defaultAccountId == null && accounts.isNotEmpty) {
      _defaultAccountId = accounts.first.account.id;
    }
  }

  Future<void> _exportAndShare() async {
    setState(() {
      _isBusy = true;
      _statusMessage = null;
    });

    try {
      final appState = context.read<AppState>();
      final allTransactions = await appState.transactionRepo.getTransactions();
      final csvText = appState.csvService.exportTransactionsToCsv(
        transactions: allTransactions,
        accounts: appState.allAccounts.map((a) => a.account).toList(),
        categories: appState.allCategories,
        tags: appState.tags,
      );

      final dir = await getTemporaryDirectory();
      final stamp = DateTime.now().toIso8601String().split('T').first;
      final filePath = p.join(dir.path, 'finance_tracker_$stamp.csv');
      final file = File(filePath);
      await file.writeAsString(csvText);

      await SharePlus.instance.share(
        ShareParams(
          files: <XFile>[XFile(filePath, mimeType: 'text/csv')],
          text:
              'Personal Finance Tracker CSV Export (${allTransactions.length} transactions)',
        ),
      );

      if (!mounted) return;
      setState(() {
        _statusMessage =
            'Exported ${allTransactions.length} transactions to ${p.basename(filePath)}.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _statusMessage = 'Export failed: $e');
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _pickCsvFile() async {
    setState(() {
      _isBusy = true;
      _statusMessage = null;
    });

    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: <String>['csv', 'txt'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;

      final file = result.files.first;
      final String content;
      if (file.bytes != null) {
        content = utf8.decode(file.bytes!, allowMalformed: true);
      } else if (file.path != null) {
        content = await File(file.path!).readAsString();
      } else {
        return;
      }

      if (!mounted) return;
      final appState = context.read<AppState>();
      final preview = appState.csvService.parseCsvPreview(content);
      setState(() {
        _pickedFileName = file.name;
        _preview = preview;
        _mapping = preview.suggestedMapping;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _statusMessage = 'Failed to read CSV: $e');
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _runImport() async {
    final preview = _preview;
    final mapping = _mapping;
    final defaultAccountId = _defaultAccountId;
    if (preview == null || mapping == null || defaultAccountId == null) return;

    setState(() {
      _isBusy = true;
      _statusMessage = null;
    });

    try {
      final appState = context.read<AppState>();
      final parsed = await appState.csvService.buildTransactionsFromCsv(
        preview: preview,
        mapping: mapping,
        defaultAccountId: defaultAccountId,
        existingAccounts: appState.allAccounts.map((a) => a.account).toList(),
        resolveCategory: (name, type) =>
            appState.categoryRepo.findOrCreateByName(name: name, type: type),
        resolveTag: (name) => appState.tagRepo.findOrCreateByName(name),
      );

      await appState.transactionRepo.insertBatch(parsed.transactions);
      await appState.refreshAll();

      if (!mounted) return;
      setState(() {
        _preview = null;
        _mapping = null;
        _pickedFileName = null;
        _statusMessage =
            'Imported ${parsed.transactions.length} transactions'
            '${parsed.errors.isEmpty ? '.' : ' (${parsed.errors.length} rows skipped).'}';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _statusMessage = 'Import failed: $e');
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final theme = Theme.of(context);
    final accounts = appState.accounts;
    final preview = _preview;
    final mapping = _mapping;

    return Scaffold(
      appBar: AppBar(title: const Text('CSV Import & Export')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 48),
        children: <Widget>[
          if (_statusMessage != null) ...<Widget>[
            Card(
              color: theme.colorScheme.secondaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Text(
                  _statusMessage!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSecondaryContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    'Export Transactions',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Generate an RFC-4180 CSV backup of all transactions (dates, types, amounts, accounts, categories, tags, and notes) and save or share it.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: _isBusy ? null : _exportAndShare,
                    icon: const Icon(Icons.ios_share_rounded),
                    label: const Text('Export & Share CSV'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    'Import Bank / CSV Statement',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Pick any CSV file and map its columns to Date, Amount, Category, Account, and Note.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: _isBusy ? null : _pickCsvFile,
                    icon: const Icon(Icons.upload_file_outlined),
                    label: Text(
                      _pickedFileName == null
                          ? 'Choose CSV File'
                          : 'Selected: $_pickedFileName',
                    ),
                  ),
                  if (preview != null &&
                      mapping != null &&
                      preview.headers.isNotEmpty) ...<Widget>[
                    const Divider(height: 28),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('First row is header'),
                      value: mapping.hasHeaderRow,
                      onChanged: (val) => setState(
                        () => _mapping = mapping.copyWith(hasHeaderRow: val),
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue:
                          accounts.any((a) => a.account.id == _defaultAccountId)
                          ? _defaultAccountId
                          : null,
                      decoration: const InputDecoration(
                        labelText: 'Fallback Account',
                      ),
                      items: accounts
                          .map(
                            (a) => DropdownMenuItem<String>(
                              value: a.account.id,
                              child: Text(a.account.name),
                            ),
                          )
                          .toList(),
                      onChanged: (v) => setState(() => _defaultAccountId = v),
                    ),
                    const SizedBox(height: 12),
                    _ColumnDropdown(
                      label: 'Date Column *',
                      headers: preview.headers,
                      value: mapping.dateColumn,
                      requiredField: true,
                      onChanged: (idx) {
                        if (idx != null) {
                          setState(
                            () => _mapping = mapping.copyWith(dateColumn: idx),
                          );
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    _ColumnDropdown(
                      label: 'Amount Column *',
                      headers: preview.headers,
                      value: mapping.amountColumn,
                      requiredField: true,
                      onChanged: (idx) {
                        if (idx != null) {
                          setState(
                            () =>
                                _mapping = mapping.copyWith(amountColumn: idx),
                          );
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    _ColumnDropdown(
                      label: 'Type Column (optional)',
                      headers: preview.headers,
                      value: mapping.typeColumn,
                      onChanged: (idx) => setState(
                        () => _mapping = idx == null
                            ? mapping.copyWith(clearTypeColumn: true)
                            : mapping.copyWith(typeColumn: idx),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _ColumnDropdown(
                      label: 'Category Column (optional)',
                      headers: preview.headers,
                      value: mapping.categoryColumn,
                      onChanged: (idx) => setState(
                        () => _mapping = idx == null
                            ? mapping.copyWith(clearCategoryColumn: true)
                            : mapping.copyWith(categoryColumn: idx),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _ColumnDropdown(
                      label: 'Account Column (optional)',
                      headers: preview.headers,
                      value: mapping.accountColumn,
                      onChanged: (idx) => setState(
                        () => _mapping = idx == null
                            ? mapping.copyWith(clearAccountColumn: true)
                            : mapping.copyWith(accountColumn: idx),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _ColumnDropdown(
                      label: 'Note / Description Column (optional)',
                      headers: preview.headers,
                      value: mapping.noteColumn,
                      onChanged: (idx) => setState(
                        () => _mapping = idx == null
                            ? mapping.copyWith(clearNoteColumn: true)
                            : mapping.copyWith(noteColumn: idx),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Preview (${preview.rows.length} rows total)',
                      style: theme.textTheme.labelLarge,
                    ),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        columns: List<DataColumn>.generate(
                          preview.headers.length,
                          (i) => DataColumn(
                            label: Text(
                              mapping.hasHeaderRow
                                  ? preview.headers[i]
                                  : 'Col ${i + 1}',
                            ),
                          ),
                        ),
                        rows: preview.rows
                            .skip(mapping.hasHeaderRow ? 1 : 0)
                            .take(4)
                            .map(
                              (row) => DataRow(
                                cells: List<DataCell>.generate(
                                  preview.headers.length,
                                  (i) => DataCell(
                                    Text(i < row.length ? row[i] : ''),
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _isBusy ? null : _runImport,
                      icon: const Icon(Icons.download_done_rounded),
                      label: const Text('Import Transactions'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ColumnDropdown extends StatelessWidget {
  const _ColumnDropdown({
    required this.label,
    required this.headers,
    required this.value,
    required this.onChanged,
    this.requiredField = false,
  });

  final String label;
  final List<String> headers;
  final int? value;
  final ValueChanged<int?> onChanged;
  final bool requiredField;

  @override
  Widget build(BuildContext context) {
    final validValue = (value != null && value! >= 0 && value! < headers.length)
        ? value
        : (requiredField && headers.isNotEmpty ? 0 : null);

    return DropdownButtonFormField<int?>(
      initialValue: validValue,
      decoration: InputDecoration(labelText: label),
      items: <DropdownMenuItem<int?>>[
        if (!requiredField)
          const DropdownMenuItem<int?>(value: null, child: Text('Not mapped')),
        for (var i = 0; i < headers.length; i++)
          DropdownMenuItem<int?>(
            value: i,
            child: Text('Col ${i + 1}: ${headers[i]}'),
          ),
      ],
      onChanged: onChanged,
    );
  }
}
