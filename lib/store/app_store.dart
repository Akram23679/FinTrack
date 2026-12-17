// ─────────────────────────────────────────────────────────────────────────────
// app_store.dart
// The single source of truth for all app data and state.
// Screens listen to this — when data changes, they rebuild.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart' show DateUtils;
import 'package:hive_flutter/hive_flutter.dart';

import '../models/transaction.dart';

class AppStore extends ChangeNotifier {
  static const double defaultBudget = 3000.0;

  // ── Hive Boxes ────────────────────────────────────────────────────────────
  late Box _txBox;       // all transactions, keyed by id
  late Box _settingsBox; // user settings (budget)

  // ── Private State ─────────────────────────────────────────────────────────
  // Always kept sorted newest first
  final List<Transaction> _transactions = [];
  double _monthlyBudget = defaultBudget;

  // ── Read-only Getters ─────────────────────────────────────────────────────
  List<Transaction> get all => List.unmodifiable(_transactions);

  List<Transaction> ofType(TransactionType type) =>
      _transactions.where((t) => t.type == type).toList();

  double get monthlyBudget => _monthlyBudget;

  // ── Helpers ───────────────────────────────────────────────────────────────
  static double _sum(Iterable<Transaction> list) =>
      list.fold(0.0, (sum, t) => sum + t.amount);

  static bool _sameMonth(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month;

  void _sortNewestFirst() =>
      _transactions.sort((a, b) => b.dateTime.compareTo(a.dateTime));

  // ── All-time Totals ───────────────────────────────────────────────────────
  double get totalIncome   => _sum(_transactions.where((t) => t.isIncome));
  double get totalExpenses => _sum(_transactions.where((t) => t.isExpense));
  double get totalBalance  => totalIncome - totalExpenses;

  // ── This Month ────────────────────────────────────────────────────────────
  List<Transaction> get thisMonth {
    final now = DateTime.now();
    return transactionsForMonth(now.year, now.month);
  }

  double get spentThisMonth  => _sum(thisMonth.where((t) => t.isExpense));
  double get incomeThisMonth => _sum(thisMonth.where((t) => t.isIncome));

  double get budgetLeft => _monthlyBudget - spentThisMonth;

  /// 0.0 – 1.0 (clamped)
  double get budgetUsedPercent {
    if (_monthlyBudget <= 0) return 0;
    return (spentThisMonth / _monthlyBudget).clamp(0.0, 1.0);
  }

  bool get isOverBudget => spentThisMonth > _monthlyBudget;

  double get spentToday {
    final today = DateUtils.dateOnly(DateTime.now());
    return _sum(_transactions.where(
        (t) => t.isExpense && DateUtils.dateOnly(t.dateTime) == today));
  }

  // ── Chart Data ────────────────────────────────────────────────────────────

  /// Spending for the last 6 months, oldest → current month
  List<double> get last6MonthsSpending {
    final now = DateTime.now();
    return List.generate(6, (i) {
      final month = DateTime(now.year, now.month - (5 - i));
      return _sum(_transactions
          .where((t) => t.isExpense && _sameMonth(t.dateTime, month)));
    });
  }

  /// e.g. ['Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec']
  List<String> get last6MonthLabels {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
                    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final now = DateTime.now();
    return List.generate(6, (i) {
      final month = DateTime(now.year, now.month - (5 - i));
      return months[month.month - 1];
    });
  }

  // ── Monthly Report Data ───────────────────────────────────────────────────
  List<Transaction> transactionsForMonth(int year, int month) => _transactions
      .where((t) => t.dateTime.year == year && t.dateTime.month == month)
      .toList();

  double incomeForMonth(int year, int month) =>
      _sum(transactionsForMonth(year, month).where((t) => t.isIncome));

  double expensesForMonth(int year, int month) =>
      _sum(transactionsForMonth(year, month).where((t) => t.isExpense));

  // ── Search and Filter ─────────────────────────────────────────────────────
  /// filterIndex: 0=All, 1=Expenses, 2=Income, 3=Subscriptions
  /// search: matches title, category or notes
  List<Transaction> filtered(int filterIndex, String search) {
    final list = switch (filterIndex) {
      1 => ofType(TransactionType.expense),
      2 => ofType(TransactionType.income),
      3 => ofType(TransactionType.subscription),
      _ => all,
    };
    final query = search.trim().toLowerCase();
    if (query.isEmpty) return list;
    return list.where((t) =>
        t.title.toLowerCase().contains(query) ||
        t.subtitle.toLowerCase().contains(query) ||
        (t.notes?.toLowerCase().contains(query) ?? false)).toList();
  }

  // ── Initialization ────────────────────────────────────────────────────────
  /// Called once from main() before the app starts
  Future<void> init() async {
    await Hive.initFlutter();
    _txBox       = await Hive.openBox('transactions');
    _settingsBox = await Hive.openBox('settings');

    final savedBudget = _settingsBox.get('monthlyBudget');
    _monthlyBudget = savedBudget is num ? savedBudget.toDouble() : defaultBudget;

    _transactions.clear();
    for (final key in _txBox.keys) {
      try {
        final raw = _txBox.get(key);
        _transactions.add(Transaction.fromMap(Map<dynamic, dynamic>.from(raw as Map)));
      } catch (e) {
        debugPrint('Skipping corrupted transaction $key: $e');
      }
    }
    _sortNewestFirst();
    notifyListeners();
  }

  // ── Actions ───────────────────────────────────────────────────────────────

  Future<void> addTransaction(Transaction t) async {
    await _txBox.put(t.id, t.toMap());
    _transactions.add(t);
    _sortNewestFirst(); // a back-dated entry must not jump to the top
    notifyListeners();
  }

  Future<void> updateTransaction(Transaction updated) async {
    await _txBox.put(updated.id, updated.toMap());
    final index = _transactions.indexWhere((t) => t.id == updated.id);
    if (index != -1) {
      _transactions[index] = updated;
      _sortNewestFirst(); // date may have changed
    }
    notifyListeners();
  }

  Future<void> deleteTransaction(String id) async {
    // Remove from memory first so a swiped Dismissible leaves the tree at once
    _transactions.removeWhere((t) => t.id == id);
    notifyListeners();
    await _txBox.delete(id);
  }

  Future<void> setBudget(double budget) async {
    _monthlyBudget = budget;
    notifyListeners();
    await _settingsBox.put('monthlyBudget', budget);
  }

  Future<void> clearAll() async {
    _transactions.clear();
    notifyListeners();
    await _txBox.clear();
  }
}
