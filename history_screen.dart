// ─────────────────────────────────────────────────────────────────────────────
// history_screen.dart
// Shows all transactions with search and filter
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../store/app_store.dart';
import '../models/transaction.dart';
import '../theme/app_theme.dart';
import '../widgets/transaction_tile.dart';

// ── HistoryScreen ─────────────────────────────────────────────────────────────
class HistoryScreen extends StatefulWidget {
  final AppStore store;
  const HistoryScreen({super.key, required this.store});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {

  // Currently selected filter tab
  // 0=All  1=Expenses  2=Income  3=Subscriptions
  int _filterIndex = 0;

  // Current search text
  String _search = '';

  // Controller for the search text field
  final _searchController = TextEditingController();

  // Filter tab labels
  static const _filters = ['All', 'Expenses', 'Income', 'Subscriptions'];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ── Group transactions by date ─────────────────────────────────────────────
  // Returns a Map where key = date label, value = list of transactions
  // e.g. { 'TODAY, OCT 24': [...], 'YESTERDAY, OCT 23': [...] }
  Map<String, List<Transaction>> _groupByDate(List<Transaction> list) {
    final map = <String, List<Transaction>>{};
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    for (final t in list) {
      final txDate = DateTime(
        t.dateTime.year,
        t.dateTime.month,
        t.dateTime.day,
      );

      // Calculate how many days ago
      final diff = today.difference(txDate).inDays;

      // Build the date label
      String label;
      if (diff == 0) {
        label = 'TODAY, ${DateFormat('MMM d').format(t.dateTime).toUpperCase()}';
      } else if (diff == 1) {
        label = 'YESTERDAY, ${DateFormat('MMM d').format(t.dateTime).toUpperCase()}';
      } else {
        label = DateFormat('MMM d, yyyy').format(t.dateTime).toUpperCase();
      }

      // Add to group
      map.putIfAbsent(label, () => []).add(t);
    }
    return map;
  }

  // Clear search and filter
  void _clearAll() {
    setState(() {
      _search      = '';
      _filterIndex = 0;
      _searchController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {

        // Get filtered + searched transactions
        final filtered = widget.store.filtered(_filterIndex, _search);

        // Group by date for display
        final grouped = _groupByDate(filtered);

        // Calculate total expenses shown
        final totalShown = filtered
            .where((t) => t.isExpense)
            .fold(0.0, (sum, t) => sum + t.amount);

        return Scaffold(
          backgroundColor: AppTheme.background,
          appBar: _buildAppBar(),
          body: Column(
            children: [

              // ── Search Bar ───────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: _SearchBar(
                  controller: _searchController,
                  onChanged:  (v) => setState(() => _search = v),
                  onClear:    () => setState(() {
                    _search = '';
                    _searchController.clear();
                  }),
                ),
              ),
              const SizedBox(height: 12),

              // ── Filter Chips ─────────────────────────────────────────
              SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection:  Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount:        _filters.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, i) => _FilterChip(
                    label:      _filters[i],
                    isSelected: _filterIndex == i,
                    onTap:      () => setState(() => _filterIndex = i),
                  ),
                ),
              ),
              const SizedBox(height: 8),

              // ── Summary Row ──────────────────────────────────────────
              if (filtered.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical:   6,
                  ),
                  child: Row(
                    children: [
                      Text(
                        '${filtered.length} transaction${filtered.length == 1 ? '' : 's'}',
                        style: GoogleFonts.dmSans(
                          fontSize: 12,
                          color:    AppTheme.textLight,
                        ),
                      ),
                      const Spacer(),
                      // Only show total for expense view
                      if (_filterIndex != 2 && totalShown > 0)
                        Text(
                          'Total: -₹${totalShown.toStringAsFixed(2)}',
                          style: GoogleFonts.dmSans(
                            fontSize:   12,
                            fontWeight: FontWeight.w600,
                            color:      AppTheme.expenseRed,
                          ),
                        ),
                    ],
                  ),
                ),

              // ── Transaction List ─────────────────────────────────────
              Expanded(
                child: filtered.isEmpty
                    ? _EmptySearch(
                        hasFilter: _search.isNotEmpty || _filterIndex != 0,
                        onClear:   _clearAll,
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                        children: [
                          for (final entry in grouped.entries) ...[
                            // Date section header
                            _SectionHeader(title: entry.key),
                            // Transactions in this date group
                            ...entry.value.map((t) => TransactionTile(
                              transaction: t,
                              store:       widget.store,
                              onDelete: () =>
                                  widget.store.deleteTransaction(t.id),
                            )),
                          ],
                        ],
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ── AppBar ────────────────────────────────────────────────────────────────
  AppBar _buildAppBar() {
    final hasFilter = _search.isNotEmpty || _filterIndex != 0;
    return AppBar(
      backgroundColor: AppTheme.background,
      elevation:       0,
      titleSpacing:    20,
      title: Text(
        'History',
        style: GoogleFonts.dmSans(
          fontSize:   22,
          fontWeight: FontWeight.w800,
          color:      AppTheme.primary,
        ),
      ),
      actions: [
        // Show clear button when filters are active
        if (hasFilter)
          TextButton(
            onPressed: _clearAll,
            child: Text(
              'Clear',
              style: GoogleFonts.dmSans(
                color:      AppTheme.expenseRed,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        const SizedBox(width: 8),
      ],
    );
  }
}

// ── _SearchBar ────────────────────────────────────────────────────────────────
class _SearchBar extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String>  onChanged;
  final VoidCallback          onClear;

  const _SearchBar({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color:      Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset:     const Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        onChanged:  onChanged,
        style: GoogleFonts.dmSans(
          fontSize: 14,
          color:    AppTheme.textDark,
        ),
        decoration: InputDecoration(
          hintText:  'Search transactions...',
          hintStyle: GoogleFonts.dmSans(
            fontSize: 14,
            color:    AppTheme.textLight,
          ),
          prefixIcon: const Icon(
            Icons.search,
            color: AppTheme.textLight,
            size:  20,
          ),
          // X button to clear search
          suffixIcon: controller.text.isNotEmpty
              ? IconButton(
                  icon:      const Icon(Icons.clear, size: 18),
                  color:     AppTheme.textLight,
                  onPressed: onClear,
                )
              : null,
          border:         InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }
}

// ── _FilterChip ───────────────────────────────────────────────────────────────
// Single filter tab button
class _FilterChip extends StatelessWidget {
  final String    label;
  final bool      isSelected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding:  const EdgeInsets.symmetric(
          horizontal: 20,
          vertical:   10,
        ),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primary : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppTheme.primary : AppTheme.divider,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.dmSans(
            fontSize:   13,
            fontWeight: FontWeight.w600,
            color: isSelected ? Colors.white : AppTheme.textMid,
          ),
        ),
      ),
    );
  }
}

// ── _SectionHeader ────────────────────────────────────────────────────────────
// Date group label — e.g. "TODAY, OCT 24"
class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 10),
      child: Text(
        title,
        style: GoogleFonts.dmSans(
          fontSize:     11,
          fontWeight:   FontWeight.w700,
          color:        AppTheme.textLight,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}

// ── _EmptySearch ──────────────────────────────────────────────────────────────
// Shown when search or filter returns no results
class _EmptySearch extends StatelessWidget {
  final bool         hasFilter;
  final VoidCallback onClear;

  const _EmptySearch({
    required this.hasFilter,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('🔍', style: TextStyle(fontSize: 48)),
          const SizedBox(height: 16),
          Text(
            hasFilter
                ? 'No transactions found'
                : 'No transactions yet',
            style: GoogleFonts.dmSans(
              fontSize:   16,
              fontWeight: FontWeight.w600,
              color:      AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            hasFilter
                ? 'Try a different search or filter'
                : 'Add your first transaction',
            style: GoogleFonts.dmSans(
              fontSize: 13,
              color:    AppTheme.textLight,
            ),
          ),
          if (hasFilter) ...[
            const SizedBox(height: 20),
            TextButton(
              onPressed: onClear,
              child: Text(
                'Clear filters',
                style: GoogleFonts.dmSans(
                  color:      AppTheme.accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}