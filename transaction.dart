// ─────────────────────────────────────────────────────────────────────────────
// transaction.dart
// Defines the Transaction data model used across the entire app
// ─────────────────────────────────────────────────────────────────────────────

// ── Transaction Type ──────────────────────────────────────────────────────────
// Every transaction belongs to one of these 3 types
enum TransactionType {
  expense,      // money going OUT  → shown in RED
  income,       // money coming IN  → shown in GREEN
  subscription, // recurring bills  → shown in RED
}

// ── Transaction Category ──────────────────────────────────────────────────────
// Used for grouping in Stats screen and filtering in History screen
enum TransactionCategory {
  food,          // restaurants, groceries, coffee
  transport,     // fuel, taxi, bus, parking
  housing,       // rent, mortgage, maintenance
  entertainment, // netflix, movies, games
  electronics,   // phone, laptop, gadgets
  shop,          // clothes, shopping, amazon
  bills,         // electricity, water, internet
  income,        // salary, freelance, business
  other,         // anything else
}

// ── Transaction Class ─────────────────────────────────────────────────────────
// The main data object — one Transaction = one row in history list
class Transaction {

  // Unique ID — used to identify and delete specific transaction
  // Generated from timestamp: DateTime.now().millisecondsSinceEpoch.toString()
  final String id;

  // Name of transaction — e.g. "Whole Foods Market", "Salary"
  final String title;

  // Category label — e.g. "Food & Groceries", "Transport"
  final String subtitle;

  // Amount in dollars — always positive number
  // e.g. 84.50, 1200.00, 19.99
  final double amount;

  // Type: expense, income or subscription
  final TransactionType type;

  // Category: food, transport, housing, etc.
  final TransactionCategory category;

  // Date and time of transaction
  final DateTime dateTime;

  // Optional note — e.g. "Weekly grocery run"
  final String? notes;

  // Constructor — all fields required except notes
  Transaction({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.type,
    required this.category,
    required this.dateTime,
    this.notes,
  });

  // ── Helper Getters ──────────────────────────────────────────────────────────

  // Returns true if this is an income transaction
  bool get isIncome => type == TransactionType.income;

  // Returns true if this is an expense or subscription
  bool get isExpense => !isIncome;

  // Returns formatted amount string with + or - sign
  // e.g. "+$1,200.00" or "-$84.50"
  String get formattedAmount {
    final sign = isIncome ? '+' : '-';
    return '$sign₹${amount.toStringAsFixed(2)}';
  }

  // ── Category Helpers ────────────────────────────────────────────────────────

  // Returns emoji icon for each category
  // Used in transaction tiles and category cards
  static String categoryIcon(TransactionCategory cat) {
    switch (cat) {
      case TransactionCategory.food:          return '🍽️';
      case TransactionCategory.transport:     return '🚗';
      case TransactionCategory.housing:       return '🏠';
      case TransactionCategory.entertainment: return '🎬';
      case TransactionCategory.electronics:   return '📱';
      case TransactionCategory.shop:          return '🛍️';
      case TransactionCategory.bills:         return '📋';
      case TransactionCategory.income:        return '💵';
      case TransactionCategory.other:         return '💰';
    }
  }

  // Returns readable name for each category
  // Used in Stats screen top categories list
  static String categoryName(TransactionCategory cat) {
    switch (cat) {
      case TransactionCategory.food:          return 'Food & Groceries';
      case TransactionCategory.transport:     return 'Transport';
      case TransactionCategory.housing:       return 'Housing';
      case TransactionCategory.entertainment: return 'Entertainment';
      case TransactionCategory.electronics:   return 'Electronics';
      case TransactionCategory.shop:          return 'Shopping';
      case TransactionCategory.bills:         return 'Bills';
      case TransactionCategory.income:        return 'Income';
      case TransactionCategory.other:         return 'Other';
    }
  }

  // ── Hive Serialization ──────────────────────────────────────────────────────
  // Converts Transaction object → Map so Hive can save it on phone
  // Called when: user saves a new transaction
  Map<String, dynamic> toMap() {
    return {
      'id':       id,
      'title':    title,
      'subtitle': subtitle,
      'amount':   amount,
      'type':     type.index,      // saves as int: 0, 1, 2
      'category': category.index,  // saves as int: 0, 1, 2 ...
      'dateTime': dateTime.toIso8601String(), // saves as "2024-10-24T09:45:00"
      'notes':    notes,
    };
  }

  // Converts Map → Transaction object so app can use it
  // Called when: app starts and loads saved data from Hive
  factory Transaction.fromMap(Map<dynamic, dynamic> map) {
    return Transaction(
      id:       map['id']       as String,
      title:    map['title']    as String,
      subtitle: map['subtitle'] as String,
      amount:   (map['amount']  as num).toDouble(),
      type:     TransactionType.values[map['type'] as int],
      category: TransactionCategory.values[map['category'] as int],
      dateTime: DateTime.parse(map['dateTime'] as String),
      notes:    map['notes']    as String?,
    );
  }

  // ── Copy With ───────────────────────────────────────────────────────────────
  // Creates a copy with some fields changed
  // Useful for editing a transaction
  Transaction copyWith({
    String?              id,
    String?              title,
    String?              subtitle,
    double?              amount,
    TransactionType?     type,
    TransactionCategory? category,
    DateTime?            dateTime,
    String?              notes,
  }) {
    return Transaction(
      id:       id       ?? this.id,
      title:    title    ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      amount:   amount   ?? this.amount,
      type:     type     ?? this.type,
      category: category ?? this.category,
      dateTime: dateTime ?? this.dateTime,
      notes:    notes    ?? this.notes,
    );
  }
}