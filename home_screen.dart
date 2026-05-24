// ─────────────────────────────────────────────────────────────────────────────
// home_screen.dart
// First screen users see — shows balance, budget and recent transactions
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../store/app_store.dart';
import '../theme/app_theme.dart';
import '../widgets/transaction_tile.dart';

// ── HomeScreen ────────────────────────────────────────────────────────────────
class HomeScreen extends StatelessWidget {
  final AppStore   store;
  final VoidCallback onAddTap; // called when FAB or empty state button tapped

  const HomeScreen({
    super.key,
    required this.store,
    required this.onAddTap,
  });

  @override
  Widget build(BuildContext context) {

    // ListenableBuilder rebuilds this screen
    // whenever store.notifyListeners() is called
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {

        // Show spinner while loading from Hive
        if (store.isLoading) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // Get 5 most recent transactions for the list
        final recent = store.all.take(5).toList();

        return Scaffold(
          backgroundColor: AppTheme.background,
          appBar: _buildAppBar(),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical:   12,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                // ── Balance Card ─────────────────────────────────────────
                _BalanceCard(store: store),
                const SizedBox(height: 16),

                // ── Budget Alert Banner ──────────────────────────────────
                // Shows RED banner if over budget
                if (store.isOverBudget)
                  _AlertBanner(
                    icon:    Icons.warning_amber_rounded,
                    color:   AppTheme.expenseRed,
                    bgColor: AppTheme.expenseRedLight,
                    message: '🚨 Over budget by ₹${(store.spentThisMonth - store.monthlyBudget).toStringAsFixed(2)}',
                  ),

                // Shows ORANGE banner if 80%+ budget used
                if (!store.isOverBudget && store.budgetUsedPercent >= 0.8)
                  _AlertBanner(
                    icon:    Icons.info_outline_rounded,
                    color:   Colors.orange.shade700,
                    bgColor: Colors.orange.shade50,
                    message: '⚠️ ${(store.budgetUsedPercent * 100).toInt()}% of budget used this month',
                  ),

                // ── Budget Card ──────────────────────────────────────────
                _BudgetCard(store: store),
                const SizedBox(height: 24),

                // ── Recent Transactions Header ───────────────────────────
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Recent Transactions',
                      style: GoogleFonts.dmSans(
                        fontSize:   18,
                        fontWeight: FontWeight.w700,
                        color:      AppTheme.textDark,
                      ),
                    ),
                    TextButton(
                      onPressed: () {},
                      child: Text(
                        'View All',
                        style: GoogleFonts.dmSans(
                          fontSize:   13,
                          fontWeight: FontWeight.w600,
                          color:      AppTheme.accent,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // ── Recent Transactions List ─────────────────────────────
                if (recent.isEmpty)
                  // Show empty state when no transactions yet
                  _EmptyState(onAddTap: onAddTap)
                else
                  // Show last 5 transactions
                  ...recent.map((t) => TransactionTile(
                    transaction: t,
                    store:       store,
                    onDelete: () => store.deleteTransaction(t.id),
                  )),

                const SizedBox(height: 30),
              ],
            ),
          ),
        );
      },
    );
  }

  // Top app bar with FinTrack title and profile icon
  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: AppTheme.background,
      elevation:       0,
      titleSpacing:    20,
      title: Text(
        'FinTrack',
        style: GoogleFonts.dmSans(
          fontSize:   22,
          fontWeight: FontWeight.w800,
          color:      AppTheme.primary,
        ),
      ),
      actions:const [
        Padding(
          padding:  EdgeInsets.only(right: 20),
          child:  CircleAvatar(
            radius:          18,
            backgroundColor: AppTheme.divider,
            child: Icon(
              Icons.person_outline,
              color: AppTheme.primary,
              size:  22,
            ),
          ),
        ),
      ],
    );
  }
}

// ── _BalanceCard ──────────────────────────────────────────────────────────────
// Dark gradient card showing total balance + income/expense summary
class _BalanceCard extends StatelessWidget {
  final AppStore store;
  const _BalanceCard({required this.store});

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##0.00');

