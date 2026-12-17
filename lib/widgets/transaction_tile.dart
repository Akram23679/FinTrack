// ─────────────────────────────────────────────────────────────────────────────
// transaction_tile.dart
// Ledger rows. Tap → edit sheet, swipe left → delete.
// LedgerCard groups rows inside one outlined card with dividers.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../models/transaction.dart';
import '../store/app_store.dart';
import '../theme/app_theme.dart';
import 'edit_transaction_sheet.dart';
import 'ui.dart';

// ── LedgerCard ────────────────────────────────────────────────────────────────
class LedgerCard extends StatelessWidget {
  final List<Transaction> transactions;
  final AppStore store;

  const LedgerCard({super.key, required this.transactions, required this.store});

  @override
  Widget build(BuildContext context) {
    return OutlinedCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < transactions.length; i++) ...[
            if (i > 0) const Divider(indent: 64),
            TransactionTile(
              key: ValueKey(transactions[i].id),
              transaction: transactions[i],
              store: store,
            ),
          ],
        ],
      ),
    );
  }
}

// ── TransactionTile ───────────────────────────────────────────────────────────
class TransactionTile extends StatelessWidget {
  final Transaction transaction;
  final AppStore    store;

  const TransactionTile({
    super.key,
    required this.transaction,
    required this.store,
  });

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey('dismiss-${transaction.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        color: AppTheme.errorContainer,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: AppTheme.gutterXl),
        child: const Icon(Icons.delete_outline,
            color: AppTheme.onErrorContainer, semanticLabel: 'Delete'),
      ),
      confirmDismiss: (_) => _confirmDelete(context),
      onDismissed: (_) => store.deleteTransaction(transaction.id),
      child: Material(
        color: AppTheme.surfaceLowest,
        child: InkWell(
          onTap: () => showEditTransactionSheet(
            context: context,
            transaction: transaction,
            store: store,
          ),
          child: _LedgerRow(transaction: transaction),
        ),
      ),
    );
  }

  Future<bool> _confirmDelete(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusLg)),
        title: Text('Delete transaction?', style: AppTheme.headlineMd),
        content: Text(
          '"${transaction.title}" will be removed. This cannot be undone.',
          style: AppTheme.bodyMd.copyWith(color: AppTheme.onSurfaceVariant),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: AppTheme.labelLg),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Delete', style: AppTheme.labelLg.copyWith(color: AppTheme.error)),
          ),
        ],
      ),
    );
    return result ?? false;
  }
}

// ── _LedgerRow ────────────────────────────────────────────────────────────────
class _LedgerRow extends StatelessWidget {
  final Transaction transaction;
  const _LedgerRow({required this.transaction});

  @override
  Widget build(BuildContext context) {
    final t = transaction;
    final time = DateFormat('h:mm a').format(t.dateTime);
    final subtitle = t.subtitle == t.title ? time : '${t.subtitle} · $time';

    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.gutterLg, vertical: AppTheme.gutterMd),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppTheme.typeContainer(t.type),
              shape: BoxShape.circle,
            ),
            child: Icon(t.category.icon, size: 18, color: AppTheme.typeColor(t.type)),
          ),
          const SizedBox(width: AppTheme.gutterMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.titleMd.copyWith(color: AppTheme.onSurface)),
                Text(subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.labelMd),
                if (t.notes != null)
                  Text(t.notes!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.labelMd.copyWith(fontStyle: FontStyle.italic)),
              ],
            ),
          ),
          const SizedBox(width: AppTheme.gutterSm),
          Text(
            t.signedAmount,
            style: AppTheme.titleMd.copyWith(
              color: t.isIncome ? AppTheme.success : AppTheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
