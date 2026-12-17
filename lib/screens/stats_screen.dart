// ─────────────────────────────────────────────────────────────────────────────
// stats_screen.dart
// This month by category, last 6 months, top categories, insight, PDF export
// ─────────────────────────────────────────────────────────────────────────────

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../models/transaction.dart';
import '../services/report_service.dart';
import '../store/app_store.dart';
import '../theme/app_theme.dart';
import '../widgets/ui.dart';

// Fixed color per category (validated colorblind-safe categorical palette).
// Color follows the category, never its rank, so "Food" is always blue.
const Map<TransactionCategory, Color> _categoryColors = {
  TransactionCategory.food:          Color(0xFF257DE0), // blue
  TransactionCategory.transport:     Color(0xFFF47230), // orange
  TransactionCategory.housing:       Color(0xFF00B894), // aqua
  TransactionCategory.entertainment: Color(0xFFF2A600), // yellow
  TransactionCategory.shop:          Color(0xFFEE7FAC), // magenta
  TransactionCategory.bills:         Color(0xFF008A17), // green
  TransactionCategory.electronics:   Color(0xFF6A4CE2), // violet
  TransactionCategory.other:         Color(0xFFEC4647), // red
};

Color _colorFor(TransactionCategory c) => _categoryColors[c] ?? AppTheme.outline;

class StatsScreen extends StatefulWidget {
  final AppStore store;
  const StatsScreen({super.key, required this.store});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  TransactionCategory? _touched; // highlighted donut slice

  // ── This month's spending per category, biggest first ─────────────────────
  List<_CatData> _buildCategoryData() {
    final amounts = <TransactionCategory, double>{};
    final counts  = <TransactionCategory, int>{};
    for (final t in widget.store.thisMonth.where((t) => t.isExpense)) {
      amounts[t.category] = (amounts[t.category] ?? 0) + t.amount;
      counts[t.category]  = (counts[t.category] ?? 0) + 1;
    }
    final total = amounts.values.fold(0.0, (s, v) => s + v);
    if (total <= 0) return [];

    return [
      for (final e in amounts.entries)
        _CatData(
          category:   e.key,
          amount:     e.value,
          percentage: e.value / total,
          count:      counts[e.key] ?? 0,
        ),
    ]..sort((a, b) => b.amount.compareTo(a.amount));
  }

  String _buildInsight(List<_CatData> cats) {
    final store = widget.store;
    if (cats.isEmpty) {
      return 'Add some expenses this month to see insights about your spending.';
    }
    final top    = cats.first;
    final topPct = (top.percentage * 100).round();

    if (store.isOverBudget) {
      final over = store.spentThisMonth - store.monthlyBudget;
      return 'You are over budget this month by ${formatMoney(over)}. '
          'Your biggest category is ${top.category.label} at $topPct%.';
    }
    final budgetPct = (store.budgetUsedPercent * 100).round();
    if (budgetPct >= 80) {
      return 'You have used $budgetPct% of your monthly budget. '
          '${top.category.label} is your biggest category at $topPct%.';
    }
    return '${top.category.label} is your top category at $topPct% of this month. '
        'You have ${formatMoney(store.budgetLeft)} left in your budget.';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final store = widget.store;
        final cats  = _buildCategoryData();
        // Drop a highlight whose category no longer has spending
        final touched = cats.where((c) => c.category == _touched).firstOrNull;

        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                PageHeader(title: 'Stats', store: store),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(AppTheme.pageMargin,
                        0, AppTheme.pageMargin, AppTheme.section),
                    children: [
                      _SummaryRow(store: store),
                      const SizedBox(height: AppTheme.gutterLg),

                      // ── Donut ───────────────────────────────────────
                      _ChartCard(
                        title: 'This Month by Category',
                        child: cats.isEmpty
                            ? const _EmptyChart(
                                icon: Icons.pie_chart_outline,
                                message: 'Add expenses to see the category breakdown')
                            : _Donut(
                                cats: cats,
                                touched: touched,
                                total: store.spentThisMonth,
                                onTouch: (c) {
                                  if (c != _touched) setState(() => _touched = c);
                                },
                              ),
                      ),
                      const SizedBox(height: AppTheme.gutterLg),

                      // ── Bars ────────────────────────────────────────
                      _ChartCard(
                        title: 'Last 6 Months',
                        child: store.last6MonthsSpending.every((v) => v <= 0)
                            ? const _EmptyChart(
                                icon: Icons.bar_chart,
                                message: 'No spending data for the last 6 months')
                            : _MonthBars(
                                values: store.last6MonthsSpending,
                                labels: store.last6MonthLabels,
                              ),
                      ),
                      const SizedBox(height: AppTheme.gutterLg),

                      // ── Top categories ──────────────────────────────
                      if (cats.isNotEmpty) ...[
                        _ChartCard(
                          title: 'Top Categories',
                          child: Column(
                            children: [
                              for (final c in cats.take(5)) _CategoryRow(data: c),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppTheme.gutterLg),
                      ],

                      _InsightCard(message: _buildInsight(cats)),
                      const SizedBox(height: AppTheme.gutterLg),
                      _ExportButton(store: store),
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

// ── _CatData ──────────────────────────────────────────────────────────────────
class _CatData {
  final TransactionCategory category;
  final double amount;
  final double percentage; // 0.0 – 1.0
  final int    count;

  const _CatData({
    required this.category,
    required this.amount,
    required this.percentage,
    required this.count,
  });

  Color get color => _colorFor(category);
}

// ── _SummaryRow ───────────────────────────────────────────────────────────────
class _SummaryRow extends StatelessWidget {
  final AppStore store;
  const _SummaryRow({required this.store});

  @override
  Widget build(BuildContext context) {
    Widget stat(String label, double value, Color color) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AppTheme.labelSm),
            const SizedBox(height: AppTheme.gutterXs),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(formatMoney(value),
                  style: AppTheme.headlineMd.copyWith(color: color)),
            ),
          ],
        );

    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppTheme.gutterMd),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: AppTheme.borderSubtle)),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(child: stat('Spent this month', store.spentThisMonth, AppTheme.error)),
            VerticalDivider(width: AppTheme.gutterLg * 2, color: AppTheme.borderSubtle),
            Expanded(child: stat('Income this month', store.incomeThisMonth, AppTheme.success)),
          ],
        ),
      ),
    );
  }
}

