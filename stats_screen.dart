// ─────────────────────────────────────────────────────────────────────────────
// stats_screen.dart
// Shows spending charts, category breakdown and smart insights
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fl_chart/fl_chart.dart';

import '../models/transaction.dart';
import '../services/report_service.dart';
import '../store/app_store.dart';
import '../theme/app_theme.dart';

// ── StatsScreen ───────────────────────────────────────────────────────────────
class StatsScreen extends StatefulWidget {
  final AppStore store;
  const StatsScreen({super.key, required this.store});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {

  // Which donut section is tapped (-1 = none)
  int _touchedIndex = -1;

  // Chart colors for each category
  static const _colors = [
    Color(0xFF0D1B6E), // primary navy
    Color(0xFF3D5AFE), // accent blue
    Color(0xFF26C6DA), // cyan
    Color(0xFF66BB6A), // green
    Color(0xFFFFCA28), // yellow
    Color(0xFFEF5350), // red
    Color(0xFFAB47BC), // purple
    Color(0xFF90A4AE), // grey
  ];

  // ── Build category stats from store data ──────────────────────────────────
  List<_CatData> _buildCategoryData() {
    final spending = widget.store.spendingByCategory;
    if (spending.isEmpty) return [];

    final total = spending.values.fold(0.0, (s, v) => s + v);

    // Sort by amount descending
    final sorted = spending.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return sorted.asMap().entries.map((e) {
      final index  = e.key;
      final cat    = e.value.key;
      final amount = e.value.value;
      final count  = widget.store.all
          .where((t) => t.category == cat && t.isExpense)
          .length;

      return _CatData(
        label:      Transaction.categoryName(cat),
        emoji:      Transaction.categoryIcon(cat),
        amount:     amount,
        percentage: total > 0 ? amount / total : 0,
        color:      _colors[index % _colors.length],
        count:      count,
      );
    }).toList();
  }

  // ── Generate smart insight text ───────────────────────────────────────────
  String _buildInsight(List<_CatData> cats) {
    if (cats.isEmpty) {
      return 'Add some transactions to see insights about your spending habits.';
    }

    final top     = cats.first;
    final pct     = (top.percentage * 100).toInt();
    final overBudget = widget.store.isOverBudget;
    final budgetPct  = (widget.store.budgetUsedPercent * 100).toInt();

    if (overBudget) {
      return '🚨 You are over budget this month by ₹${(widget.store.spentThisMonth - widget.store.monthlyBudget).toStringAsFixed(2)}. Consider reducing ${top.label} spending.';
    }
    if (budgetPct >= 80) {
      return '⚠️ You have used $budgetPct% of your monthly budget. Your biggest expense is ${top.label} at $pct% of total spending.';
    }
    return '✅ Your top spending category is ${top.label} at $pct% of total. You have ₹${widget.store.budgetLeft.toStringAsFixed(2)} left in your budget.';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final cats       = _buildCategoryData();
        final barData    = widget.store.last6MonthsSpending;
        final barLabels  = widget.store.last6MonthLabels;
        final maxBar     = barData.isEmpty ? 100.0
            : barData.reduce((a, b) => a > b ? a : b) * 1.3;
        final insight    = _buildInsight(cats);

        return Scaffold(
          backgroundColor: AppTheme.background,
          appBar: AppBar(
            backgroundColor: AppTheme.background,
            elevation:       0,
            titleSpacing:    20,
            title: Text(
              'Statistics',
              style: GoogleFonts.dmSans(
                fontSize:   22,
                fontWeight: FontWeight.w800,
                color:      AppTheme.primary,
              ),
            ),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical:   12,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                // ── Summary Row ──────────────────────────────────────
                Row(
                  children: [
                    Expanded(child: _SummaryBox(
                      label: 'This Month',
                      value: '₹${widget.store.spentThisMonth.toStringAsFixed(2)}',
                      color: AppTheme.expenseRed,
                      icon:  Icons.arrow_upward_rounded,
                    )),
                    const SizedBox(width: 12),
                    Expanded(child: _SummaryBox(
                      label: 'Income',
                      value: '₹${widget.store.incomeThisMonth.toStringAsFixed(2)}',
                      color: AppTheme.incomeGreen,
                      icon:  Icons.arrow_downward_rounded,
                    )),
                  ],
                ),
                const SizedBox(height: 20),

                // ── Donut Chart Card ─────────────────────────────────
                _ChartCard(
                  title: 'Spending by Category',
                  child: cats.isEmpty
                      ? const _EmptyChart(
                          message: 'Add expenses to see category breakdown',
                        )
                      : Column(
                          children: [
                            // Donut chart
                            SizedBox(
                              height: 220,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  PieChart(
                                    PieChartData(
                                      pieTouchData: PieTouchData(
                                        touchCallback: (event, response) {
                                          setState(() {
                                            if (!event.isInterestedForInteractions ||
                                                response?.touchedSection == null) {
                                              _touchedIndex = -1;
                                              return;
                                            }
                                            _touchedIndex = response!
                                                .touchedSection!
                                                .touchedSectionIndex;
                                          });
                                        },
                                      ),
                                      sectionsSpace:    3,
                                      centerSpaceRadius: 65,
                                      sections: cats.asMap().entries.map((e) {
                                        final touched = e.key == _touchedIndex;
                                        return PieChartSectionData(
                                          value:     e.value.percentage * 100,
                                          color:     e.value.color,
                                          radius:    touched ? 58 : 48,
                                          showTitle: false,
                                        );
                                      }).toList(),
                                    ),
                                  ),
                                  // Center label
                                  Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        _touchedIndex >= 0 &&
                                            _touchedIndex < cats.length
                                            ? cats[_touchedIndex].emoji
                                            : '💰',
                                        style: const TextStyle(fontSize: 28),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        _touchedIndex >= 0 &&
                                            _touchedIndex < cats.length
                                            ? '${(cats[_touchedIndex].percentage * 100).toInt()}%'
                                            : 'Total',
                                        style: GoogleFonts.dmSans(
                                          fontSize:   16,
                                          fontWeight: FontWeight.w700,
                                          color:      AppTheme.primary,
                                        ),
                                      ),
                                      if (_touchedIndex >= 0 &&
                                          _touchedIndex < cats.length)
                                        Text(
                                          '₹${cats[_touchedIndex].amount.toStringAsFixed(2)}',
                                          style: GoogleFonts.dmSans(
                                            fontSize: 12,
                                            color:    AppTheme.textMid,
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Legend dots
                            Wrap(
                              spacing:    14,
                              runSpacing: 8,
                              children:   cats.map((c) => Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width:  10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      color: c.color,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    '${c.label} (${(c.percentage * 100).toInt()}%)',
                                    style: GoogleFonts.dmSans(
                                      fontSize: 12,
                                      color:    AppTheme.textMid,
                                    ),
                                  ),
                                ],
                              )).toList(),
                            ),
                          ],
                        ),
                ),
                const SizedBox(height: 16),

                // ── Bar Chart Card ────────────────────────────────────
                _ChartCard(
                  title: 'Last 6 Months',
                  child: barData.every((v) => v == 0)
                      ? const _EmptyChart(
                          message: 'No spending data for last 6 months',
                        )
                      : SizedBox(
                          height: 180,
                          child: BarChart(
                            BarChartData(
                              alignment:   BarChartAlignment.spaceAround,
                              maxY:        maxBar <= 0 ? 100 : maxBar,
                              barTouchData: BarTouchData(
                                touchTooltipData: BarTouchTooltipData(
                                  getTooltipItem: (group, gi, rod, ri) =>
                                      BarTooltipItem(
                                        '₹${rod.toY.toStringAsFixed(0)}',
                                        GoogleFonts.dmSans(
                                          color:    Colors.white,
                                          fontSize: 11,
                                        ),
                                      ),
                                ),
                              ),
                              titlesData: FlTitlesData(
                                show: true,
                                bottomTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    getTitlesWidget: (val, meta) {
                                      final i = val.toInt();
                                      if (i < 0 || i >= barLabels.length) {
                                        return const SizedBox();
                                      }
                                      final isLast = i == barLabels.length - 1;
                                      return Padding(
                                        padding: const EdgeInsets.only(top: 6),
                                        child: Text(
                                          barLabels[i],
                                          style: GoogleFonts.dmSans(
                                            fontSize:   11,
                                            fontWeight: isLast
                                                ? FontWeight.w700
                                                : FontWeight.w400,
                                            color: isLast
                                                ? AppTheme.primary
                                                : AppTheme.textLight,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                                leftTitles:  const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false),
                                ),
                                topTitles:   const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false),
                                ),
                                rightTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false),
                                ),
                              ),
                              borderData: FlBorderData(show: false),
                              gridData: FlGridData(
                                show:             true,
                                drawVerticalLine: false,
                                getDrawingHorizontalLine: (_) => const FlLine(
                                  color:       AppTheme.divider,
                                  strokeWidth: 1,
                                ),
                              ),
                              barGroups: barData.asMap().entries.map((e) {
                                final isLast = e.key == barData.length - 1;
                                return BarChartGroupData(
                                  x: e.key,
                                  barRods: [
                                    BarChartRodData(
                                      toY:   e.value,
                                      color: isLast
                                          ? AppTheme.primary
                                          : AppTheme.divider,
                                      width: 28,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ],
                                );
                              }).toList(),
                            ),
                          ),
                        ),
                ),
                const SizedBox(height: 16),

                // ── Top Categories ────────────────────────────────────
                if (cats.isNotEmpty) ...[
                  Text(
                    'Top Categories',
                    style: GoogleFonts.dmSans(
                      fontSize:   18,
                      fontWeight: FontWeight.w700,
                      color:      AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...cats.take(5).map((c) => _CategoryRow(data: c)),
                  const SizedBox(height: 16),
                ],

                // ── Smart Insight Card ────────────────────────────────
                _InsightCard(message: insight),
                const SizedBox(height: 16),
                _ExportButton(store: widget.store),
                const SizedBox(height: 30),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ── _CatData ──────────────────────────────────────────────────────────────────
// Data class for category stats
class _CatData {
  final String label;
  final String emoji;
  final double amount;
  final double percentage;
  final Color  color;
  final int    count;

  const _CatData({
    required this.label,
    required this.emoji,
    required this.amount,
    required this.percentage,
    required this.color,
    required this.count,
  });
}

// ── _SummaryBox ───────────────────────────────────────────────────────────────
// Small stat box at top of stats screen
class _SummaryBox extends StatelessWidget {
  final String  label, value;
  final Color   color;
  final IconData icon;

  const _SummaryBox({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color:      Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset:     const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width:  38,
            height: 38,
            decoration: BoxDecoration(
              color:  color.withValues(alpha: 0.1),
              shape:  BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.dmSans(
                  fontSize: 11,
                  color:    AppTheme.textLight,
                ),
              ),
              Text(
                value,
                style: GoogleFonts.dmSans(
                  fontSize:   15,
                  fontWeight: FontWeight.w700,
                  color:      color,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── _ChartCard ────────────────────────────────────────────────────────────────
// White card that wraps a chart with a title
class _ChartCard extends StatelessWidget {
  final String title;
  final Widget child;

  const _ChartCard({
    required this.title,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width:   double.infinity,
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
          Text(
            title,
            style: GoogleFonts.dmSans(
              fontSize:   17,
              fontWeight: FontWeight.w700,
              color:      AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

// ── _CategoryRow ──────────────────────────────────────────────────────────────
// Single category with emoji, name, progress bar and amount
class _CategoryRow extends StatelessWidget {
  final _CatData data;
  const _CategoryRow({required this.data});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin:  const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color:      Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset:     const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Emoji icon
          Container(
            width:  44,
            height: 44,
            decoration: BoxDecoration(
              color:        data.color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                data.emoji,
                style: const TextStyle(fontSize: 20),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Name + progress bar
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      data.label,
                      style: GoogleFonts.dmSans(
                        fontSize:   14,
                        fontWeight: FontWeight.w600,
                        color:      AppTheme.textDark,
                      ),
                    ),
                    Text(
                      '₹${data.amount.toStringAsFixed(2)}',
                      style: GoogleFonts.dmSans(
                        fontSize:   14,
                        fontWeight: FontWeight.w700,
                        color:      AppTheme.textDark,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                // Progress bar
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value:           data.percentage,
                    minHeight:       5,
                    backgroundColor: AppTheme.divider,
                    valueColor:      AlwaysStoppedAnimation(data.color),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${data.count} transaction${data.count == 1 ? '' : 's'} · ${(data.percentage * 100).toInt()}% of total',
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
    );
  }
}

// ── _InsightCard ──────────────────────────────────────────────────────────────
// Dark blue card with smart spending tip
class _InsightCard extends StatelessWidget {
  final String message;
  const _InsightCard({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width:   double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0D1B6E), Color(0xFF1E3A9F)],
          begin:  Alignment.topLeft,
          end:    Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '💡 Smart Insight',
                  style: GoogleFonts.dmSans(
                    fontSize:   15,
                    fontWeight: FontWeight.w700,
                    color:      const Color(0xFF90CAF9),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  style: GoogleFonts.dmSans(
                    fontSize: 13,
                    color:    Colors.white70,
                    height:   1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width:  44,
            height: 44,
            decoration: BoxDecoration(
              color:  Colors.white.withValues(alpha: 0.1),
              shape:  BoxShape.circle,
            ),
            child: const Icon(
              Icons.lightbulb_outline_rounded,
              color: Colors.white70,
              size:  22,
            ),
          ),
        ],
      ),
    );
  }
}

// ── _EmptyChart ───────────────────────────────────────────────────────────────
// Shown inside chart card when no data exists
class _EmptyChart extends StatelessWidget {
  final String message;
  const _EmptyChart({required this.message});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Center(
        child: Column(
          children: [
            const Text('📊', style: TextStyle(fontSize: 40)),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: GoogleFonts.dmSans(
                fontSize: 13,
                color:    AppTheme.textLight,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── _ExportButton ─────────────────────────────────────────────────────────────
// Export monthly PDF report button
class _ExportButton extends StatefulWidget {
  final AppStore store;
  const _ExportButton({required this.store});

  @override
  State<_ExportButton> createState() => _ExportButtonState();
}

class _ExportButtonState extends State<_ExportButton> {
  bool _loading = false;

  Future<void> _export() async {
    setState(() => _loading = true);
    try {
      // Import at top not needed — inline import
      final service = await _runExport();
      if (service != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
            '✅ Report saved!',
            style: GoogleFonts.dmSans(color: Colors.white),
          ),
          backgroundColor: AppTheme.incomeGreen,
          behavior:        SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.all(16),
        ));
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
            'No transactions this month to export',
            style: GoogleFonts.dmSans(color: Colors.white),
          ),
          backgroundColor: AppTheme.textMid,
          behavior:        SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.all(16),
        ));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<String?> _runExport() async {
    final now  = DateTime.now();
    final path = await ReportService.generateMonthlyReport(
      store: widget.store,
      year:  now.year,
      month: now.month,
    );
    if (path != null) {
      await ReportService.openReport(path);
    }
    return path;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width:   double.infinity,
      height:  52,
      decoration: BoxDecoration(
        border: Border.all(color: AppTheme.primary, width: 1.5),
        borderRadius: BorderRadius.circular(16),
      ),
      child: TextButton.icon(
        onPressed: _loading ? null : _export,
        icon: _loading
            ? const SizedBox(
                width:  18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color:       AppTheme.primary,
                ),
              )
            : const Icon(
                Icons.picture_as_pdf_outlined,
                color: AppTheme.primary,
                size:  20,
              ),
        label: Text(
          _loading ? 'Generating...' : 'Export Monthly Report (PDF)',
          style: GoogleFonts.dmSans(
            fontSize:   14,
            fontWeight: FontWeight.w600,
            color:      AppTheme.primary,
          ),
        ),
      ),
    );
  }
}