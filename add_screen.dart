// ─────────────────────────────────────────────────────────────────────────────
// add_screen.dart
// Screen where users add new income or expense transactions
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../store/app_store.dart';
import '../models/transaction.dart';
import '../theme/app_theme.dart';

// ── AddScreen ─────────────────────────────────────────────────────────────────
class AddScreen extends StatefulWidget {
  final AppStore     store;
  final VoidCallback onSaved; // called after save → goes to Home

  const AddScreen({
    super.key,
    required this.store,
    required this.onSaved,
  });

  @override
  State<AddScreen> createState() => _AddScreenState();
}

class _AddScreenState extends State<AddScreen> {

  // Raw digits entered by user — no decimal point stored
  // "8450" means $84.50
  String _amountRaw = '';

  // Selected category index (0 = Food by default)
  int _categoryIndex = 0;

  // true = income (green), false = expense (red)
  bool _isIncome = false;

  // Selected date — defaults to today
  DateTime _selectedDate = DateTime.now();

  // Notes text
  String _notes = '';

  // Notes text controller
  final _notesCtrl = TextEditingController();

  // ── Category Options ───────────────────────────────────────────────────────
  // Each option has: label, emoji, category enum, subtitle
  static const _categories = [
    _CatOption('Food',     '🍽️', TransactionCategory.food,          'Food & Groceries'),
    _CatOption('Travel',   '🚗', TransactionCategory.transport,     'Transport'),
    _CatOption('Housing',  '🏠', TransactionCategory.housing,       'Housing'),
    _CatOption('Fun',      '🎬', TransactionCategory.entertainment, 'Entertainment'),
    _CatOption('Shop',     '🛍️', TransactionCategory.shop,          'Shopping'),
    _CatOption('Bills',    '📋', TransactionCategory.bills,         'Bills'),
    _CatOption('Tech',     '📱', TransactionCategory.electronics,   'Electronics'),
    _CatOption('Other',    '💰', TransactionCategory.other,         'Other'),
  ];

  // ── Amount Helpers ─────────────────────────────────────────────────────────

  // Converts raw digits to display string
  // "8450" → "84.50"
  String get _displayAmount {
    if (_amountRaw.isEmpty) return '0.00';
    final cents = int.tryParse(_amountRaw) ?? 0;
    return (cents / 100).toStringAsFixed(2);
  }

  // Converts raw digits to actual double value
  double get _numericAmount {
    final cents = int.tryParse(_amountRaw) ?? 0;
    return cents / 100;
  }

  // ── Numpad Handler ─────────────────────────────────────────────────────────
  void _onNumpadKey(String key) {
    setState(() {
      if (key == '<') {
        // Backspace — remove last digit
        if (_amountRaw.isNotEmpty) {
          _amountRaw = _amountRaw.substring(0, _amountRaw.length - 1);
        }
      } else {
        // Add digit — max 9 digits to prevent overflow
        if (_amountRaw.length < 9) {
          // Prevent leading zeros
          if (_amountRaw == '0') return;
          _amountRaw += key;
        }
      }
    });
  }

  // ── Date Picker ────────────────────────────────────────────────────────────
  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context:     context,
      initialDate: _selectedDate,
      firstDate:   DateTime(2020),
      lastDate:    DateTime.now(),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: AppTheme.primary,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  // ── Save Transaction ───────────────────────────────────────────────────────
  Future<void> _save() async {
    // Validate amount
    if (_numericAmount <= 0) {
      _showSnack('Please enter an amount', AppTheme.expenseRed);
      return;
    }

    // Get selected category
    final cat = _categories[_categoryIndex];

    // Build Transaction object
    final tx = Transaction(
      id:       DateTime.now().millisecondsSinceEpoch.toString(),
      title:    cat.label,
      subtitle: _isIncome ? 'Income' : cat.subtitle,
      amount:   _numericAmount,
      type:     _isIncome
          ? TransactionType.income
          : TransactionType.expense,
      category: _isIncome
          ? TransactionCategory.income
          : cat.category,
      dateTime: _selectedDate,
      notes:    _notes.trim().isEmpty ? null : _notes.trim(),
    );

    // Save to Hive via store
    await widget.store.addTransaction(tx);

    // Show success message
    _showSnack(
      _isIncome
          ? '✅ Income saved!'
          : '✅ Expense saved!',
      AppTheme.incomeGreen,
    );

    // Reset form
    _resetForm();

    // Navigate back to Home
    widget.onSaved();
  }

