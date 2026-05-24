// ─────────────────────────────────────────────────────────────────────────────
// app_store.dart
// The single source of truth for all app data and state
// All screens listen to this — when data changes, screens rebuild
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/transaction.dart';

class AppStore extends ChangeNotifier {

  // ── Hive Boxes ────────────────────────────────────────────────────────────
  // Think of boxes like tables in a database
  late Box _txBox;        // stores all transactions
  late Box _settingsBox;  // stores user settings (budget etc)

  // ── Private State ─────────────────────────────────────────────────────────
  final List<Transaction> _transactions = [];
  double _monthlyBudget = 3000.0; // default budget
  bool   _isLoading     = true;   // true while loading from Hive

  // ── Public Getters — READ ONLY ────────────────────────────────────────────
  // Screens use these to read data — they cannot change data directly

  // Returns all transactions (newest first)
  List<Transaction> get all => List.unmodifiable(_transactions);

  // Returns only expense transactions
  List<Transaction> get expenses => _transactions
      .where((t) => t.type == TransactionType.expense)
      .toList();

  // Returns only income transactions
  List<Transaction> get incomes => _transactions
      .where((t) => t.type == TransactionType.income)
      .toList();

  // Returns only subscription transactions
  List<Transaction> get subscriptions => _transactions
      .where((t) => t.type == TransactionType.subscription)
      .toList();

  // User's monthly budget setting
  double get monthlyBudget => _monthlyBudget;

  // True while app is loading data on startup
  bool get isLoading => _isLoading;

  // ── Balance Calculations ──────────────────────────────────────────────────

  // Total balance = all income - all expenses
  // e.g. $5,400 income - $3,280 expenses = $2,120 balance
  double get totalBalance {
    double balance = 0;
    for (final t in _transactions) {
      balance += t.isIncome ? t.amount : -t.amount;
    }
    return balance;
  }

  // Sum of all income transactions
  double get totalIncome => _transactions
      .where((t) => t.isIncome)
      .fold(0.0, (sum, t) => sum + t.amount);

  // Sum of all expense transactions
  double get totalExpenses => _transactions
      .where((t) => t.isExpense)
      .fold(0.0, (sum, t) => sum + t.amount);

  // ── This Month Calculations ───────────────────────────────────────────────

