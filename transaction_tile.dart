// ─────────────────────────────────────────────────────────────────────────────
// transaction_tile.dart
// Reusable widget that displays a single transaction row
// Used in: HomeScreen (recent list) and HistoryScreen (full list)
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../models/transaction.dart';
import '../store/app_store.dart';
import '../theme/app_theme.dart';
import 'edit_transaction_sheet.dart';

// ── TransactionTile ───────────────────────────────────────────────────────────
class TransactionTile extends StatelessWidget {
  final Transaction  transaction;
  final VoidCallback onDelete; // called when user confirms delete
  final AppStore     store;    // needed to save edits

  const TransactionTile({
    super.key,
    required this.transaction,
    required this.onDelete,
    required this.store,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => showEditTransactionSheet(
        context:     context,
        transaction: transaction,
        store:       store,
      ),
      child: Dismissible(
      // Unique key for each tile — required by Dismissible
      key: Key(transaction.id),

      // Only allow swipe from right to left
      direction: DismissDirection.endToStart,

      // ✅ background required when secondaryBackground is set
      // Empty container for left-to-right swipe (disabled)
      background: Container(
        color: Colors.transparent,
      ),

      // Red delete background — shown when swiping RIGHT to LEFT
      secondaryBackground: Container(
        alignment:    Alignment.centerRight,
        padding:      const EdgeInsets.only(right: 20),
        margin:       const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color:        AppTheme.expenseRed,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.delete_outline_rounded,
                color: Colors.white, size: 26),
            SizedBox(height: 4),
            Text(
              'Delete',
              style: TextStyle(
                color:      Colors.white,
                fontSize:   11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),

      // Show confirm dialog before deleting
      confirmDismiss: (_) async {
        return await _showDeleteConfirm(context);
      },

      // Called after confirmed — delete from store
      onDismissed: (_) => onDelete(),

      // The actual tile
      child: _TileContent(transaction: transaction),
      ),   // close Dismissible
    );     // close GestureDetector return
  }

  // ── Delete Confirmation Dialog ─────────────────────────────────────────────
  Future<bool?> _showDeleteConfirm(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Text(
          'Delete Transaction',
          style: GoogleFonts.dmSans(
            fontWeight: FontWeight.w700,
            color:      AppTheme.textDark,
          ),
        ),
        content: Text(
          'Are you sure you want to delete "${transaction.title}"?\nThis cannot be undone.',
          style: GoogleFonts.dmSans(
            fontSize: 14,
            color:    AppTheme.textMid,
            height:   1.5,
          ),
        ),
        actions: [
          // Cancel button
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Cancel',
              style: GoogleFonts.dmSans(
                color:      AppTheme.textMid,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          // Delete button
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.expenseRed,
              foregroundColor: Colors.white,
              minimumSize:     const Size(80, 38),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              'Delete',
              style: GoogleFonts.dmSans(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

// ── _TileContent ──────────────────────────────────────────────────────────────
// The visual content of the transaction tile
class _TileContent extends StatelessWidget {
  final Transaction transaction;
  const _TileContent({required this.transaction});

  Color get _barColor =>
      transaction.isIncome ? AppTheme.incomeGreen : AppTheme.expenseRed;

  Color get _iconBg {
    if (transaction.isIncome) return AppTheme.incomeGreenLight;
    if (transaction.type == TransactionType.subscription) {
      return const Color(0xFFFFF3E0);
    }
    return AppTheme.expenseRedLight;
  }

  Color get _amountColor =>
      transaction.isIncome ? AppTheme.incomeGreen : AppTheme.expenseRed;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color:      Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset:     const Offset(0, 3),
          ),
        ],
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [

            // ── Left Color Bar ────────────────────────────────────
            // Thin colored strip on far left
            Container(
              width: 5,
              decoration: BoxDecoration(
                color: _barColor,
                borderRadius: const BorderRadius.only(
                  topLeft:    Radius.circular(16),
                  bottomLeft: Radius.circular(16),
                ),
              ),
            ),

            // ── Category Icon ─────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical:   14,
              ),
              child: Container(
                width:  46,
                height: 46,
                decoration: BoxDecoration(
                  color:        _iconBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    Transaction.categoryIcon(transaction.category),
                    style: const TextStyle(fontSize: 20),
                  ),
                ),
              ),
            ),

            // ── Title and Subtitle ────────────────────────────────
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment:  MainAxisAlignment.center,
                  children: [
                    // Transaction title
                    Text(
                      transaction.title,
                      style: GoogleFonts.dmSans(
                        fontSize:   15,
                        fontWeight: FontWeight.w600,
                        color:      AppTheme.textDark,
                      ),
                      maxLines:  1,
                      overflow:  TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    // Category subtitle
                    Text(
                      transaction.subtitle,
                      style: GoogleFonts.dmSans(
                        fontSize: 12,
                        color:    AppTheme.textMid,
                      ),
                    ),
                    // Optional notes
                    if (transaction.notes != null &&
                        transaction.notes!.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        transaction.notes!,
                        style: GoogleFonts.dmSans(
                          fontSize:  11,
                          color:     AppTheme.textLight,
                          fontStyle: FontStyle.italic,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
            ),

            // ── Amount and Time ───────────────────────────────────
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Column(
                mainAxisAlignment:  MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  // Amount with + or - sign
                  Text(
                    '${transaction.isIncome ? '+' : '-'}₹${transaction.amount.toStringAsFixed(2)}',
                    style: GoogleFonts.dmSans(
                      fontSize:   15,
                      fontWeight: FontWeight.w700,
                      color:      _amountColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  // Time — e.g. "09:45 AM"
                  Text(
                    DateFormat('hh:mm a').format(transaction.dateTime),
                    style: GoogleFonts.dmSans(
                      fontSize: 11,
                      color:    AppTheme.textLight,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}