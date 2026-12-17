// ─────────────────────────────────────────────────────────────────────────────
// home_screen.dart
// Overview — balance, monthly budget and recent activity
// ─────────────────────────────────────────────────────────────────────────────

import 'package:material_ui/material_ui.dart';

import '../models/transaction.dart';
import '../store/app_store.dart';
import '../theme/app_theme.dart';
import '../widgets/settings_sheet.dart';
import '../widgets/transaction_tile.dart';
import '../widgets/ui.dart';
import 'add_screen.dart';

class HomeScreen extends StatelessWidget {
  static const _recentCount = 5;

  final AppStore     store;
  final VoidCallback onViewAll; // → History tab

  const HomeScreen({super.key, required this.store, required this.onViewAll});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final all    = store.all;
        final recent = all.take(_recentCount).toList();

        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                PageHeader(title: 'FinTrack', store: store, brand: true),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(AppTheme.pageMargin,
                        AppTheme.gutterSm, AppTheme.pageMargin, AppTheme.section),
                    children: [
                      _BalanceSection(store: store),
                      const SizedBox(height: AppTheme.section),
                      _BudgetCard(store: store),
                      const SizedBox(height: AppTheme.section),

                      // ── Recent Activity ─────────────────────────────────
                      Row(
                        children: [
                          Expanded(child: Text('Recent Activity', style: AppTheme.titleLg)),
                          Text('${all.length} ${all.length == 1 ? 'entry' : 'entries'}',
                              style: AppTheme.monoSm),
                        ],
                      ),
                      const SizedBox(height: AppTheme.gutterLg),
                      if (recent.isEmpty)
                        DashedEmptyState(
                          title: 'Nothing logged yet',
                          body: 'Record your first expense or income to start tracking.',
                          actionLabel: 'Log Transaction',
                          onAction: () => openAddScreen(context, store),
                        )
                      else ...[
                        LedgerCard(transactions: recent, store: store),
                        if (all.length > _recentCount)
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: onViewAll,
                              iconAlignment: IconAlignment.end,
                              icon: const Icon(Icons.arrow_forward, size: 16,
                                  color: AppTheme.primary),
                              label: Text('View all', style: AppTheme.labelLg),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ── _BalanceSection ───────────────────────────────────────────────────────────
// Open editorial section, no box — just a bottom rule
class _BalanceSection extends StatelessWidget {
  final AppStore store;
  const _BalanceSection({required this.store});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(bottom: AppTheme.gutterXl),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: AppTheme.borderSubtle)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionLabel('Total balance'),
          const SizedBox(height: AppTheme.gutterXs),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(formatMoney(store.totalBalance), style: AppTheme.displayMobile),
          ),
          const SizedBox(height: AppTheme.gutterLg),
          Row(
            children: [
              Expanded(
                child: _DotStat(
                  color: AppTheme.success,
                  label: 'Income',
                  value: formatMoney(store.totalIncome),
                ),
              ),
              const SizedBox(width: AppTheme.gutterLg),
              Expanded(
                child: _DotStat(
                  color: AppTheme.error,
                  label: 'Expenses',
                  value: formatMoney(store.totalExpenses),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DotStat extends StatelessWidget {
  final Color  color;
  final String label, value;
  const _DotStat({required this.color, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 8, height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: AppTheme.gutterSm),
        Text(label, style: AppTheme.labelMd),
        const SizedBox(width: AppTheme.gutterSm),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: AppTheme.titleMd),
          ),
        ),
      ],
    );
  }
}

// ── _BudgetCard ───────────────────────────────────────────────────────────────
class _BudgetCard extends StatelessWidget {
  final AppStore store;
  const _BudgetCard({required this.store});

  @override
  Widget build(BuildContext context) {
    final pct  = store.budgetUsedPercent;
    final over = store.isOverBudget;
    final left = store.budgetLeft;

    return OutlinedCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('Monthly Budget', style: AppTheme.titleMd)),
              InkWell(
                borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                onTap: () => showBudgetDialog(context, store),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.gutterXs, vertical: 2),
                  child: Row(
                    children: [
                      Text(formatMoney(store.monthlyBudget, whole: true),
                          style: AppTheme.labelMd.copyWith(color: AppTheme.primary)),
                      const SizedBox(width: AppTheme.gutterXs),
                      const Icon(Icons.edit_outlined, size: 14,
                          color: AppTheme.primary, semanticLabel: 'Edit budget'),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.gutterMd),
          Semantics(
            label: 'Monthly budget progress',
            value: '${(pct * 100).round()}%',
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: pct,
                minHeight: 6,
                backgroundColor: AppTheme.surfaceContainer,
                valueColor: AlwaysStoppedAnimation(over ? AppTheme.error : AppTheme.primary),
              ),
            ),
          ),
          const SizedBox(height: AppTheme.gutterMd),
          Row(
            children: [
              Expanded(
                child: Text('${formatMoney(store.spentThisMonth)} spent',
                    style: AppTheme.labelMd),
              ),
              Text(
                over ? '${formatMoney(-left)} over' : '${formatMoney(left)} left',
                style: AppTheme.labelMd.copyWith(
                    color: over ? AppTheme.error : AppTheme.success),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
