import 'package:uuid/uuid.dart';

import '../../domain/models/finance_transaction.dart';
import '../../domain/models/loan.dart';
import '../../domain/services/pay_period_calculator.dart';
import '../database/app_database.dart';
import '../database/db_constants.dart';
import 'transaction_repository.dart';

/// Persists tracked loans and atomic loan installment payments.
class LoanRepository {
  LoanRepository({
    required this._appDatabase,
    required this._transactionRepository,
  });

  final AppDatabase _appDatabase;
  final TransactionRepository _transactionRepository;
  static const Uuid _uuid = Uuid();

  Future<List<Loan>> getLoans() async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      DbTables.loans,
      orderBy: 'is_paid_off ASC, next_due_millis ASC, name ASC',
    );
    return rows.map(_fromRow).toList();
  }

  Future<List<LoanPayment>> getPaymentsForLoan(String loanId) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      DbTables.loanPayments,
      where: 'loan_id = ?',
      whereArgs: <Object?>[loanId],
      orderBy: 'date_millis DESC',
    );
    return rows.map(_paymentFromRow).toList();
  }

  Future<void> upsert(Loan loan) async {
    final db = await _appDatabase.database;
    final updated = await db.update(
      DbTables.loans,
      _toRow(loan),
      where: 'id = ?',
      whereArgs: <Object?>[loan.id],
    );
    if (updated == 0) {
      await db.insert(DbTables.loans, _toRow(loan));
    }
  }

  Future<void> delete(String id) async {
    final db = await _appDatabase.database;
    await db.delete(DbTables.loans, where: 'id = ?', whereArgs: <Object?>[id]);
  }

  /// Atomically records a payment against [loan], advances its next due date,
  /// updates paid totals/installments, and optionally logs an Expense
  /// transaction in the ledger.
  Future<Loan> recordPayment({
    required Loan loan,
    required int amountMinor,
    required DateTime date,
    String? accountId,
    bool logAsExpense = true,
    String note = '',
  }) async {
    final db = await _appDatabase.database;
    final paymentId = 'lpay_${_uuid.v4()}';
    String? txId;

    final nextPaidMinor = loan.paidMinor + amountMinor;
    final nextPaidInstallments = loan.paidInstallments + 1;
    final reachedPayoff =
        nextPaidMinor >= loan.totalPayableMinor ||
        (loan.totalInstallments != null &&
            nextPaidInstallments >= loan.totalInstallments!);
    final nextDue = PayPeriodCalculator.clampedMonthDate(
      loan.nextDueDate.year,
      loan.nextDueDate.month + 1,
      loan.dueDayOfMonth,
    );

    final updatedLoan = loan.copyWith(
      paidMinor: nextPaidMinor,
      paidInstallments: nextPaidInstallments,
      nextDueDate: nextDue,
      isPaidOff: reachedPayoff,
    );

    await db.transaction((txn) async {
      if (logAsExpense && accountId != null) {
        txId = 'tx_${_uuid.v4()}';
        final label = loan.name.trim().isEmpty ? loan.providerName : loan.name;
        final txNote = note.trim().isNotEmpty
            ? '$label • ${note.trim()}'
            : '$label payment';
        final tx = FinanceTransaction(
          id: txId!,
          type: TransactionType.expense,
          amountMinor: amountMinor,
          accountId: accountId,
          categoryId: 'cat_loans',
          date: date,
          note: txNote,
          createdAt: DateTime.now(),
        );
        await _transactionRepository.upsertInTransaction(txn, tx);
      }

      await txn.insert(DbTables.loanPayments, <String, Object?>{
        'id': paymentId,
        'loan_id': loan.id,
        'amount_minor': amountMinor,
        'date_millis': date.millisecondsSinceEpoch,
        'account_id': accountId,
        'transaction_id': txId,
        'note': note.trim(),
      });

      await txn.update(
        DbTables.loans,
        _toRow(updatedLoan),
        where: 'id = ?',
        whereArgs: <Object?>[loan.id],
      );
    });

    return updatedLoan;
  }

  Loan _fromRow(Map<String, Object?> row) {
    return Loan(
      id: row['id']! as String,
      name: row['name']! as String,
      providerKey: row['provider_key'] as String?,
      providerName: row['provider_name']! as String,
      loanType: LoanType.fromStorageKey(row['loan_type']! as String),
      totalPayableMinor: (row['total_payable_minor']! as num).toInt(),
      paidMinor: (row['paid_minor']! as num).toInt(),
      installmentMinor: (row['installment_minor']! as num).toInt(),
      totalInstallments: (row['total_installments'] as num?)?.toInt(),
      paidInstallments: (row['paid_installments']! as num).toInt(),
      dueDayOfMonth: (row['due_day_of_month']! as num).toInt(),
      nextDueDate: DateTime.fromMillisecondsSinceEpoch(
        (row['next_due_millis']! as num).toInt(),
      ),
      defaultAccountId: row['default_account_id'] as String?,
      note: (row['note'] as String?) ?? '',
      isPaidOff: (row['is_paid_off']! as num).toInt() == 1,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        (row['created_at_millis']! as num).toInt(),
      ),
    );
  }

  Map<String, Object?> _toRow(Loan loan) {
    return <String, Object?>{
      'id': loan.id,
      'name': loan.name,
      'provider_key': loan.providerKey,
      'provider_name': loan.providerName,
      'loan_type': loan.loanType.storageKey,
      'total_payable_minor': loan.totalPayableMinor,
      'paid_minor': loan.paidMinor,
      'installment_minor': loan.installmentMinor,
      'total_installments': loan.totalInstallments,
      'paid_installments': loan.paidInstallments,
      'due_day_of_month': loan.dueDayOfMonth,
      'next_due_millis': loan.nextDueDate.millisecondsSinceEpoch,
      'default_account_id': loan.defaultAccountId,
      'note': loan.note,
      'is_paid_off': loan.isPaidOff ? 1 : 0,
      'created_at_millis': loan.createdAt.millisecondsSinceEpoch,
    };
  }

  LoanPayment _paymentFromRow(Map<String, Object?> row) {
    return LoanPayment(
      id: row['id']! as String,
      loanId: row['loan_id']! as String,
      amountMinor: (row['amount_minor']! as num).toInt(),
      date: DateTime.fromMillisecondsSinceEpoch(
        (row['date_millis']! as num).toInt(),
      ),
      accountId: row['account_id'] as String?,
      transactionId: row['transaction_id'] as String?,
      note: (row['note'] as String?) ?? '',
    );
  }
}
