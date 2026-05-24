// ─────────────────────────────────────────────────────────────────────────────
// edit_transaction_sheet.dart
// Bottom sheet for editing an existing transaction
// Opens when user taps on any transaction tile
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../models/transaction.dart';
import '../store/app_store.dart';
import '../theme/app_theme.dart';

// ── Show Edit Sheet ───────────────────────────────────────────────────────────
// Call this function to open the edit bottom sheet
Future<void> showEditTransactionSheet({
  required BuildContext context,
  required Transaction  transaction,
  required AppStore     store,
}) async {
  await showModalBottomSheet(
    context:            context,
    isScrollControlled: true, // allows sheet to grow with keyboard
    backgroundColor:    Colors.transparent,
    builder: (_) => _EditSheet(
      transaction: transaction,
      store:       store,
    ),
  );
}

// ── _EditSheet ────────────────────────────────────────────────────────────────
class _EditSheet extends StatefulWidget {
  final Transaction transaction;
  final AppStore    store;

  const _EditSheet({
    required this.transaction,
    required this.store,
  });

  @override
  State<_EditSheet> createState() => _EditSheetState();
}

class _EditSheetState extends State<_EditSheet> {

  // Form controllers pre-filled with existing data
  late final TextEditingController _titleCtrl;
  late final TextEditingController _amountCtrl;
  late final TextEditingController _notesCtrl;

  late TransactionCategory _category;
  late TransactionType     _type;
  late DateTime            _date;

  // Category options
  static const _categories = [
    _CatOpt('Food',     '🍽️', TransactionCategory.food),
    _CatOpt('Travel',   '🚗', TransactionCategory.transport),
    _CatOpt('Housing',  '🏠', TransactionCategory.housing),
    _CatOpt('Fun',      '🎬', TransactionCategory.entertainment),
    _CatOpt('Shop',     '🛍️', TransactionCategory.shop),
    _CatOpt('Bills',    '📋', TransactionCategory.bills),
    _CatOpt('Tech',     '📱', TransactionCategory.electronics),
    _CatOpt('Income',   '💵', TransactionCategory.income),
    _CatOpt('Other',    '💰', TransactionCategory.other),
  ];