  // Total spent this month (expenses only)
  double get spentThisMonth {
    final now = DateTime.now();
    return _transactions
        .where((t) =>
            t.isExpense &&
            t.dateTime.year  == now.year &&
            t.dateTime.month == now.month)
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  // Total income this month
  double get incomeThisMonth {
    final now = DateTime.now();
    return _transactions
        .where((t) =>
            t.isIncome &&
            t.dateTime.year  == now.year &&
            t.dateTime.month == now.month)
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  // How much budget is remaining this month
  double get budgetLeft => _monthlyBudget - spentThisMonth;

  // Budget used as percentage 0.0 to 1.0
  // e.g. 0.75 = 75% used
  double get budgetUsedPercent {
    if (_monthlyBudget <= 0) return 0;
    return (spentThisMonth / _monthlyBudget).clamp(0.0, 1.0);
  }

  // True if user has gone over budget
  bool get isOverBudget => spentThisMonth > _monthlyBudget;

  // Amount spent today only
  double get spentToday {
    final now = DateTime.now();
    return _transactions
        .where((t) =>
            t.isExpense &&
            t.dateTime.year  == now.year &&
            t.dateTime.month == now.month &&
            t.dateTime.day   == now.day)
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  // ── Chart Data ────────────────────────────────────────────────────────────

  // Returns spending grouped by category
  // Used in: Stats screen pie chart
  // e.g. { food: 820.0, transport: 340.0, housing: 2100.0 }
  Map<TransactionCategory, double> get spendingByCategory {
    final map = <TransactionCategory, double>{};
    for (final t in _transactions.where((t) => t.isExpense)) {
      map[t.category] = (map[t.category] ?? 0) + t.amount;
    }
    return map;
  }

  // Returns spending for last 6 months as list
  // Used in: Stats screen bar chart
  // e.g. [1200, 980, 1450, 870, 1100, 1380]
  List<double> get last6MonthsSpending {
    final now = DateTime.now();
    return List.generate(6, (i) {
      // i=0 is 5 months ago, i=5 is current month
      final month = DateTime(now.year, now.month - (5 - i));
      return _transactions
          .where((t) =>
              t.isExpense &&
              t.dateTime.year  == month.year &&
              t.dateTime.month == month.month)
          .fold(0.0, (sum, t) => sum + t.amount);
    });
  }

  // Returns month labels for bar chart
  // e.g. ['Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov']
  List<String> get last6MonthLabels {
    final now    = DateTime.now();
    const months = ['Jan','Feb','Mar','Apr','May','Jun',
                    'Jul','Aug','Sep','Oct','Nov','Dec'];
    return List.generate(6, (i) {
      final month = DateTime(now.year, now.month - (5 - i));
      return months[month.month - 1];
    });
  }

  // ── Monthly Report Data ───────────────────────────────────────────────────

  // Returns all transactions for a specific month and year
  // Used in: PDF monthly report generation
  List<Transaction> transactionsForMonth(int year, int month) {
    return _transactions
        .where((t) =>
            t.dateTime.year  == year &&
            t.dateTime.month == month)
        .toList();
  }

  // Returns total income for a specific month
  double incomeForMonth(int year, int month) {
    return transactionsForMonth(year, month)
        .where((t) => t.isIncome)
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  // Returns total expenses for a specific month
  double expensesForMonth(int year, int month) {
    return transactionsForMonth(year, month)
        .where((t) => t.isExpense)
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  // ── Search and Filter ─────────────────────────────────────────────────────

  // Returns filtered + searched transactions
  // filterIndex: 0=All, 1=Expenses, 2=Income, 3=Subscriptions
  // search: text to search in title or subtitle
  List<Transaction> filtered(int filterIndex, String search) {
    // Step 1: filter by type
    List<Transaction> list;
    switch (filterIndex) {
      case 1:  list = expenses;      break;
      case 2:  list = incomes;       break;
      case 3:  list = subscriptions; break;
      default: list = all;
    }
    // Step 2: filter by search text
    if (search.trim().isEmpty) return list;
    final query = search.toLowerCase();
    return list
        .where((t) =>
            t.title.toLowerCase().contains(query) ||
            t.subtitle.toLowerCase().contains(query))
        .toList();
  }

  // ── Initialization ────────────────────────────────────────────────────────

  // Called ONCE when app starts in main.dart
  // Loads all saved data from phone storage
  Future<void> init() async {
    // Step 1: Initialize Hive
    await Hive.initFlutter();

    // Step 2: Open storage boxes
    _txBox       = await Hive.openBox('transactions');
    _settingsBox = await Hive.openBox('settings');

    // Step 3: Load user settings
    _monthlyBudget = _settingsBox.get(
      'monthlyBudget',
      defaultValue: 3000.0,
    );

    // Step 4: Load all saved transactions
    _transactions.clear();
    for (final key in _txBox.keys) {
      try {
        final raw = _txBox.get(key);
        final map = Map<dynamic, dynamic>.from(raw as Map);
        _transactions.add(Transaction.fromMap(map));
      } catch (_) {
        // Skip corrupted entries
      }
    }

    // Step 5: Sort newest first
    _transactions.sort((a, b) => b.dateTime.compareTo(a.dateTime));

    // Step 6: Done loading
    _isLoading = false;
    notifyListeners(); // tells all screens to rebuild
  }

  // ── Actions — CHANGE DATA ─────────────────────────────────────────────────

  // Save a new transaction to phone and update UI
  Future<void> addTransaction(Transaction t) async {
    await _txBox.put(t.id, t.toMap()); // save to phone
    _transactions.insert(0, t);        // add to top of list
    notifyListeners();                  // rebuild all screens
  }

  // Delete a transaction by ID
  Future<void> deleteTransaction(String id) async {
    await _txBox.delete(id);                       // remove from phone
    _transactions.removeWhere((t) => t.id == id);  // remove from list
    notifyListeners();                              // rebuild all screens
  }

  // Update the monthly budget
  Future<void> setBudget(double budget) async {
    _monthlyBudget = budget;
    await _settingsBox.put('monthlyBudget', budget); // save to phone
    notifyListeners();
  }

  // Delete ALL transactions (used in settings)
  Future<void> clearAll() async {
    await _txBox.clear();
    _transactions.clear();
    notifyListeners();
  }

  // Update an existing transaction
  // Called when user edits and saves a transaction
  Future<void> updateTransaction(Transaction updated) async {
    await _txBox.put(updated.id, updated.toMap()); // update in Hive
    final index = _transactions.indexWhere((t) => t.id == updated.id);
    if (index != -1) {
      _transactions[index] = updated; // update in memory
    }
    notifyListeners(); // rebuild all screens
  }
}