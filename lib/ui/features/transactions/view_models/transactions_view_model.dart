import 'package:flutter/foundation.dart';

import '../../../../data/repositories/transaction_repository.dart';
import '../../../../domain/models/finance_transaction.dart';
import '../../../../domain/models/pay_period.dart';

/// ViewModel managing search, filter state, and loaded transactions list.
class TransactionsViewModel extends ChangeNotifier {
  TransactionsViewModel({required this._transactionRepo});

  final TransactionRepository _transactionRepo;

  List<FinanceTransaction> _transactions = const <FinanceTransaction>[];
  List<FinanceTransaction> get transactions => _transactions;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isDisposed = false;

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  void _safeNotify() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  bool _currentPeriodOnly = true;
  bool get currentPeriodOnly => _currentPeriodOnly;

  TransactionType? _typeFilter;
  TransactionType? get typeFilter => _typeFilter;

  String? _accountFilterId;
  String? get accountFilterId => _accountFilterId;

  String? _categoryFilterId;
  String? get categoryFilterId => _categoryFilterId;

  String? _tagFilterId;
  String? get tagFilterId => _tagFilterId;

  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  bool get hasActiveFilters =>
      !_currentPeriodOnly ||
      _typeFilter != null ||
      _accountFilterId != null ||
      _categoryFilterId != null ||
      _tagFilterId != null ||
      _searchQuery.trim().isNotEmpty;

  Future<void> load(PayPeriod period) async {
    _isLoading = true;
    _safeNotify();

    try {
      _transactions = await _transactionRepo.getTransactions(
        filter: TransactionFilter(
          startDate: _currentPeriodOnly ? period.start : null,
          exclusiveEndDate: _currentPeriodOnly ? period.exclusiveEnd : null,
          type: _typeFilter,
          accountId: _accountFilterId,
          categoryId: _categoryFilterId,
          tagId: _tagFilterId,
          searchQuery: _searchQuery,
        ),
      );
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<void> setCurrentPeriodOnly(bool value, PayPeriod period) async {
    _currentPeriodOnly = value;
    await load(period);
  }

  Future<void> setTypeFilter(TransactionType? type, PayPeriod period) async {
    _typeFilter = type;
    await load(period);
  }

  Future<void> setAccountFilter(String? accountId, PayPeriod period) async {
    _accountFilterId = accountId;
    await load(period);
  }

  Future<void> setCategoryFilter(String? categoryId, PayPeriod period) async {
    _categoryFilterId = categoryId;
    await load(period);
  }

  Future<void> setTagFilter(String? tagId, PayPeriod period) async {
    _tagFilterId = tagId;
    await load(period);
  }

  Future<void> setSearchQuery(String query, PayPeriod period) async {
    _searchQuery = query;
    await load(period);
  }

  Future<void> clearFilters(PayPeriod period) async {
    _currentPeriodOnly = true;
    _typeFilter = null;
    _accountFilterId = null;
    _categoryFilterId = null;
    _tagFilterId = null;
    _searchQuery = '';
    await load(period);
  }
}
