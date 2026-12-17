// ─────────────────────────────────────────────────────────────────────────────
// transaction.dart
// The Transaction data model, its enums, and money formatting helpers
// ─────────────────────────────────────────────────────────────────────────────

import 'package:intl/intl.dart';

// ── Transaction Type ──────────────────────────────────────────────────────────
// ⚠️ Hive stores the enum INDEX, so never reorder these — only append.
enum TransactionType {
  expense,      // money going OUT          → red
  income,       // money coming IN          → green
  subscription, // recurring money going OUT → orange
}

extension TransactionTypeX on TransactionType {
  String get label => switch (this) {
        TransactionType.expense      => 'Expense',
        TransactionType.income       => 'Income',
        TransactionType.subscription => 'Subscription',
      };
}

// ── Transaction Category ──────────────────────────────────────────────────────
// ⚠️ Hive stores the enum INDEX, so never reorder these — only append.
enum TransactionCategory {
  food,          // restaurants, groceries, coffee
  transport,     // fuel, taxi, bus, parking
  housing,       // rent, maintenance
  entertainment, // movies, games, streaming
  electronics,   // phone, laptop, gadgets
  shop,          // clothes, shopping
  bills,         // electricity, water, internet
  income,        // salary, freelance, business
  other,         // anything else
}

extension TransactionCategoryX on TransactionCategory {
  // Full name — used in lists, stats and the PDF
  String get label => switch (this) {
        TransactionCategory.food          => 'Food & Groceries',
        TransactionCategory.transport     => 'Transport',
        TransactionCategory.housing       => 'Housing',
        TransactionCategory.entertainment => 'Entertainment',
        TransactionCategory.electronics   => 'Electronics',
        TransactionCategory.shop          => 'Shopping',
        TransactionCategory.bills         => 'Bills',
        TransactionCategory.income        => 'Income',
        TransactionCategory.other         => 'Other',
      };

  // Short name — used on the small category tiles
  String get shortLabel => switch (this) {
        TransactionCategory.food          => 'Food',
        TransactionCategory.transport     => 'Transport',
        TransactionCategory.housing       => 'Housing',
        TransactionCategory.entertainment => 'Fun',
        TransactionCategory.electronics   => 'Tech',
        TransactionCategory.shop          => 'Shopping',
        TransactionCategory.bills         => 'Bills',
        TransactionCategory.income        => 'Income',
        TransactionCategory.other         => 'Other',
      };

  String get emoji => switch (this) {
        TransactionCategory.food          => '🍽️',
        TransactionCategory.transport     => '🚗',
        TransactionCategory.housing       => '🏠',
        TransactionCategory.entertainment => '🎬',
        TransactionCategory.electronics   => '📱',
        TransactionCategory.shop          => '🛍️',
        TransactionCategory.bills         => '📋',
        TransactionCategory.income        => '💵',
        TransactionCategory.other         => '💰',
      };
}

// Categories the user can pick for expenses and subscriptions
// (income always uses TransactionCategory.income)
const List<TransactionCategory> kSpendingCategories = [
  TransactionCategory.food,
  TransactionCategory.transport,
  TransactionCategory.housing,
  TransactionCategory.entertainment,
  TransactionCategory.shop,
  TransactionCategory.bills,
  TransactionCategory.electronics,
  TransactionCategory.other,
];

// ── Money Formatting ──────────────────────────────────────────────────────────
// One place for all ₹ formatting, Indian digit grouping: ₹1,20,000.00
final NumberFormat _money = NumberFormat.currency(
  locale: 'en_IN', symbol: '₹', decimalDigits: 2);
final NumberFormat _moneyWhole = NumberFormat.currency(
  locale: 'en_IN', symbol: '₹', decimalDigits: 0);

/// formatMoney(1200)          → "₹1,200.00"
/// formatMoney(-50)           → "-₹50.00"
/// formatMoney(1200, whole: true) → "₹1,200"
String formatMoney(double value, {bool whole = false}) =>
    (whole ? _moneyWhole : _money).format(value);

// ── Transaction Class ─────────────────────────────────────────────────────────
class Transaction {
  final String              id;       // timestamp-based unique id
  final String              title;    // e.g. "Swiggy order", "Salary"
  final double              amount;   // always positive
  final TransactionType     type;
  final TransactionCategory category;
  final DateTime            dateTime;
  final String?             notes;

  const Transaction({
    required this.id,
    required this.title,
    required this.amount,
    required this.type,
    required this.category,
    required this.dateTime,
    this.notes,
  });

  // ── Helper Getters ──────────────────────────────────────────────────────────
  bool get isIncome       => type == TransactionType.income;
  bool get isExpense      => !isIncome; // expenses + subscriptions
  bool get isSubscription => type == TransactionType.subscription;

  /// Line shown under the title, e.g. "Food & Groceries" or "Subscription · Bills"
  String get subtitle {
    if (isIncome) return 'Income';
    if (isSubscription) return 'Subscription · ${category.label}';
    return category.label;
  }

  /// "+₹1,200.00" or "-₹84.50"
  String get signedAmount => '${isIncome ? '+' : '-'}${formatMoney(amount)}';

  /// Default title when the user leaves the title empty
  static String defaultTitle(TransactionType type, TransactionCategory cat) =>
      type == TransactionType.income ? 'Income' : cat.label;

  // ── Hive Serialization ──────────────────────────────────────────────────────
  Map<String, dynamic> toMap() => {
        'id':       id,
        'title':    title,
        'subtitle': subtitle, // kept so older app versions can still read data
        'amount':   amount,
        'type':     type.index,
        'category': category.index,
        'dateTime': dateTime.toIso8601String(),
        'notes':    notes,
      };

  /// Throws [FormatException] for corrupted entries (caught by AppStore)
  factory Transaction.fromMap(Map<dynamic, dynamic> map) {
    final typeIndex = map['type']     as int;
    final catIndex  = map['category'] as int;
    if (typeIndex < 0 || typeIndex >= TransactionType.values.length ||
        catIndex  < 0 || catIndex  >= TransactionCategory.values.length) {
      throw const FormatException('Unknown transaction type or category');
    }
    final notes = map['notes'] as String?;
    return Transaction(
      id:       map['id']    as String,
      title:    map['title'] as String,
      amount:   (map['amount'] as num).toDouble(),
      type:     TransactionType.values[typeIndex],
      category: TransactionCategory.values[catIndex],
      dateTime: DateTime.parse(map['dateTime'] as String),
      notes:    (notes == null || notes.trim().isEmpty) ? null : notes,
    );
  }

  // ── Copy With ───────────────────────────────────────────────────────────────
  // Pass clearNotes: true to remove the note (passing notes: null keeps it)
  Transaction copyWith({
    String?              title,
    double?              amount,
    TransactionType?     type,
    TransactionCategory? category,
    DateTime?            dateTime,
    String?              notes,
    bool                 clearNotes = false,
  }) {
    return Transaction(
      id:       id,
      title:    title    ?? this.title,
      amount:   amount   ?? this.amount,
      type:     type     ?? this.type,
      category: category ?? this.category,
      dateTime: dateTime ?? this.dateTime,
      notes:    clearNotes ? null : (notes ?? this.notes),
    );
  }
}