  @override
  void initState() {
    super.initState();
    // Pre-fill all fields with existing transaction data
    _titleCtrl  = TextEditingController(text: widget.transaction.title);
    _amountCtrl = TextEditingController(
        text: widget.transaction.amount.toStringAsFixed(2));
    _notesCtrl  = TextEditingController(
        text: widget.transaction.notes ?? '');
    _category   = widget.transaction.category;
    _type       = widget.transaction.type;
    _date       = widget.transaction.dateTime;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  // ── Pick Date ──────────────────────────────────────────────────────────────
  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context:     context,
      initialDate: _date,
      firstDate:   DateTime(2020),
      lastDate:    DateTime.now(),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(primary: AppTheme.primary),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _date = picked);
  }

  // ── Save Changes ───────────────────────────────────────────────────────────
  Future<void> _save() async {
    final title  = _titleCtrl.text.trim();
    final amount = double.tryParse(_amountCtrl.text.trim()) ?? 0;

    if (title.isEmpty) {
      _showSnack('Please enter a title', AppTheme.expenseRed);
      return;
    }
    if (amount <= 0) {
      _showSnack('Please enter a valid amount', AppTheme.expenseRed);
      return;
    }

    // Build updated transaction keeping same ID
    final updated = widget.transaction.copyWith(
      title:    title,
      subtitle: _type == TransactionType.income
          ? 'Income'
          : Transaction.categoryName(_category),
      amount:   amount,
      type:     _type,
      category: _category,
      dateTime: _date,
      notes:    _notesCtrl.text.trim().isEmpty
          ? null
          : _notesCtrl.text.trim(),
    );

    // Save to Hive via store
    await widget.store.updateTransaction(updated);

    _showSnack('✅ Transaction updated!', AppTheme.incomeGreen);

    if (mounted) Navigator.pop(context);
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg,
          style: GoogleFonts.dmSans(color: Colors.white)),
      backgroundColor: color,
      behavior:        SnackBarBehavior.floating,
      duration:        const Duration(seconds: 2),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.all(16),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final isIncome = _type == TransactionType.income;
    final bottomPadding = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: const BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomPadding),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize:       MainAxisSize.min,
          children: [

            // ── Header ───────────────────────────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Edit Transaction',
                  style: GoogleFonts.dmSans(
                    fontSize:   20,
                    fontWeight: FontWeight.w800,
                    color:      AppTheme.textDark,
                  ),
                ),
                // Income / Expense toggle
                GestureDetector(
                  onTap: () => setState(() {
                    _type = isIncome
                        ? TransactionType.expense
                        : TransactionType.income;
                    if (!isIncome) {
                      _category = TransactionCategory.income;
                    }
                  }),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                      color: isIncome
                          ? AppTheme.incomeGreenLight
                          : AppTheme.expenseRedLight,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      isIncome ? '+ Income' : '- Expense',
                      style: GoogleFonts.dmSans(
                        fontSize:   12,
                        fontWeight: FontWeight.w700,
                        color: isIncome
                            ? AppTheme.incomeGreen
                            : AppTheme.expenseRed,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // ── Title Field ───────────────────────────────────────────
            const _Label('TITLE'),
            const SizedBox(height: 8),
            _InputField(
              controller:  _titleCtrl,
              hint:        'e.g. Whole Foods Market',
              icon:        Icons.title_outlined,
              keyboardType: TextInputType.text,
            ),
            const SizedBox(height: 14),

            // ── Amount Field ──────────────────────────────────────────
            const _Label('AMOUNT'),
            const SizedBox(height: 8),
            _InputField(
              controller:   _amountCtrl,
              hint:         '0.00',
              icon:         Icons.attach_money_outlined,
              keyboardType: const TextInputType.numberWithOptions(
                  decimal: true),
            ),
            const SizedBox(height: 14),

            // ── Category ──────────────────────────────────────────────
            const _Label('CATEGORY'),
            const SizedBox(height: 10),
            SizedBox(
              height: 80,
              child: ListView.separated(
                scrollDirection:  Axis.horizontal,
                itemCount:        _categories.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final cat      = _categories[i];
                  final selected = _category == cat.category;
                  return GestureDetector(
                    onTap: () => setState(() => _category = cat.category),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width:   72,
                      decoration: BoxDecoration(
                        color: selected ? Colors.white : AppTheme.background,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: selected
                              ? AppTheme.primary
                              : Colors.transparent,
                          width: 2,
                        ),
                        boxShadow: selected ? [
                          BoxShadow(
                            color:      AppTheme.primary.withValues(alpha: 0.12),
                            blurRadius: 8,
                            offset:     const Offset(0, 3),
                          ),
                        ] : [],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(cat.emoji,
                              style: const TextStyle(fontSize: 22)),
                          const SizedBox(height: 4),
                          Text(
                            cat.label,
                            style: GoogleFonts.dmSans(
                              fontSize:   10,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: selected
                                  ? AppTheme.primary
                                  : AppTheme.textMid,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 14),

            // ── Date ──────────────────────────────────────────────────
            const _Label('DATE'),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: _pickDate,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color:        AppTheme.background,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today_outlined,
                        size: 18, color: AppTheme.textMid),
                    const SizedBox(width: 10),
                    Text(
                      DateFormat('EEE, MMM d yyyy').format(_date),
                      style: GoogleFonts.dmSans(
                        fontSize:   14,
                        fontWeight: FontWeight.w600,
                        color:      AppTheme.textDark,
                      ),
                    ),
                    const Spacer(),
                    const Icon(Icons.chevron_right,
                        color: AppTheme.textLight),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // ── Notes Field ───────────────────────────────────────────
            const _Label('NOTES (OPTIONAL)'),
            const SizedBox(height: 8),
            _InputField(
              controller:  _notesCtrl,
              hint:        'What was this for?',
              icon:        Icons.notes_outlined,
              keyboardType: TextInputType.text,
            ),
            const SizedBox(height: 24),

            // ── Save Button ───────────────────────────────────────────
            SizedBox(
              width:  double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  'Save Changes',
                  style: GoogleFonts.dmSans(
                    fontSize:   16,
                    fontWeight: FontWeight.w700,
                    color:      Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

// ── Helper Widgets ────────────────────────────────────────────────────────────

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: GoogleFonts.dmSans(
      fontSize:     11,
      fontWeight:   FontWeight.w700,
      letterSpacing: 1.2,
      color:        AppTheme.textLight,
    ),
  );
}

class _InputField extends StatelessWidget {
  final TextEditingController controller;
  final String                hint;
  final IconData              icon;
  final TextInputType         keyboardType;

  const _InputField({
    required this.controller,
    required this.hint,
    required this.icon,
    required this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color:        AppTheme.background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: TextField(
        controller:   controller,
        keyboardType: keyboardType,
        style: GoogleFonts.dmSans(
          fontSize:   14,
          color:      AppTheme.textDark,
          fontWeight: FontWeight.w500,
        ),
        decoration: InputDecoration(
          hintText:  hint,
          hintStyle: GoogleFonts.dmSans(
              fontSize: 14, color: AppTheme.textLight),
          prefixIcon: Icon(icon,
              color: AppTheme.textLight, size: 20),
          border:         InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }
}

// ── _CatOpt ───────────────────────────────────────────────────────────────────
class _CatOpt {
  final String               label;
  final String               emoji;
  final TransactionCategory  category;
  const _CatOpt(this.label, this.emoji, this.category);
}