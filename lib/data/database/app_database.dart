import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'db_constants.dart';

/// Manages the local SQLite database connection, schema, and starter seed data.
class AppDatabase {
  AppDatabase({this._databaseFactoryOverride, this._databasePathOverride});

  static const int _schemaVersion = 4;
  static const String _dbFileName = 'finance_tracker.db';

  final DatabaseFactory? _databaseFactoryOverride;
  final String? _databasePathOverride;

  Database? _db;

  Future<Database> get database async {
    final existing = _db;
    if (existing != null && existing.isOpen) {
      return existing;
    }
    final factory = _databaseFactoryOverride ?? databaseFactory;
    final String path;
    if (_databasePathOverride != null) {
      path = _databasePathOverride;
    } else {
      final dbDir = await factory.getDatabasesPath();
      path = p.join(dbDir, _dbFileName);
    }

    final opened = await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: _schemaVersion,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      ),
    );
    _db = opened;
    return opened;
  }

  Future<void> close() async {
    final db = _db;
    if (db != null && db.isOpen) {
      await db.close();
    }
    _db = null;
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      const removedIds = <String>[
        'cat_transport',
        'cat_rent',
        'cat_shopping',
        'cat_fun',
        'cat_care',
      ];
      for (final id in removedIds) {
        final txRefs = await db.rawQuery(
          'SELECT COUNT(*) AS cnt FROM ${DbTables.transactions} '
          'WHERE category_id = ?',
          <Object?>[id],
        );
        final recRefs = await db.rawQuery(
          'SELECT COUNT(*) AS cnt FROM ${DbTables.recurringRules} '
          'WHERE category_id = ?',
          <Object?>[id],
        );
        final count =
            ((txRefs.first['cnt'] as num?)?.toInt() ?? 0) +
            ((recRefs.first['cnt'] as num?)?.toInt() ?? 0);
        if (count == 0) {
          await db.delete(
            DbTables.categories,
            where: 'id = ?',
            whereArgs: <Object?>[id],
          );
        } else {
          await db.update(
            DbTables.categories,
            <String, Object?>{'is_archived': 1},
            where: 'id = ?',
            whereArgs: <Object?>[id],
          );
        }
      }

      final allowances = <(String id, String name, int color, int order)>[
        ('cat_allowance_kurt', 'Allowance - Kurt', 0xFF1565C0, 5),
        ('cat_allowance_kane', 'Allowance - Kane', 0xFF00838F, 6),
        ('cat_allowance_kirsten', 'Allowance - Kirsten', 0xFFC2185B, 7),
        ('cat_allowance_kylie', 'Allowance - Kylie', 0xFF7B1FA2, 8),
        ('cat_allowance_sam', 'Allowance - Sam', 0xFFD84315, 9),
      ];
      for (final item in allowances) {
        await db.insert(DbTables.categories, <String, Object?>{
          'id': item.$1,
          'name': item.$2,
          'type': 'expense',
          'icon_code': Icons.person_outline.codePoint,
          'color_value': item.$3,
          'is_archived': 0,
          'sort_order': item.$4,
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
    }

    if (oldVersion < 3) {
      await db.execute(
        'ALTER TABLE ${DbTables.accounts} ADD COLUMN brand_key TEXT NULL',
      );

      final bankAdditions = <Map<String, Object?>>[
        <String, Object?>{
          'id': 'acc_bpi',
          'name': 'BPI',
          'type': 'bank',
          'initial_balance_minor': 0,
          'icon_code': Icons.account_balance_outlined.codePoint,
          'color_value': 0xFFB11116,
          'brand_key': 'bpi',
          'is_archived': 0,
          'sort_order': 1,
        },
        <String, Object?>{
          'id': 'acc_unionbank',
          'name': 'UnionBank',
          'type': 'bank',
          'initial_balance_minor': 0,
          'icon_code': Icons.account_balance_outlined.codePoint,
          'color_value': 0xFFF37021,
          'brand_key': 'unionbank',
          'is_archived': 0,
          'sort_order': 2,
        },
        <String, Object?>{
          'id': 'acc_maribank',
          'name': 'MariBank',
          'type': 'bank',
          'initial_balance_minor': 0,
          'icon_code': Icons.account_balance_outlined.codePoint,
          'color_value': 0xFFF4511E,
          'brand_key': 'maribank',
          'is_archived': 0,
          'sort_order': 3,
        },
      ];
      for (final row in bankAdditions) {
        await db.insert(
          DbTables.accounts,
          row,
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }

      // Upgrade starter E-Wallet label to branded GCash if untouched
      await db.update(DbTables.accounts, <String, Object?>{
        'name': 'GCash',
        'color_value': 0xFF007DFE,
        'brand_key': 'gcash',
        'sort_order': 4,
      }, where: "id = 'acc_ewallet' AND name = 'E-Wallet (GCash / Maya)'");

      // Remove legacy generic Bank Account if unused so BPI/UnionBank/MariBank shine
      final txRefs = await db.rawQuery(
        'SELECT COUNT(*) AS cnt FROM ${DbTables.transactions} '
        "WHERE account_id = 'acc_bank' OR to_account_id = 'acc_bank'",
      );
      final recRefs = await db.rawQuery(
        'SELECT COUNT(*) AS cnt FROM ${DbTables.recurringRules} '
        "WHERE account_id = 'acc_bank' OR to_account_id = 'acc_bank'",
      );
      final refCount =
          ((txRefs.first['cnt'] as num?)?.toInt() ?? 0) +
          ((recRefs.first['cnt'] as num?)?.toInt() ?? 0);
      if (refCount == 0) {
        await db.delete(DbTables.accounts, where: "id = 'acc_bank'");
      }
    }

    if (oldVersion < 4) {
      await _createLoansAndBillsTables(db);
      await db.insert(DbTables.categories, <String, Object?>{
        'id': 'cat_loans',
        'name': 'Loans & Debt',
        'type': 'expense',
        'icon_code': Icons.request_quote_outlined.codePoint,
        'color_value': 0xFFAD1457,
        'is_archived': 0,
        'sort_order': 5,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
  }

  Future<void> _createLoansAndBillsTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS ${DbTables.loans} (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        provider_key TEXT NULL,
        provider_name TEXT NOT NULL,
        loan_type TEXT NOT NULL,
        total_payable_minor INTEGER NOT NULL,
        paid_minor INTEGER NOT NULL DEFAULT 0,
        installment_minor INTEGER NOT NULL,
        total_installments INTEGER NULL,
        paid_installments INTEGER NOT NULL DEFAULT 0,
        due_day_of_month INTEGER NOT NULL,
        next_due_millis INTEGER NOT NULL,
        default_account_id TEXT NULL,
        note TEXT NOT NULL DEFAULT '',
        is_paid_off INTEGER NOT NULL DEFAULT 0,
        created_at_millis INTEGER NOT NULL,
        FOREIGN KEY (default_account_id) REFERENCES ${DbTables.accounts}(id) ON DELETE SET NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS ${DbTables.loanPayments} (
        id TEXT PRIMARY KEY,
        loan_id TEXT NOT NULL,
        amount_minor INTEGER NOT NULL,
        date_millis INTEGER NOT NULL,
        account_id TEXT NULL,
        transaction_id TEXT NULL,
        note TEXT NOT NULL DEFAULT '',
        FOREIGN KEY (loan_id) REFERENCES ${DbTables.loans}(id) ON DELETE CASCADE,
        FOREIGN KEY (account_id) REFERENCES ${DbTables.accounts}(id) ON DELETE SET NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS ${DbTables.bills} (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        biller_key TEXT NULL,
        category TEXT NOT NULL,
        amount_minor INTEGER NOT NULL,
        due_day_of_month INTEGER NOT NULL,
        next_due_millis INTEGER NOT NULL,
        default_account_id TEXT NULL,
        note TEXT NOT NULL DEFAULT '',
        is_active INTEGER NOT NULL DEFAULT 1,
        last_paid_millis INTEGER NULL,
        last_paid_amount_minor INTEGER NULL,
        FOREIGN KEY (default_account_id) REFERENCES ${DbTables.accounts}(id) ON DELETE SET NULL
      )
    ''');
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE ${DbTables.accounts} (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        initial_balance_minor INTEGER NOT NULL DEFAULT 0,
        icon_code INTEGER NOT NULL,
        color_value INTEGER NOT NULL,
        brand_key TEXT NULL,
        is_archived INTEGER NOT NULL DEFAULT 0,
        sort_order INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE ${DbTables.categories} (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        icon_code INTEGER NOT NULL,
        color_value INTEGER NOT NULL,
        is_archived INTEGER NOT NULL DEFAULT 0,
        sort_order INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE ${DbTables.tags} (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL UNIQUE,
        color_value INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE ${DbTables.transactions} (
        id TEXT PRIMARY KEY,
        type TEXT NOT NULL,
        amount_minor INTEGER NOT NULL,
        account_id TEXT NOT NULL,
        to_account_id TEXT NULL,
        category_id TEXT NULL,
        date_millis INTEGER NOT NULL,
        note TEXT NOT NULL DEFAULT '',
        recurring_rule_id TEXT NULL,
        auto_post_batch_id TEXT NULL,
        created_at_millis INTEGER NOT NULL,
        FOREIGN KEY (account_id) REFERENCES ${DbTables.accounts}(id),
        FOREIGN KEY (to_account_id) REFERENCES ${DbTables.accounts}(id),
        FOREIGN KEY (category_id) REFERENCES ${DbTables.categories}(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE ${DbTables.transactionTags} (
        transaction_id TEXT NOT NULL,
        tag_id TEXT NOT NULL,
        PRIMARY KEY (transaction_id, tag_id),
        FOREIGN KEY (transaction_id) REFERENCES ${DbTables.transactions}(id) ON DELETE CASCADE,
        FOREIGN KEY (tag_id) REFERENCES ${DbTables.tags}(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE ${DbTables.budgets} (
        id TEXT PRIMARY KEY,
        category_id TEXT NULL UNIQUE,
        limit_minor INTEGER NOT NULL,
        alert_threshold_percent INTEGER NOT NULL DEFAULT 80,
        FOREIGN KEY (category_id) REFERENCES ${DbTables.categories}(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE ${DbTables.recurringRules} (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        type TEXT NOT NULL,
        amount_minor INTEGER NOT NULL,
        account_id TEXT NOT NULL,
        to_account_id TEXT NULL,
        category_id TEXT NULL,
        frequency TEXT NOT NULL,
        day_of_month INTEGER NOT NULL,
        second_day_of_month INTEGER NULL,
        next_run_millis INTEGER NOT NULL,
        is_active INTEGER NOT NULL DEFAULT 1,
        last_auto_posted_millis INTEGER NULL,
        note TEXT NOT NULL DEFAULT '',
        FOREIGN KEY (account_id) REFERENCES ${DbTables.accounts}(id),
        FOREIGN KEY (to_account_id) REFERENCES ${DbTables.accounts}(id),
        FOREIGN KEY (category_id) REFERENCES ${DbTables.categories}(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE ${DbTables.appSettings} (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_tx_date ON ${DbTables.transactions}(date_millis)',
    );
    await db.execute(
      'CREATE INDEX idx_tx_account ON ${DbTables.transactions}(account_id)',
    );
    await db.execute(
      'CREATE INDEX idx_tx_category ON ${DbTables.transactions}(category_id)',
    );
    await db.execute(
      'CREATE INDEX idx_tx_batch ON ${DbTables.transactions}(auto_post_batch_id)',
    );

    await _createLoansAndBillsTables(db);
    await _seedStarterData(db);
  }

  Future<void> _seedStarterData(Database db) async {
    final batch = db.batch();

    // Starter accounts
    final accounts = <Map<String, Object?>>[
      <String, Object?>{
        'id': 'acc_cash',
        'name': 'Cash',
        'type': 'cash',
        'initial_balance_minor': 0,
        'icon_code': Icons.payments_outlined.codePoint,
        'color_value': 0xFF2E7D32,
        'brand_key': null,
        'is_archived': 0,
        'sort_order': 0,
      },
      <String, Object?>{
        'id': 'acc_bpi',
        'name': 'BPI',
        'type': 'bank',
        'initial_balance_minor': 0,
        'icon_code': Icons.account_balance_outlined.codePoint,
        'color_value': 0xFFB11116,
        'brand_key': 'bpi',
        'is_archived': 0,
        'sort_order': 1,
      },
      <String, Object?>{
        'id': 'acc_unionbank',
        'name': 'UnionBank',
        'type': 'bank',
        'initial_balance_minor': 0,
        'icon_code': Icons.account_balance_outlined.codePoint,
        'color_value': 0xFFF37021,
        'brand_key': 'unionbank',
        'is_archived': 0,
        'sort_order': 2,
      },
      <String, Object?>{
        'id': 'acc_maribank',
        'name': 'MariBank',
        'type': 'bank',
        'initial_balance_minor': 0,
        'icon_code': Icons.account_balance_outlined.codePoint,
        'color_value': 0xFFF4511E,
        'brand_key': 'maribank',
        'is_archived': 0,
        'sort_order': 3,
      },
      <String, Object?>{
        'id': 'acc_ewallet',
        'name': 'GCash',
        'type': 'e_wallet',
        'initial_balance_minor': 0,
        'icon_code': Icons.account_balance_wallet_outlined.codePoint,
        'color_value': 0xFF007DFE,
        'brand_key': 'gcash',
        'is_archived': 0,
        'sort_order': 4,
      },
      <String, Object?>{
        'id': 'acc_credit',
        'name': 'Credit Card',
        'type': 'credit_card',
        'initial_balance_minor': 0,
        'icon_code': Icons.credit_card_outlined.codePoint,
        'color_value': 0xFF6A1B9A,
        'brand_key': null,
        'is_archived': 0,
        'sort_order': 5,
      },
    ];
    for (final row in accounts) {
      batch.insert(DbTables.accounts, row);
    }

    // Starter expense categories
    final expenseCategories =
        <(String id, String name, IconData icon, int color)>[
          ('cat_food', 'Food & Dining', Icons.restaurant_outlined, 0xFFE65100),
          (
            'cat_groceries',
            'Groceries',
            Icons.shopping_cart_outlined,
            0xFF2E7D32,
          ),
          (
            'cat_bills',
            'Bills & Utilities',
            Icons.receipt_long_outlined,
            0xFF00838F,
          ),
          ('cat_health', 'Health', Icons.medical_services_outlined, 0xFFC62828),
          ('cat_subs', 'Subscriptions', Icons.autorenew_outlined, 0xFF283593),
          (
            'cat_loans',
            'Loans & Debt',
            Icons.request_quote_outlined,
            0xFFAD1457,
          ),
          (
            'cat_allowance_kurt',
            'Allowance - Kurt',
            Icons.person_outline,
            0xFF1565C0,
          ),
          (
            'cat_allowance_kane',
            'Allowance - Kane',
            Icons.person_outline,
            0xFF00838F,
          ),
          (
            'cat_allowance_kirsten',
            'Allowance - Kirsten',
            Icons.person_outline,
            0xFFC2185B,
          ),
          (
            'cat_allowance_kylie',
            'Allowance - Kylie',
            Icons.person_outline,
            0xFF7B1FA2,
          ),
          (
            'cat_allowance_sam',
            'Allowance - Sam',
            Icons.person_outline,
            0xFFD84315,
          ),
          ('cat_misc', 'Misc', Icons.category_outlined, 0xFF546E7A),
        ];

    for (var i = 0; i < expenseCategories.length; i++) {
      final item = expenseCategories[i];
      batch.insert(DbTables.categories, <String, Object?>{
        'id': item.$1,
        'name': item.$2,
        'type': 'expense',
        'icon_code': item.$3.codePoint,
        'color_value': item.$4,
        'is_archived': 0,
        'sort_order': i,
      });
    }

    // Starter income categories
    final incomeCategories =
        <(String id, String name, IconData icon, int color)>[
          ('cat_salary', 'Salary', Icons.work_outline, 0xFF1B5E20),
          ('cat_freelance', 'Freelance', Icons.laptop_mac_outlined, 0xFF00695C),
          ('cat_bonus', 'Bonus', Icons.card_giftcard_outlined, 0xFF0277BD),
          (
            'cat_interest',
            'Cashback & Interest',
            Icons.savings_outlined,
            0xFF558B2F,
          ),
          (
            'cat_other_in',
            'Other Income',
            Icons.attach_money_outlined,
            0xFF37474F,
          ),
        ];

    for (var i = 0; i < incomeCategories.length; i++) {
      final item = incomeCategories[i];
      batch.insert(DbTables.categories, <String, Object?>{
        'id': item.$1,
        'name': item.$2,
        'type': 'income',
        'icon_code': item.$3.codePoint,
        'color_value': item.$4,
        'is_archived': 0,
        'sort_order': i,
      });
    }

    // Starter tags
    final tags = <(String id, String name, int color)>[
      ('tag_essential', 'essential', 0xFF2E7D32),
      ('tag_want', 'want', 0xFFD84315),
      ('tag_work', 'work', 0xFF1565C0),
      ('tag_family', 'family', 0xFF6A1B9A),
      ('tag_reimbursable', 'reimbursable', 0xFF00838F),
    ];
    for (final tag in tags) {
      batch.insert(DbTables.tags, <String, Object?>{
        'id': tag.$1,
        'name': tag.$2,
        'color_value': tag.$3,
      });
    }

    // Default settings (PHP ₱, Semi-monthly 13th & 28th, System theme)
    final defaultSettings = <String, String>{
      DbSettingsKeys.currencyCode: 'PHP',
      DbSettingsKeys.currencySymbol: '₱',
      DbSettingsKeys.themeMode: 'system',
      DbSettingsKeys.cycleType: 'semi_monthly',
      DbSettingsKeys.payday1: '13',
      DbSettingsKeys.payday2: '28',
      DbSettingsKeys.monthStartDay: '1',
    };
    defaultSettings.forEach((key, value) {
      batch.insert(DbTables.appSettings, <String, Object?>{
        'key': key,
        'value': value,
      });
    });

    await batch.commit(noResult: true);
  }
}
