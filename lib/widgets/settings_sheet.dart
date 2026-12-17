// ─────────────────────────────────────────────────────────────────────────────
// settings_sheet.dart
// Opened from the account button: monthly budget and "delete all data".
// Also holds the budget dialog used by the Overview budget card.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:material_ui/material_ui.dart';

import '../models/transaction.dart';
import '../store/app_store.dart';
import '../theme/app_theme.dart';
import 'form_widgets.dart';
import 'ui.dart';

Future<void> showSettingsSheet(BuildContext context, AppStore store) {
  return showModalBottomSheet(
    context: context,
    useSafeArea: true,
    showDragHandle: true,
    builder: (sheetContext) => ListenableBuilder(
      listenable: store,
      builder: (context, _) => Padding(
        padding: const EdgeInsets.fromLTRB(
            AppTheme.pageMargin, 0, AppTheme.pageMargin, AppTheme.gutterXl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Settings', style: AppTheme.headlineMd),
            const SizedBox(height: AppTheme.gutterLg),
            OutlinedCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.savings_outlined, color: AppTheme.primary),
                    title: Text('Monthly budget', style: AppTheme.titleMd),
                    trailing: Text(formatMoney(store.monthlyBudget, whole: true),
                        style: AppTheme.labelMd.copyWith(color: AppTheme.primary)),
                    onTap: () => showBudgetDialog(context, store),
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.delete_forever_outlined,
                        color: AppTheme.error),
                    title: Text('Delete all data',
                        style: AppTheme.titleMd.copyWith(color: AppTheme.error)),
                    subtitle: Text('${store.all.length} transactions',
                        style: AppTheme.labelMd),
                    enabled: store.all.isNotEmpty,
                    onTap: () => _confirmClearAll(context, store),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppTheme.gutterLg),
            Text('All data is stored only on this phone.', style: AppTheme.labelSm),
          ],
        ),
      ),
    ),
  );
}

Future<void> _confirmClearAll(BuildContext context, AppStore store) async {
  final messenger = ScaffoldMessenger.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('Delete all data?', style: AppTheme.headlineMd),
      content: Text(
        'All ${store.all.length} transactions will be permanently deleted. '
        'This cannot be undone.',
        style: AppTheme.bodyMd.copyWith(color: AppTheme.onSurfaceVariant),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text('Cancel', style: AppTheme.labelLg),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text('Delete all',
              style: AppTheme.labelLg.copyWith(color: AppTheme.error)),
        ),
      ],
    ),
  );
  if (ok != true) return;
  await store.clearAll();
  AppTheme.showSnack(messenger, 'All transactions deleted');
}

// ── Budget dialog ─────────────────────────────────────────────────────────────
Future<void> showBudgetDialog(BuildContext context, AppStore store) async {
  final result = await showDialog<double>(
    context: context,
    builder: (_) => _BudgetDialog(initial: store.monthlyBudget),
  );
  if (result != null) await store.setBudget(result);
}

// Stateful so its TextEditingController is disposed properly
class _BudgetDialog extends StatefulWidget {
  final double initial;
  const _BudgetDialog({required this.initial});

  @override
  State<_BudgetDialog> createState() => _BudgetDialogState();
}

class _BudgetDialogState extends State<_BudgetDialog> {
  late final TextEditingController _ctrl =
      TextEditingController(text: widget.initial.toStringAsFixed(0));
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _submit() {
    final value = double.tryParse(_ctrl.text.trim());
    if (value == null || value <= 0) {
      setState(() => _error = 'Enter an amount greater than 0');
      return;
    }
    Navigator.pop(context, value);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Monthly budget', style: AppTheme.headlineMd),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Your spending limit for each month',
              style: AppTheme.bodyMd.copyWith(color: AppTheme.onSurfaceVariant)),
          const SizedBox(height: AppTheme.gutterLg),
          TextField(
            controller: _ctrl,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [amountInputFormatter],
            onSubmitted: (_) => _submit(),
            style: AppTheme.headlineMd,
            cursorColor: AppTheme.primary,
            decoration: InputDecoration(
              prefixText: '₹ ',
              prefixStyle: AppTheme.headlineMd,
              errorText: _error,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                borderSide: const BorderSide(color: AppTheme.primary, width: 1.5),
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Cancel', style: AppTheme.labelLg),
        ),
        PillButton(label: 'Save', onPressed: _submit),
      ],
    );
  }
}