    return Container(
      width:   double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        // Dark navy gradient background
        gradient: const LinearGradient(
          colors: [Color(0xFF0D1B6E), Color(0xFF1E3A9F)],
          begin:  Alignment.topLeft,
          end:    Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color:      AppTheme.primary.withValues(alpha: 0.35),
            blurRadius: 24,
            offset:     const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          // Label
          Text(
            'TOTAL BALANCE',
            style: GoogleFonts.dmSans(
              fontSize:   11,
              fontWeight: FontWeight.w600,
              color:      Colors.white60,
              letterSpacing: 1.4,
            ),
          ),
          const SizedBox(height: 8),

          // Balance amount
          Text(
            '₹${fmt.format(store.totalBalance)}',
            style: GoogleFonts.dmSans(
              fontSize:   36,
              fontWeight: FontWeight.w800,
              color:      Colors.white,
            ),
          ),
          const SizedBox(height: 20),

          // Divider line
          Container(height: 1, color: Colors.white12),
          const SizedBox(height: 16),

          // Income and Expense row
          Row(
            children: [
              // Income
              Expanded(
                child: _BalanceStat(
                  label: 'Income',
                  value: '₹${fmt.format(store.totalIncome)}',
                  icon:  Icons.arrow_downward_rounded,
                  color: const Color(0xFF4CAF50),
                ),
              ),
              // Vertical divider
              Container(width: 1, height: 40, color: Colors.white12),
              // Expenses
              Expanded(
                child: _BalanceStat(
                  label: 'Expenses',
                  value: '₹${fmt.format(store.totalExpenses)}',
                  icon:  Icons.arrow_upward_rounded,
                  color: const Color(0xFFEF5350),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// Small stat inside balance card
class _BalanceStat extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color   color;
  const _BalanceStat({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          // Icon circle
          Container(
            width:  32,
            height: 32,
            decoration: BoxDecoration(
              color:  color.withValues(alpha: 0.15),
              shape:  BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.dmSans(
                  fontSize: 11,
                  color:    Colors.white60,
                ),
              ),
              Text(
                value,
                style: GoogleFonts.dmSans(
                  fontSize:   14,
                  fontWeight: FontWeight.w700,
                  color:      Colors.white,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── _BudgetCard ───────────────────────────────────────────────────────────────
// White card showing monthly budget progress bar
class _BudgetCard extends StatelessWidget {
  final AppStore store;
  const _BudgetCard({required this.store});

  @override
  Widget build(BuildContext context) {
    final pct = store.budgetUsedPercent;

    // Bar color changes based on how much is used
    final barColor = pct >= 1.0
        ? AppTheme.expenseRed   // over budget → red
        : pct >= 0.8
            ? Colors.orange     // near limit  → orange
            : AppTheme.incomeGreen; // safe     → green

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color:      Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset:     const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          // Header row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Monthly Budget',
                style: GoogleFonts.dmSans(
                  fontSize:   16,
                  fontWeight: FontWeight.w700,
                  color:      AppTheme.textDark,
                ),
              ),
              // ✅ Tap to change budget
              GestureDetector(
                onTap: () => _showBudgetDialog(context, store),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color:        AppTheme.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      Text(
                        '₹${store.monthlyBudget.toStringAsFixed(0)}',
                        style: GoogleFonts.dmSans(
                          fontSize:   14,
                          fontWeight: FontWeight.w700,
                          color:      AppTheme.primary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.edit_outlined,
                          size: 14, color: AppTheme.primary),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value:           pct,
              minHeight:       10,
              backgroundColor: AppTheme.divider,
              valueColor:      AlwaysStoppedAnimation(barColor),
            ),
          ),
          const SizedBox(height: 6),

          // Percentage label
          Text(
            '${(pct * 100).toInt()}% used',
            style: GoogleFonts.dmSans(
              fontSize: 11,
              color:    barColor,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),

          // 3 stat boxes
          Row(
            children: [
              Expanded(child: _StatBox(
                label: 'Spent',
                value: '₹${store.spentThisMonth.toStringAsFixed(2)}',
                color: AppTheme.expenseRed,
              )),
              const SizedBox(width: 10),
              Expanded(child: _StatBox(
                label: 'Left',
                value: '₹${store.budgetLeft.toStringAsFixed(2)}',
                color: store.budgetLeft >= 0
                    ? AppTheme.incomeGreen
                    : AppTheme.expenseRed,
              )),
              const SizedBox(width: 10),
              Expanded(child: _StatBox(
                label: 'Today',
                value: '₹${store.spentToday.toStringAsFixed(2)}',
                color: AppTheme.primary,
              )),
            ],
          ),
        ],
      ),
    );
  }
}

// Small stat box inside budget card
class _StatBox extends StatelessWidget {
  final String label, value;
  final Color  color;
  const _StatBox({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color:        AppTheme.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.dmSans(
              fontSize: 11,
              color:    AppTheme.textLight,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: GoogleFonts.dmSans(
              fontSize:   14,
              fontWeight: FontWeight.w700,
              color:      color,
            ),
          ),
        ],
      ),
    );
  }
}

// ── _AlertBanner ──────────────────────────────────────────────────────────────
// Colored banner shown when budget warning needed
class _AlertBanner extends StatelessWidget {
  final IconData icon;
  final Color    color;
  final Color    bgColor;
  final String   message;

  const _AlertBanner({
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin:  const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color:        bgColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: GoogleFonts.dmSans(
                fontSize:   13,
                fontWeight: FontWeight.w600,
                color:      color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── _EmptyState ───────────────────────────────────────────────────────────────
// Shown when user has no transactions yet
class _EmptyState extends StatelessWidget {
  final VoidCallback onAddTap;
  const _EmptyState({required this.onAddTap});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('💸', style: TextStyle(fontSize: 56)),
            const SizedBox(height: 16),
            Text(
              'No transactions yet',
              style: GoogleFonts.dmSans(
                fontSize:   18,
                fontWeight: FontWeight.w700,
                color:      AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Tap the + button to add your first\nincome or expense',
              textAlign: TextAlign.center,
              style: GoogleFonts.dmSans(
                fontSize: 13,
                color:    AppTheme.textLight,
                height:   1.5,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onAddTap,
              icon:  const Icon(Icons.add, size: 20),
              label: Text(
                'Add Transaction',
                style: GoogleFonts.dmSans(
                  fontSize:   15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
                foregroundColor: Colors.white,
                minimumSize:     const Size(200, 50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Budget Dialog ─────────────────────────────────────────────────────────────
// Shows a dialog to change monthly budget
// Called when user taps the budget amount
Future<void> _showBudgetDialog(
    BuildContext context, AppStore store) async {

  final ctrl = TextEditingController(
    text: store.monthlyBudget.toStringAsFixed(0),
  );

  final result = await showDialog<double>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      title: Text(
        'Change Monthly Budget',
        style: GoogleFonts.dmSans(
          fontWeight: FontWeight.w700,
          color:      AppTheme.textDark,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Set your monthly spending limit',
            style: GoogleFonts.dmSans(
              fontSize: 13,
              color:    AppTheme.textMid,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller:  ctrl,
            autofocus:   true,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
            ),
            style: GoogleFonts.dmSans(
              fontSize:   18,
              fontWeight: FontWeight.w600,
              color:      AppTheme.textDark,
            ),
            decoration: InputDecoration(
              prefixText:  '₹ ',
              prefixStyle: GoogleFonts.dmSans(
                fontSize:   18,
                fontWeight: FontWeight.w600,
                color:      AppTheme.primary,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: AppTheme.primary,
                  width: 1.5,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: AppTheme.primary,
                  width: 2,
                ),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical:   14,
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(
            'Cancel',
            style: GoogleFonts.dmSans(
              color:      AppTheme.textMid,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        ElevatedButton(
          onPressed: () {
            final val = double.tryParse(ctrl.text);
            if (val != null && val > 0) {
              Navigator.pop(ctx, val);
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primary,
            foregroundColor: Colors.white,
            minimumSize:     const Size(90, 42),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: Text(
            'Save',
            style: GoogleFonts.dmSans(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );

  // Save new budget to Hive
  if (result != null) {
    await store.setBudget(result);
  }
}