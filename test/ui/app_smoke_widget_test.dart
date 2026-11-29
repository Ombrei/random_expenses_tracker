import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:random_expenses_tracker/data/database/app_database.dart';
import 'package:random_expenses_tracker/main.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<void> _pumpWithAsyncDb(WidgetTester tester, {int cycles = 10}) async {
  await tester.pump();
  for (var i = 0; i < cycles; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 60)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  testWidgets('renders Home, navigates tabs, validates & logs a transaction', (
    tester,
  ) async {
    final db = AppDatabase(
      databaseFactoryOverride: databaseFactoryFfi,
      databasePathOverride: inMemoryDatabasePath,
    );
    addTearDown(() async => db.close());

    await tester.pumpWidget(
      FinanceTrackerApp(appDatabase: db, nowOverride: DateTime(2026, 11, 29)),
    );

    await _pumpWithAsyncDb(tester, cycles: 22);

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Finance Tracker'), findsOneWidget);
    expect(find.textContaining('₱0.00'), findsWidgets);

    // Switch through tabs
    await tester.tap(find.text('Ledger'));
    await _pumpWithAsyncDb(tester, cycles: 6);
    expect(find.text('Transactions'), findsOneWidget);

    await tester.tap(find.text('Budgets'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Budgets'), findsWidgets);

    await tester.tap(find.text('Analytics'));
    await _pumpWithAsyncDb(tester, cycles: 6);
    expect(find.text('Spending by Category'), findsOneWidget);

    await tester.tap(find.text('More'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Settings & Tools'), findsOneWidget);

    // Back to Home and open Quick-Add sheet
    await tester.tap(find.text('Home'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Add'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Log Transaction'), findsOneWidget);

    // Empty amount shows validation error
    final saveFinder = find.text('Save Transaction');
    await tester.ensureVisible(saveFinder);
    await tester.tap(saveFinder);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Enter an amount greater than 0'), findsOneWidget);

    // Select Allowance - Kurt, enter amount, and save
    final kurtChip = find.text('Allowance - Kurt');
    await tester.ensureVisible(kurtChip);
    await tester.tap(kurtChip);
    await tester.pump();

    await tester.enterText(find.widgetWithText(TextFormField, 'Amount'), '250');
    await tester.ensureVisible(saveFinder);
    await tester.tap(saveFinder);
    await _pumpWithAsyncDb(tester, cycles: 18);

    expect(find.textContaining('-₱250.00'), findsWidgets);

    // One-click Payday Expense Summary
    await tester.tap(find.text('Payday Expense Summary'));
    await _pumpWithAsyncDb(tester, cycles: 10);
    expect(find.text('Total Expenses This Payday'), findsOneWidget);
    expect(find.text('Allowances'), findsOneWidget);
    expect(find.text('Allowance - Kurt'), findsWidgets);
    expect(find.text('Expenses by Category'), findsOneWidget);

    // Back to Home and verify Loans & Bills hub opens
    await tester.pageBack();
    await _pumpWithAsyncDb(tester, cycles: 6);
    await tester.tap(find.text('Loans'));
    await _pumpWithAsyncDb(tester, cycles: 8);
    expect(find.text('Loans & Bills'), findsOneWidget);
    expect(find.text('Add Loan'), findsOneWidget);

    // Let background tab refreshes complete and drain sqflite's 10s lock timer.
    await _pumpWithAsyncDb(tester, cycles: 8);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 11));
  });
}
