// ─────────────────────────────────────────────────────────────────────────────
// edit_transaction_sheet.dart
// Bottom sheet for editing an existing transaction (opens on row tap)
// ─────────────────────────────────────────────────────────────────────────────

import 'package:material_ui/material_ui.dart';

import '../models/transaction.dart';
import '../store/app_store.dart';
import '../theme/app_theme.dart';
import 'form_widgets.dart';
import 'ui.dart';

Future<void> showEditTransactionSheet({
  required BuildContext context,
  required Transaction  transaction,
  required AppStore     store,
}) {
  return showModalBottomSheet(
    context:            context,
    isScrollControlled: true, // lets the sheet grow above the keyboard
    useSafeArea:        true,
    showDragHandle:     true,
    builder: (_) => _EditSheet(transaction: transaction, store: store),
  );
}

class _EditSheet extends StatefulWidget {
  final Transaction transaction;
  final AppStore    store;
  const _EditSheet({required this.transaction, required this.store});

  @override
  State<_EditSheet> createState() => _EditSheetState();
}

class _EditSheetState extends State<_EditSheet> {
  late final TextEditingController _noteCtrl;    // → title
  late final TextEditingController _amountCtrl;
  late final TextEditingController _detailsCtrl; // → notes

  late TransactionType     _type;
  late TransactionCategory _category; // last picked spending category
  late DateTime            _date;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final t = widget.transaction;
    _noteCtrl    = TextEditingController(text: t.title);
    _amountCtrl  = TextEditingController(text: _plainAmount(t.amount));
    _detailsCtrl = TextEditingController(text: t.notes ?? '');
    _type        = t.type;
    _category    = t.isIncome ? TransactionCategory.food : t.category;
    _date        = t.dateTime;
  }

  // 1200.0 → "1200", 84.5 → "84.50"
  static String _plainAmount(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

  @override
  void dispose() {
    _noteCtrl.dispose();
    _amountCtrl.dispose();
    _detailsCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await pickTransactionDate(context, initial: _date, keepTime: _date);
    if (picked != null && mounted) setState(() => _date = picked);
  }

  Future<void> _save() async {
    if (_saving) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final amount = double.tryParse(_amountCtrl.text.trim()) ?? 0;
    if (amount <= 0) {
      AppTheme.showSnack(messenger, 'Please enter a valid amount', isError: true);
      return;
    }
    setState(() => _saving = true);

    final category = _type == TransactionType.income
        ? TransactionCategory.income
        : _category;
    final note    = _noteCtrl.text.trim();
    final details = _detailsCtrl.text.trim();

    final updated = widget.transaction.copyWith(
      title:      note.isEmpty ? Transaction.defaultTitle(_type, category) : note,
      amount:     amount,
      type:       _type,
      category:   category,
      dateTime:   _date,
      notes:      details.isEmpty ? null : details,
      clearNotes: details.isEmpty,
    );

    try {
      await widget.store.updateTransaction(updated);
    } catch (e) {
      debugPrint('Update failed: $e');
      if (mounted) setState(() => _saving = false);
      AppTheme.showSnack(messenger, 'Could not save changes', isError: true);
      return;
    }

    if (mounted) navigator.pop();
    AppTheme.showSnack(messenger, 'Transaction updated');
  }

  @override
  Widget build(BuildContext context) {
    final isIncome = _type == TransactionType.income;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
            AppTheme.pageMargin, 0, AppTheme.pageMargin, AppTheme.gutterXl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(child: Text('Edit ${_type.label}', style: AppTheme.headlineMd)),
                DateChip(date: _date, onTap: _pickDate),
              ],
            ),
            const SizedBox(height: AppTheme.gutterLg),
            TypeSelector(value: _type, onChanged: (t) => setState(() => _type = t)),
            const SizedBox(height: AppTheme.gutterLg),

            LabeledField(
              label: 'Amount',
              child: AppTextField(
                controller: _amountCtrl,
                hint: '0.00',
                icon: Icons.currency_rupee,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [amountInputFormatter],
              ),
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
              label: 'Note',
              child: AppTextField(
                controller: _noteCtrl,
                hint: isIncome ? 'e.g. Salary, Freelance' : 'e.g. Lunch, Metro card',
                maxLength: 40,
              ),
            ),
            const SizedBox(height: AppTheme.gutterLg),

            LabeledField(
              label: 'Details (optional)',
              child: AppTextField(
                controller: _detailsCtrl,
                hint: 'Anything else to remember',
                maxLength: 120,
              ),
            ),
            const SizedBox(height: AppTheme.gutterXl),

            PillButton(
              label: 'Save Changes',
              expand: true,
              loading: _saving,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}