// ── _ChartCard ────────────────────────────────────────────────────────────────
class _ChartCard extends StatelessWidget {
  final String title;
  final Widget child;
  const _ChartCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return OutlinedCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTheme.titleMd),
          const SizedBox(height: AppTheme.gutterMd),
          child,
        ],
      ),
    );
  }
}

class _EmptyChart extends StatelessWidget {
  final IconData icon;
  final String   message;
  const _EmptyChart({required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppTheme.gutterLg),
      child: Center(
        child: Column(
          children: [
            Icon(icon, size: 24, color: AppTheme.onSurfaceVariant),
            const SizedBox(height: AppTheme.gutterSm),
            Text(message,
                textAlign: TextAlign.center,
                style: AppTheme.bodyMd.copyWith(color: AppTheme.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}

// ── _Donut ────────────────────────────────────────────────────────────────────
class _Donut extends StatelessWidget {
  final List<_CatData> cats;
  final _CatData?      touched;
  final double         total;
  final ValueChanged<TransactionCategory?> onTouch;

  const _Donut({
    required this.cats,
    required this.touched,
    required this.total,
    required this.onTouch,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 200,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  sectionsSpace: 2, // surface gap between slices
                  centerSpaceRadius: 64,
                  startDegreeOffset: -90,
                  pieTouchData: PieTouchData(
                    touchCallback: (event, response) {
                      final i = response?.touchedSection?.touchedSectionIndex ?? -1;
                      if (!event.isInterestedForInteractions || i < 0 || i >= cats.length) {
                        onTouch(null);
                      } else {
                        onTouch(cats[i].category);
                      }
                    },
                  ),
                  sections: [
                    for (final c in cats)
                      PieChartSectionData(
                        value: c.amount,
                        color: c.color,
                        radius: c.category == touched?.category ? 30 : 24,
                        showTitle: false,
                      ),
                  ],
                ),
              ),
              // Center label — text stays in text colors, never the slice color
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(touched?.category.shortLabel ?? 'Total', style: AppTheme.labelSm),
                  Text(formatMoney(touched?.amount ?? total, whole: true),
                      style: AppTheme.headlineMd),
                  if (touched != null)
                    Text('${(touched!.percentage * 100).round()}%',
                        style: AppTheme.monoSm),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTheme.gutterLg),
        // Legend: identity is never color alone
        Wrap(
          spacing: AppTheme.gutterLg,
          runSpacing: AppTheme.gutterSm,
          children: [
            for (final c in cats)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8, height: 8,
                    decoration: BoxDecoration(color: c.color, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 6),
                  Text('${c.category.shortLabel} ${(c.percentage * 100).round()}%',
                      style: AppTheme.labelMd),
                ],
              ),
          ],
        ),
      ],
    );
  }
}

