// Unit tests for the Transaction model. Run with: flutter test
// (Replaces the default widget_test.dart, which needs Hive and won't run.)

import 'package:fintrack/models/transaction.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final base = Transaction(
    id: '1',
    title: 'Swiggy order',
    amount: 84.5,
    type: TransactionType.expense,
    category: TransactionCategory.food,
    dateTime: DateTime(2026, 12, 17, 9, 45),
    notes: 'Lunch',
  );

  test('toMap / fromMap round-trip keeps every field', () {
    final copy = Transaction.fromMap(base.toMap());
    expect(copy.id, base.id);
    expect(copy.title, base.title);
    expect(copy.amount, base.amount);
    expect(copy.type, base.type);
    expect(copy.category, base.category);
    expect(copy.dateTime, base.dateTime);
    expect(copy.notes, base.notes);
  });

  test('fromMap rejects unknown enum indexes', () {
    final bad = base.toMap()..['type'] = 99;
    expect(() => Transaction.fromMap(bad), throwsFormatException);
  });

  test('copyWith(clearNotes: true) removes the note', () {
    expect(base.copyWith(clearNotes: true).notes, isNull);
    expect(base.copyWith(title: 'New').notes, 'Lunch');
  });

  test('subtitle depends on type', () {
    expect(base.subtitle, 'Food & Groceries');
    expect(base.copyWith(type: TransactionType.subscription,
        category: TransactionCategory.bills).subtitle, 'Subscription · Bills');
    expect(base.copyWith(type: TransactionType.income,
        category: TransactionCategory.income).subtitle, 'Income');
  });

  test('formatMoney uses ₹ and Indian grouping', () {
    expect(formatMoney(120000), '₹1,20,000.00');
    expect(formatMoney(1200, whole: true), '₹1,200');
    expect(base.signedAmount, '-₹84.50');
  });
}