  // ── Reset Form ─────────────────────────────────────────────────────────────
  void _resetForm() {
    setState(() {
      _amountRaw     = '';
      _categoryIndex = 0;
      _isIncome      = false;
      _selectedDate  = DateTime.now();
      _notes         = '';
    });
    _notesCtrl.clear();
  }

  // ── Show Snackbar ──────────────────────────────────────────────────────────
  void _showSnack(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.dmSans(color: Colors.white),
        ),
        backgroundColor: color,
        behavior:        SnackBarBehavior.floating,
        duration:        const Duration(seconds: 2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: _buildAppBar(),
      body: Column(
        children: [

          // ── Amount Display ──────────────────────────────────────────
          Container(
            width:   double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Column(
              children: [
                // Label
                Text(
                  'ENTRY AMOUNT',
                  style: GoogleFonts.dmSans(
                    fontSize:     11,
                    fontWeight:   FontWeight.w700,
                    letterSpacing: 1.4,
                    color:        AppTheme.textLight,
                  ),
                ),
                const SizedBox(height: 8),

                // Amount — animates when number changes
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 100),
                  child: Text(
                    '₹$_displayAmount',
                    key:   ValueKey(_displayAmount),
                    style: GoogleFonts.dmSans(
                      fontSize:   48,
                      fontWeight: FontWeight.w800,
                      color:      _isIncome
                          ? AppTheme.incomeGreen
                          : AppTheme.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── White Bottom Sheet ──────────────────────────────────────
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
              ),
              child: Column(
                children: [
                  // Scrollable form area
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [

                          // ── Category Label ───────────────────────
                          Text(
                            'CATEGORY',
                            style: GoogleFonts.dmSans(
                              fontSize:     11,
                              fontWeight:   FontWeight.w700,
                              letterSpacing: 1.2,
                              color:        AppTheme.textLight,
                            ),
                          ),
                          const SizedBox(height: 10),

                          // ── Category Selector ────────────────────
                          SizedBox(
                            height: 90,
                            child: ListView.separated(
                              scrollDirection:  Axis.horizontal,
                              itemCount:        _categories.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(width: 10),
                              itemBuilder: (context, i) => _CategoryTile(
                                option:     _categories[i],
                                isSelected: _categoryIndex == i,
                                onTap: () =>
                                    setState(() => _categoryIndex = i),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // ── Date Picker Row ──────────────────────
                          GestureDetector(
                            onTap: _pickDate,
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: AppTheme.background,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Row(
                                children: [
                                  // Calendar icon
                                  Container(
                                    width:  38,
                                    height: 38,
                                    decoration: BoxDecoration(
                                      color: AppTheme.divider,
                                      borderRadius:
                                          BorderRadius.circular(10),
                                    ),
                                    child: const Icon(
                                      Icons.calendar_today_outlined,
                                      size:  18,
                                      color: AppTheme.textMid,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  // Date info
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'DATE',
                                        style: GoogleFonts.dmSans(
                                          fontSize:     10,
                                          letterSpacing: 1.0,
                                          color: AppTheme.textLight,
                                        ),
                                      ),
                                      Text(
                                        DateFormat('EEE, MMM d yyyy')
                                            .format(_selectedDate),
                                        style: GoogleFonts.dmSans(
                                          fontSize:   14,
                                          fontWeight: FontWeight.w600,
                                          color:      AppTheme.textDark,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const Spacer(),
                                  const Icon(
                                    Icons.chevron_right,
                                    color: AppTheme.textLight,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),

                          // ── Notes Field ──────────────────────────
                          Text(
                            'NOTES (OPTIONAL)',
                            style: GoogleFonts.dmSans(
                              fontSize:     11,
                              fontWeight:   FontWeight.w600,
                              letterSpacing: 1.1,
                              color:        AppTheme.textLight,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            decoration: BoxDecoration(
                              color:        AppTheme.background,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: TextField(
                              controller: _notesCtrl,
                              onChanged:  (v) => _notes = v,
                              style: GoogleFonts.dmSans(
                                fontSize: 14,
                                color:    AppTheme.textDark,
                              ),
                              decoration: InputDecoration(
                                hintText:  'What was this for?',
                                hintStyle: GoogleFonts.dmSans(
                                  fontSize: 14,
                                  color:    AppTheme.textLight,
                                ),
                                prefixIcon: const Icon(
                                  Icons.notes_outlined,
                                  color: AppTheme.textLight,
                                  size:  20,
                                ),
                                border:         InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // ── Divider ───────────────────────────────────────
                  const Divider(height: 1, color: AppTheme.divider),

                  // ── Custom Numpad ─────────────────────────────────
                  SizedBox(
                    height: 220,
                    child: _NumPad(onKey: _onNumpadKey),
                  ),

                  // ── Save Button ───────────────────────────────────
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                    child: ElevatedButton(
                      onPressed: _save,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primary,
                        minimumSize: const Size(double.infinity, 54),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(
                        _isIncome ? 'Save Income' : 'Save Expense',
                        style: GoogleFonts.dmSans(
                          fontSize:   16,
                          fontWeight: FontWeight.w700,
                          color:      Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── AppBar ─────────────────────────────────────────────────────────────────
  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: AppTheme.background,
      elevation:       0,
      centerTitle:     true,
      // X button — resets form
      leading: IconButton(
        icon:      const Icon(Icons.close, color: AppTheme.primary),
        onPressed: _resetForm,
      ),
      title: Text(
        _isIncome ? 'Add Income' : 'Add Expense',
        style: GoogleFonts.dmSans(
          fontSize:   18,
          fontWeight: FontWeight.w700,
          color:      AppTheme.primary,
        ),
      ),
      // Toggle between Expense and Income
      actions: [
        GestureDetector(
          onTap: () => setState(() => _isIncome = !_isIncome),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin:  const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical:   7,
            ),
            decoration: BoxDecoration(
              color: _isIncome
                  ? AppTheme.incomeGreenLight
                  : AppTheme.expenseRedLight,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              _isIncome ? '+ Income' : '- Expense',
              style: GoogleFonts.dmSans(
                fontSize:   12,
                fontWeight: FontWeight.w700,
                color: _isIncome
                    ? AppTheme.incomeGreen
                    : AppTheme.expenseRed,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ── _CatOption ────────────────────────────────────────────────────────────────
// Data class for a category option
class _CatOption {
  final String               label;
  final String               emoji;
  final TransactionCategory  category;
  final String               subtitle;

  const _CatOption(
    this.label,
    this.emoji,
    this.category,
    this.subtitle,
  );
}

// ── _CategoryTile ─────────────────────────────────────────────────────────────
// Single tappable category button
class _CategoryTile extends StatelessWidget {
  final _CatOption  option;
  final bool        isSelected;
  final VoidCallback onTap;

  const _CategoryTile({
    required this.option,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width:   78,
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : AppTheme.background,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppTheme.primary : Colors.transparent,
            width: 2,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color:      AppTheme.primary.withValues(alpha: 0.15),
                    blurRadius: 10,
                    offset:     const Offset(0, 4),
                  ),
                ]
              : [],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(option.emoji,
                style: const TextStyle(fontSize: 24)),
            const SizedBox(height: 6),
            Text(
              option.label,
              style: GoogleFonts.dmSans(
                fontSize:   11,
                fontWeight: isSelected
                    ? FontWeight.w700
                    : FontWeight.w500,
                color: isSelected
                    ? AppTheme.primary
                    : AppTheme.textMid,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── _NumPad ───────────────────────────────────────────────────────────────────
// Custom number keyboard — 3x4 grid
class _NumPad extends StatelessWidget {
  final ValueChanged<String> onKey;
  const _NumPad({required this.onKey});

  // Numpad layout
  static const _keys = [
    ['1', '2', '3'],
    ['4', '5', '6'],
    ['7', '8', '9'],
    ['',  '0', '<'], // '' = empty/decimal placeholder
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical:    8,
      ),
      child: Column(
        children: _keys.map((row) {
          return Expanded(
            child: Row(
              children: row.map((key) {
                return Expanded(
                  child: key.isEmpty
                      // Empty cell — no button
                      ? const SizedBox()
                      : _NumKey(
                          keyLabel: key,
                          onTap:    () => onKey(key),
                        ),
                );
              }).toList(),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ── _NumKey ───────────────────────────────────────────────────────────────────
// Single key on the numpad
class _NumKey extends StatelessWidget {
  final String    keyLabel;
  final VoidCallback onTap;

  const _NumKey({
    required this.keyLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isBackspace = keyLabel == '<';

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: isBackspace
              ? AppTheme.expenseRedLight
              : AppTheme.background,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: isBackspace
              ? const Icon(
                  Icons.backspace_outlined,
                  color: AppTheme.expenseRed,
                  size:  22,
                )
              : Text(
                  keyLabel,
                  style: GoogleFonts.dmSans(
                    fontSize:   24,
                    fontWeight: FontWeight.w500,
                    color:      AppTheme.textDark,
                  ),
                ),
        ),
      ),
    );
  }
}