// ── _MonthBars ────────────────────────────────────────────────────────────────
class _MonthBars extends StatelessWidget {
  final List<double> values;
  final List<String> labels;
  const _MonthBars({required this.values, required this.labels});

  @override
  Widget build(BuildContext context) {
    final maxValue = values.fold(0.0, (m, v) => v > m ? v : m);
    return SizedBox(
      height: 170,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: maxValue * 1.2,
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => AppTheme.inverseSurface,
              getTooltipItem: (group, groupIndex, rod, rodIndex) => BarTooltipItem(
                '${labels[group.x]}\n${formatMoney(rod.toY, whole: true)}',
                AppTheme.labelMd.copyWith(color: Colors.white),
              ),
            ),
          ),
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 24,
                getTitlesWidget: (value, meta) {
                  final i = value.toInt();
                  if (i < 0 || i >= labels.length) return const SizedBox.shrink();
                  final isCurrent = i == labels.length - 1;
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      labels[i],
                      style: AppTheme.labelSm.copyWith(
                        color: isCurrent ? AppTheme.primary : AppTheme.onSurfaceVariant,
                        fontWeight: isCurrent ? FontWeight.w600 : FontWeight.w500,
                      ),
                    ),
                  );
                },
              ),
            ),
            leftTitles:  const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles:   const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          borderData: FlBorderData(show: false),
          gridData: FlGridData(
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) =>
                const FlLine(color: AppTheme.surfaceContainer, strokeWidth: 1),
          ),
          barGroups: [
            for (var i = 0; i < values.length; i++)
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: values[i],
                    width: 20,
                    color: i == values.length - 1
                        ? AppTheme.primary
                        : AppTheme.outlineVariant,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

// ── _CategoryRow ──────────────────────────────────────────────────────────────
class _CategoryRow extends StatelessWidget {
  final _CatData data;
  const _CategoryRow({required this.data});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppTheme.gutterSm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(data.category.icon, size: 18, color: AppTheme.onSurfaceVariant),
              const SizedBox(width: AppTheme.gutterSm),
              Expanded(
                child: Text(data.category.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.bodyMd),
              ),
              Text(formatMoney(data.amount),
                  style: AppTheme.titleMd.copyWith(color: AppTheme.onSurface)),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: data.percentage,
              minHeight: 4,
              backgroundColor: AppTheme.surfaceContainer,
              valueColor: AlwaysStoppedAnimation(data.color),
            ),
          ),
          const SizedBox(height: AppTheme.gutterXs),
          Text(
            '${data.count} ${data.count == 1 ? 'entry' : 'entries'} · '
            '${(data.percentage * 100).round()}% of this month',
            style: AppTheme.labelSm,
          ),
        ],
      ),
    );
  }
}

// ── _InsightCard ──────────────────────────────────────────────────────────────
class _InsightCard extends StatelessWidget {
  final String message;
  const _InsightCard({required this.message});

  @override
  Widget build(BuildContext context) {
    const fg = AppTheme.onSecondaryContainer;
    return Container(
      padding: const EdgeInsets.all(AppTheme.gutterLg),
      decoration: BoxDecoration(
        color: AppTheme.secondaryContainer,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(Icons.lightbulb_outline, size: 20, color: fg),
          ),
          const SizedBox(width: AppTheme.gutterMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Smart Insight', style: AppTheme.titleMd.copyWith(color: fg)),
                const SizedBox(height: AppTheme.gutterXs),
                Text(message, style: AppTheme.bodyMd.copyWith(color: fg)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── _ExportButton ─────────────────────────────────────────────────────────────
class _ExportButton extends StatefulWidget {
  final AppStore store;
  const _ExportButton({required this.store});

  @override
  State<_ExportButton> createState() => _ExportButtonState();
}

class _ExportButtonState extends State<_ExportButton> {
  bool _loading = false;

  Future<void> _export() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _loading = true);
    try {
      final now  = DateTime.now();
      final path = await ReportService.generateMonthlyReport(
        store: widget.store, year: now.year, month: now.month);
      if (path == null) {
        AppTheme.showSnack(messenger, 'Could not create the report. Please try again.',
            isError: true);
        return;
      }
      final opened = await ReportService.openReport(path);
      AppTheme.showSnack(messenger,
          opened ? 'Report saved' : 'Report saved (no PDF viewer found to open it)');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PillButton(
      label: _loading ? 'Generating…' : 'Export Monthly Report (PDF)',
      icon: Icons.picture_as_pdf_outlined,
      outlined: true,
      expand: true,
      loading: _loading,
      onPressed: _export,
    );
  }
}
