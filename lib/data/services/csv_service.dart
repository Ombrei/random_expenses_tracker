import 'package:csv/csv.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../domain/models/account.dart';
import '../../domain/models/category.dart';
import '../../domain/models/finance_transaction.dart';
import '../../domain/models/tag.dart';

/// Preview of a parsed CSV file before column mapping & import.
class CsvPreviewData {
  const CsvPreviewData({
    required this.headers,
    required this.rows,
    required this.suggestedMapping,
  });

  final List<String> headers;
  final List<List<String>> rows;
  final CsvColumnMapping suggestedMapping;
}

/// Column index mapping chosen by the user for CSV import.
class CsvColumnMapping {
  const CsvColumnMapping({
    required this.dateColumn,
    required this.amountColumn,
    this.typeColumn,
    this.accountColumn,
    this.toAccountColumn,
    this.categoryColumn,
    this.tagsColumn,
    this.noteColumn,
    this.hasHeaderRow = true,
  });

  final int dateColumn;
  final int amountColumn;
  final int? typeColumn;
  final int? accountColumn;
  final int? toAccountColumn;
  final int? categoryColumn;
  final int? tagsColumn;
  final int? noteColumn;
  final bool hasHeaderRow;

  CsvColumnMapping copyWith({
    int? dateColumn,
    int? amountColumn,
    int? typeColumn,
    bool clearTypeColumn = false,
    int? accountColumn,
    bool clearAccountColumn = false,
    int? toAccountColumn,
    bool clearToAccountColumn = false,
    int? categoryColumn,
    bool clearCategoryColumn = false,
    int? tagsColumn,
    bool clearTagsColumn = false,
    int? noteColumn,
    bool clearNoteColumn = false,
    bool? hasHeaderRow,
  }) {
    return CsvColumnMapping(
      dateColumn: dateColumn ?? this.dateColumn,
      amountColumn: amountColumn ?? this.amountColumn,
      typeColumn: clearTypeColumn ? null : (typeColumn ?? this.typeColumn),
      accountColumn: clearAccountColumn
          ? null
          : (accountColumn ?? this.accountColumn),
      toAccountColumn: clearToAccountColumn
          ? null
          : (toAccountColumn ?? this.toAccountColumn),
      categoryColumn: clearCategoryColumn
          ? null
          : (categoryColumn ?? this.categoryColumn),
      tagsColumn: clearTagsColumn ? null : (tagsColumn ?? this.tagsColumn),
      noteColumn: clearNoteColumn ? null : (noteColumn ?? this.noteColumn),
      hasHeaderRow: hasHeaderRow ?? this.hasHeaderRow,
    );
  }
}

/// Row-level import skip reason.
class CsvRowError {
  const CsvRowError({required this.rowNumber, required this.reason});

  final int rowNumber;
  final String reason;
}

/// Result of parsing & mapping CSV rows into [FinanceTransaction] records.
class CsvImportParseResult {
  const CsvImportParseResult({
    required this.transactions,
    required this.errors,
  });

  final List<FinanceTransaction> transactions;
  final List<CsvRowError> errors;
}

/// Exports and imports transactions using RFC-4180 CSV.
class CsvService {
  const CsvService();

  static const Uuid _uuid = Uuid();
  static final DateFormat _isoDateFmt = DateFormat('yyyy-MM-dd');

  String exportTransactionsToCsv({
    required List<FinanceTransaction> transactions,
    required List<Account> accounts,
    required List<Category> categories,
    required List<Tag> tags,
  }) {
    final accountMap = <String, String>{for (final a in accounts) a.id: a.name};
    final categoryMap = <String, String>{
      for (final c in categories) c.id: c.name,
    };
    final tagMap = <String, String>{for (final t in tags) t.id: t.name};

    final rows = <List<dynamic>>[
      <dynamic>[
        'date',
        'type',
        'amount',
        'account',
        'to_account',
        'category',
        'tags',
        'note',
      ],
    ];

    for (final tx in transactions) {
      final tagNames = tx.tagIds
          .map((id) => tagMap[id])
          .whereType<String>()
          .join(';');
      rows.add(<dynamic>[
        _isoDateFmt.format(tx.date),
        tx.type.storageKey,
        (tx.amountMinor / 100.0).toStringAsFixed(2),
        accountMap[tx.accountId] ?? '',
        tx.toAccountId == null ? '' : (accountMap[tx.toAccountId!] ?? ''),
        tx.categoryId == null ? '' : (categoryMap[tx.categoryId!] ?? ''),
        tagNames,
        tx.note,
      ]);
    }

    return csv.encode(rows);
  }

