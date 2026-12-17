// ─────────────────────────────────────────────────────────────────────────────
// add_screen.dart
// "Log Expense" — focused full-screen flow opened from any Add button
// ─────────────────────────────────────────────────────────────────────────────

import 'package:material_ui/material_ui.dart';

import '../models/transaction.dart';
import '../store/app_store.dart';
import '../theme/app_theme.dart';
import '../widgets/form_widgets.dart';
import '../widgets/ui.dart';

/// Opens the Log Entry screen on top of the current tab
Future<void> openAddScreen(BuildContext context, AppStore store) {
  FocusManager.instance.primaryFocus?.unfocus();
  return Navigator.of(context).push(MaterialPageRoute<void>(
    fullscreenDialog: true,
    builder: (_) => AddScreen(store: store),
  ));
}

class AddScreen extends StatefulWidget {
  final AppStore store;
  const AddScreen({super.key, required this.store});

  @override
  State<AddScreen> createState() => _AddScreenState();
}

class _AddScreenState extends State<AddScreen> {
  static const _maxDigits = 9; // up to ₹99,99,999.99

  // Keypad digits as paise: "8450" → ₹84.50
  String _amountRaw = '';

  TransactionType     _type     = TransactionType.expense;
  TransactionCategory _category = TransactionCategory.food;
  DateTime?           _pickedDate; // null = right now
  bool                _saving   = false;

