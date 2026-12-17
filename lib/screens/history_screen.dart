// ─────────────────────────────────────────────────────────────────────────────
// history_screen.dart
// All transactions grouped by day, with search and type filters
// ─────────────────────────────────────────────────────────────────────────────

import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../models/transaction.dart';
import '../store/app_store.dart';
import '../theme/app_theme.dart';
import '../widgets/transaction_tile.dart';
import '../widgets/ui.dart';
import 'add_screen.dart';

class HistoryScreen extends StatefulWidget {
  final AppStore store;
  const HistoryScreen({super.key, required this.store});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  // 0=All 1=Expenses 2=Income 3=Subscriptions (matches AppStore.filtered)
  static const _filters = ['All', 'Expenses', 'Income', 'Subscriptions'];

  int    _filterIndex = 0;
  String _search      = '';
  final  _searchController = TextEditingController();

  bool get _hasFilter => _search.isNotEmpty || _filterIndex != 0;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearAll() {
    _searchController.clear();
    setState(() {
      _search      = '';
      _filterIndex = 0;
    });
  }

  // Store list is newest first, so groups come out in order
  static Map<String, List<Transaction>> _groupByDate(List<Transaction> list) {
    final today  = DateUtils.dateOnly(DateTime.now());
    final groups = <String, List<Transaction>>{};
    for (final t in list) {
      final day  = DateUtils.dateOnly(t.dateTime);
      final diff = today.difference(day).inDays;
      final label = switch (diff) {
        0 => 'Today · ${DateFormat('MMM d').format(day)}',
        1 => 'Yesterday · ${DateFormat('MMM d').format(day)}',
        _ => DateFormat(day.year == today.year ? 'EEE, MMM d' : 'EEE, MMM d, yyyy')
            .format(day),
      };
      groups.putIfAbsent(label, () => []).add(t);
    }
    return groups;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final filtered = widget.store.filtered(_filterIndex, _search);
        final grouped  = _groupByDate(filtered);

        // Income tab shows money received; the others show money spent
        final showingIncome = _filterIndex == 2;
        final total = filtered
            .where((t) => showingIncome ? t.isIncome : t.isExpense)
            .fold(0.0, (sum, t) => sum + t.amount);

        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PageHeader(title: 'History', store: widget.store),

                // ── Search ─────────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppTheme.pageMargin),
                  child: _SearchField(
                    controller: _searchController,
                    onChanged: (v) => setState(() => _search = v),
                    onClear: () {
                      _searchController.clear();
                      setState(() => _search = '');
                    },
                  ),
                ),
                const SizedBox(height: AppTheme.gutterLg),

                // ── Filter pills ───────────────────────────────────────
                SizedBox(
                  height: 32,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: AppTheme.pageMargin),
                    itemCount: _filters.length,
                    separatorBuilder: (_, _) => const SizedBox(width: AppTheme.gutterSm),
                    itemBuilder: (context, i) => _FilterPill(
                      label: _filters[i],
                      selected: _filterIndex == i,
                      onTap: () => setState(() => _filterIndex = i),
                    ),
                  ),
                ),

                // ── Summary line ───────────────────────────────────────
                if (filtered.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(AppTheme.pageMargin,
                        AppTheme.gutterLg, AppTheme.pageMargin, 0),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${filtered.length} ${filtered.length == 1 ? 'entry' : 'entries'}',
                            style: AppTheme.monoSm,
                          ),
                        ),
                        if (total > 0)
                          Text(
                            '${showingIncome ? 'Received' : 'Spent'} ${formatMoney(total)}',
                            style: AppTheme.monoSm,
                          ),
                      ],
                    ),
                  ),

                // ── List / empty state ─────────────────────────────────
                Expanded(
                  child: filtered.isEmpty
                      ? _buildEmpty(context)
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(AppTheme.pageMargin,
                              AppTheme.gutterSm, AppTheme.pageMargin, AppTheme.section),
                          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                          children: [
                            for (final entry in grouped.entries) ...[
                              Padding(
                                padding: const EdgeInsets.only(
                                    top: AppTheme.gutterLg, bottom: AppTheme.gutterSm),
                                child: SectionLabel(entry.key),
                              ),
                              LedgerCard(transactions: entry.value, store: widget.store),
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

  Widget _buildEmpty(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.pageMargin, vertical: 48),
      child: _hasFilter
          ? DashedEmptyState(
              icon: Icons.search_off,
              title: 'No transactions found',
              body: 'Try a different search or filter.',
              actionLabel: 'Clear filters',
              onAction: _clearAll,
            )
          : DashedEmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'No transactions yet',
              body: 'Your logged expenses, income, and subscriptions will appear here.',
              actionLabel: 'Log Transaction',
              onAction: () => openAddScreen(context, widget.store),
            ),
    );
  }
}

// ── _SearchField ──────────────────────────────────────────────────────────────
class _SearchField extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String>  onChanged;
  final VoidCallback          onClear;

  const _SearchField({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color c) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          borderSide: BorderSide(color: c),
        );

    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      style: AppTheme.bodyMd,
      cursorColor: AppTheme.primary,
      decoration: InputDecoration(
        hintText: 'Search title, category or notes...',
        hintStyle: AppTheme.bodyMd.copyWith(
            color: AppTheme.onSurfaceVariant.withValues(alpha: 0.7)),
        prefixIcon: const Icon(Icons.search, size: 18, color: AppTheme.onSurfaceVariant),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear search',
                icon: const Icon(Icons.close, size: 18),
                color: AppTheme.onSurfaceVariant,
                onPressed: onClear,
              ),
        filled: true,
        fillColor: AppTheme.surfaceLowest,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: AppTheme.gutterMd),
        enabledBorder: border(AppTheme.border),
        border: border(AppTheme.border),
        focusedBorder: border(AppTheme.primary),
      ),
    );
  }
}

// ── _FilterPill ───────────────────────────────────────────────────────────────
class _FilterPill extends StatelessWidget {
  final String       label;
  final bool         selected;
  final VoidCallback onTap;

  const _FilterPill({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? AppTheme.primary : AppTheme.surfaceLow,
        shape: StadiumBorder(
          side: selected ? BorderSide.none : BorderSide(color: AppTheme.borderSubtle),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppTheme.gutterLg),
            child: Center(
              child: Text(
                label,
                style: AppTheme.labelMd.copyWith(
                  color: selected ? AppTheme.onPrimary : AppTheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