  CsvPreviewData parseCsvPreview(String content) {
    final cleanContent = content.startsWith('\uFEFF')
        ? content.substring(1)
        : content;
    final decoded = csv.decode(cleanContent);
    if (decoded.isEmpty) {
      return const CsvPreviewData(
        headers: <String>[],
        rows: <List<String>>[],
        suggestedMapping: CsvColumnMapping(dateColumn: 0, amountColumn: 1),
      );
    }

    final normalizedRows = decoded
        .map((row) => row.map((cell) => cell?.toString().trim() ?? '').toList())
        .where((row) => row.any((cell) => cell.isNotEmpty))
        .toList();

    if (normalizedRows.isEmpty) {
      return const CsvPreviewData(
        headers: <String>[],
        rows: <List<String>>[],
        suggestedMapping: CsvColumnMapping(dateColumn: 0, amountColumn: 1),
      );
    }

    final headers = normalizedRows.first;
    final suggested = _suggestMapping(headers);
    return CsvPreviewData(
      headers: headers,
      rows: normalizedRows,
      suggestedMapping: suggested,
    );
  }

  Future<CsvImportParseResult> buildTransactionsFromCsv({
    required CsvPreviewData preview,
    required CsvColumnMapping mapping,
    required String defaultAccountId,
    required List<Account> existingAccounts,
    required Future<Category> Function(String name, CategoryType type)
    resolveCategory,
    required Future<Tag> Function(String name) resolveTag,
  }) async {
    final dataRows = mapping.hasHeaderRow && preview.rows.isNotEmpty
        ? preview.rows.sublist(1)
        : preview.rows;
    final accountByName = <String, Account>{
      for (final a in existingAccounts) a.name.toLowerCase(): a,
    };

    final transactions = <FinanceTransaction>[];
    final errors = <CsvRowError>[];
    final now = DateTime.now();

    for (var i = 0; i < dataRows.length; i++) {
      final rowNumber = mapping.hasHeaderRow ? i + 2 : i + 1;
      final row = dataRows[i];

      String cellAt(int? index) {
        if (index == null || index < 0 || index >= row.length) return '';
        return row[index].trim();
      }

      final rawDate = cellAt(mapping.dateColumn);
      final parsedDate = _parseDate(rawDate);
      if (parsedDate == null) {
        errors.add(
          CsvRowError(rowNumber: rowNumber, reason: 'Invalid date "$rawDate"'),
        );
        continue;
      }

      final rawAmount = cellAt(mapping.amountColumn);
      final parsedAmountMinor = _parseSignedMinor(rawAmount);
      if (parsedAmountMinor == null || parsedAmountMinor == 0) {
        errors.add(
          CsvRowError(
            rowNumber: rowNumber,
            reason: 'Invalid amount "$rawAmount"',
          ),
        );
        continue;
      }

      final rawType = cellAt(mapping.typeColumn).toLowerCase();
      final TransactionType type;
      if (rawType.isNotEmpty) {
        if (rawType.contains('inc') || rawType == 'credit') {
          type = TransactionType.income;
        } else if (rawType.contains('trans')) {
          type = TransactionType.transfer;
        } else {
          type = TransactionType.expense;
        }
      } else {
        type = parsedAmountMinor > 0
            ? TransactionType.income
            : TransactionType.expense;
      }

      final absAmountMinor = parsedAmountMinor.abs();

      final rawAccount = cellAt(mapping.accountColumn).toLowerCase();
      final accountId = accountByName[rawAccount]?.id ?? defaultAccountId;

      String? toAccountId;
      if (type == TransactionType.transfer) {
        final rawTo = cellAt(mapping.toAccountColumn).toLowerCase();
        toAccountId = accountByName[rawTo]?.id;
        if (toAccountId == null || toAccountId == accountId) {
          errors.add(
            CsvRowError(
              rowNumber: rowNumber,
              reason: 'Transfer target account missing or identical',
            ),
          );
          continue;
        }
      }

      String? categoryId;
      if (type != TransactionType.transfer) {
        final rawCategory = cellAt(mapping.categoryColumn);
        final categoryName = rawCategory.isEmpty
            ? (type == TransactionType.income ? 'Other Income' : 'Misc')
            : rawCategory;
        final catType = type == TransactionType.income
            ? CategoryType.income
            : CategoryType.expense;
        final category = await resolveCategory(categoryName, catType);
        categoryId = category.id;
      }

      final tagIds = <String>[];
      final rawTags = cellAt(mapping.tagsColumn);
      if (rawTags.isNotEmpty) {
        final parts = rawTags.split(RegExp(r'[;|,]'));
        for (final part in parts) {
          final cleanTag = part.trim();
          if (cleanTag.isEmpty) continue;
          final tag = await resolveTag(cleanTag);
          tagIds.add(tag.id);
        }
      }

      final note = cellAt(mapping.noteColumn);

      transactions.add(
        FinanceTransaction(
          id: 'tx_${_uuid.v4()}',
          type: type,
          amountMinor: absAmountMinor,
          accountId: accountId,
          toAccountId: toAccountId,
          categoryId: categoryId,
          date: parsedDate,
          note: note,
          tagIds: tagIds,
          createdAt: now,
        ),
      );
    }

    return CsvImportParseResult(transactions: transactions, errors: errors);
  }