  final _noteCtrl  = TextEditingController();
  final _noteFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    // Hide the keypad while the system keyboard is up
    _noteFocus.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    _noteFocus.dispose();
    super.dispose();
  }

  int    get _cents  => int.tryParse(_amountRaw) ?? 0;
  double get _amount => _cents / 100;

  // ── Keypad ─────────────────────────────────────────────────────────────────
  void _onKey(String key) {
    _noteFocus.unfocus();
    setState(() {
      if (_amountRaw.isEmpty && key == '0') return; // no leading zeros
      if (_amountRaw.length >= _maxDigits) return;
      _amountRaw += key;
    });
  }

  void _onBackspace() {
    if (_amountRaw.isEmpty) return;
    setState(() => _amountRaw = _amountRaw.substring(0, _amountRaw.length - 1));
  }

  // ── Date ───────────────────────────────────────────────────────────────────
  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await pickTransactionDate(
      context,
      initial:  _pickedDate ?? now,
      keepTime: now,
    );
    if (picked == null || !mounted) return;
    setState(() => _pickedDate = DateUtils.isSameDay(picked, now) ? null : picked);
  }

  // ── Save ───────────────────────────────────────────────────────────────────
  Future<void> _save() async {
    if (_saving) return; // blocks double-tap duplicates
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    if (_cents <= 0) {
      AppTheme.showSnack(messenger, 'Please enter an amount', isError: true);
      return;
    }
    setState(() => _saving = true);

    final category = _type == TransactionType.income
        ? TransactionCategory.income
        : _category;
    final note = _noteCtrl.text.trim();

    final tx = Transaction(
      id:       DateTime.now().microsecondsSinceEpoch.toString(),
      // The note is the transaction's title ("Lunch", "Metro card");
      // without one, the category name is used
      title:    note.isEmpty ? Transaction.defaultTitle(_type, category) : note,
      amount:   _amount,
      type:     _type,
      category: category,
      dateTime: _pickedDate ?? DateTime.now(),
    );

    try {
      await widget.store.addTransaction(tx);
    } catch (e) {
      debugPrint('Save failed: $e');
      if (mounted) setState(() => _saving = false);
      AppTheme.showSnack(messenger, 'Could not save. Please try again.', isError: true);
      return;
    }

    if (mounted) navigator.pop();
    AppTheme.showSnack(messenger, '${tx.type.label} saved · ${formatMoney(tx.amount)}');
  }

  // ── UI ─────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final typing   = _noteFocus.hasFocus;
    final isIncome = _type == TransactionType.income;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(builder: (context, constraints) {
          // Keys are 48px tall, shrinking on very short screens
          final keyHeight =
              ((constraints.maxHeight * 0.3 - 3 * AppTheme.gutterSm) / 4).clamp(40.0, 48.0);

          return Column(
            children: [
              // ── Header ───────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(AppTheme.pageMargin,
                    AppTheme.gutterXl, AppTheme.pageMargin, AppTheme.gutterSm),
                child: Row(
                  children: [
                    CircleIconButton(
                      icon: Icons.close,
                      tooltip: 'Close',
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                    Expanded(
                      child: Text('Log ${_type.label}',
                          textAlign: TextAlign.center, style: AppTheme.headlineMd),
                    ),
                    const SizedBox(width: 36), // balances the close button
                  ],
                ),
              ),

              // ── Amount ───────────────────────────────────────────────
              if (!typing)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.pageMargin, vertical: AppTheme.gutterLg),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                          color: AppTheme.outlineVariant.withValues(alpha: 0.5)),
                    ),
                  ),
                  child: Column(
                    children: [
                      const SectionLabel('Amount'),
                      const SizedBox(height: AppTheme.gutterXs),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          formatMoney(_amount),
                          style: AppTheme.displayMobile
                              .copyWith(color: AppTheme.typeColor(_type)),
                        ),
                      ),
                      const SizedBox(height: AppTheme.gutterSm),
                      DateChip(date: _pickedDate ?? DateTime.now(), onTap: _pickDate),
                    ],
                  ),
                ),

              // ── Form ─────────────────────────────────────────────────
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.pageMargin, vertical: AppTheme.gutterLg),
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  children: [
                    TypeSelector(
                      value: _type,
                      onChanged: (t) => setState(() => _type = t),
                    ),
                    const SizedBox(height: AppTheme.gutterLg),
                    if (!isIncome) ...[
                      LabeledField(
                        label: 'Category',
                        child: CategoryPicker(
                          selected: _category,
                          onSelected: (c) => setState(() => _category = c),
                        ),
                      ),
                      const SizedBox(height: AppTheme.gutterLg),
                    ],
                    LabeledField(
                      label: 'Note (optional)',
                      child: AppTextField(
                        controller: _noteCtrl,
                        focusNode: _noteFocus,
                        hint: isIncome ? 'e.g. Salary, Freelance' : 'e.g. Lunch, Metro card',
                        maxLength: 40,
                      ),
                    ),
                  ],
                ),
              ),

              // ── Keypad + Save ────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(AppTheme.pageMargin, 0,
                    AppTheme.pageMargin, AppTheme.gutterMd),
                child: Column(
                  children: [
                    if (!typing) ...[
                      _Keypad(keyHeight: keyHeight, onKey: _onKey, onBackspace: _onBackspace),
                      const SizedBox(height: AppTheme.gutterMd),
                    ],
                    PillButton(
                      label: 'Save ${_type.label}',
                      expand: true,
                      loading: _saving,
                      onPressed: _save,
                    ),
                  ],
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

// ── _Keypad ───────────────────────────────────────────────────────────────────
class _Keypad extends StatelessWidget {
  final double               keyHeight;
  final ValueChanged<String> onKey;
  final VoidCallback         onBackspace;

  const _Keypad({
    required this.keyHeight,
    required this.onKey,
    required this.onBackspace,
  });

  static const _rows = [
    ['1', '2', '3'],
    ['4', '5', '6'],
    ['7', '8', '9'],
    ['',  '0', '<'],
  ];

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Amount keypad',
      child: Column(
        children: [
          for (var r = 0; r < _rows.length; r++) ...[
            if (r > 0) const SizedBox(height: AppTheme.gutterSm),
            Row(
              children: [
                for (var c = 0; c < 3; c++) ...[
                  if (c > 0) const SizedBox(width: AppTheme.gutterSm),
                  Expanded(
                    child: SizedBox(
                      height: keyHeight,
                      child: _buildKey(_rows[r][c]),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildKey(String key) {
    if (key.isEmpty) return const SizedBox.shrink();
    final isBack = key == '<';
    return Material(
      color: isBack ? AppTheme.errorContainer : AppTheme.surfaceLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        side: isBack
            ? BorderSide.none
            : BorderSide(color: AppTheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        onTap: isBack ? onBackspace : () => onKey(key),
        child: Center(
          child: isBack
              ? const Icon(Icons.backspace_outlined, size: 20,
                  color: AppTheme.onErrorContainer, semanticLabel: 'Backspace')
              : Text(key, style: AppTheme.titleLg),
        ),
      ),
    );
  }
}