  CsvColumnMapping _suggestMapping(List<String> headers) {
    int? findIndex(List<String> keywords) {
      for (var i = 0; i < headers.length; i++) {
        final h = headers[i].toLowerCase().trim();
        if (keywords.any((k) => h == k || h.contains(k))) {
          return i;
        }
      }
      return null;
    }

    final dateCol = findIndex(<String>['date', 'posted', 'time']) ?? 0;
    final amountCol =
        findIndex(<String>['amount', 'value', 'total', 'debit']) ??
        (headers.length > 1 ? 1 : 0);
    final typeCol = findIndex(<String>['type', 'kind', 'direction']);
    final accountCol = findIndex(<String>['account', 'wallet', 'source']);
    final toAccountCol = findIndex(<String>['to_account', 'destination']);
    final categoryCol = findIndex(<String>['category', 'group']);
    final tagsCol = findIndex(<String>['tags', 'tag', 'label']);
    final noteCol = findIndex(<String>[
      'note',
      'memo',
      'description',
      'details',
      'merchant',
    ]);

    return CsvColumnMapping(
      dateColumn: dateCol,
      amountColumn: amountCol,
      typeColumn: typeCol,
      accountColumn: accountCol,
      toAccountColumn: toAccountCol,
      categoryColumn: categoryCol,
      tagsColumn: tagsCol,
      noteColumn: noteCol,
    );
  }

  DateTime? _parseDate(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final iso = DateTime.tryParse(trimmed);
    if (iso != null) {
      return DateTime(iso.year, iso.month, iso.day);
    }

    const patterns = <String>[
      'yyyy-MM-dd',
      'MM/dd/yyyy',
      'dd/MM/yyyy',
      'yyyy/MM/dd',
      'MMM d, yyyy',
      'MMM d yyyy',
      'dd-MM-yyyy',
      'MM-dd-yyyy',
    ];
    for (final pattern in patterns) {
      try {
        final parsed = DateFormat(pattern).parseStrict(trimmed);
        return DateTime(parsed.year, parsed.month, parsed.day);
      } on FormatException {
        // Try next pattern
      }
    }
    return null;
  }

  int? _parseSignedMinor(String raw) {
    var cleaned = raw.trim();
    if (cleaned.isEmpty) return null;
    var negative = false;
    if (cleaned.startsWith('(') && cleaned.endsWith(')')) {
      negative = true;
      cleaned = cleaned.substring(1, cleaned.length - 1);
    }
    cleaned = cleaned.replaceAll(RegExp(r'[^0-9+\-.]'), '');
    if (cleaned.isEmpty) return null;
    final value = double.tryParse(cleaned);
    if (value == null) return null;
    final minor = (value * 100).round();
    return negative ? -minor.abs() : minor;
  }
}
