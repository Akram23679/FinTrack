// ─────────────────────────────────────────────────────────────────────────────
// form_widgets.dart
// Form pieces shared by the Add screen and the Edit sheet:
// type tabs, category pills, date chip, text field, amount formatter
// ─────────────────────────────────────────────────────────────────────────────

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../models/transaction.dart';
import '../theme/app_theme.dart';
import 'ui.dart';

// ── TypeSelector ──────────────────────────────────────────────────────────────
// Expense | Income | Subscription pill tabs
class TypeSelector extends StatelessWidget {
  final TransactionType value;
  final ValueChanged<TransactionType> onChanged;

  const TypeSelector({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.gutterXs),
      decoration: const ShapeDecoration(
        color: AppTheme.surfaceContainer,
        shape: StadiumBorder(),
      ),
      child: Row(
        children: [
          for (final type in TransactionType.values)
            Expanded(
              child: Semantics(
                selected: type == value,
                button: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(type),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 100),
                    curve: Curves.easeOut,
                    padding: const EdgeInsets.symmetric(vertical: AppTheme.gutterSm),
                    decoration: ShapeDecoration(
                      color: type == value ? AppTheme.surfaceLowest : Colors.transparent,
                      shape: const StadiumBorder(),
                    ),
                    child: Text(
                      type.label,
                      textAlign: TextAlign.center,
                      style: AppTheme.labelMd.copyWith(
                        color: type == value
                            ? AppTheme.typeColor(type)
                            : AppTheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ── CategoryPicker ────────────────────────────────────────────────────────────
// Wrapping pills with icon + short label
class CategoryPicker extends StatelessWidget {
  final TransactionCategory selected;
  final ValueChanged<TransactionCategory> onSelected;

  const CategoryPicker({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppTheme.gutterSm,
      runSpacing: AppTheme.gutterSm,
      children: [
        for (final cat in kSpendingCategories)
          _CategoryPill(
            category: cat,
            selected: cat == selected,
            onTap: () => onSelected(cat),
          ),
      ],
    );
  }
}

class _CategoryPill extends StatelessWidget {
  final TransactionCategory category;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryPill({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppTheme.onPrimary : AppTheme.onSurfaceVariant;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? AppTheme.primary : AppTheme.surfaceLowest,
        shape: StadiumBorder(
          side: selected ? BorderSide.none : BorderSide(color: AppTheme.border),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.gutterMd, vertical: AppTheme.gutterSm),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(category.icon, size: 16, color: fg),
                const SizedBox(width: AppTheme.gutterXs),
                Text(category.shortLabel, style: AppTheme.labelMd.copyWith(color: fg)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── DateChip ──────────────────────────────────────────────────────────────────
// Small outlined pill: "Today", "Yesterday" or "Mon, Dec 14"
class DateChip extends StatelessWidget {
  final DateTime date;
  final VoidCallback onTap;

  const DateChip({super.key, required this.date, required this.onTap});

  static String describe(DateTime date) {
    final today = DateUtils.dateOnly(DateTime.now());
    final diff = today.difference(DateUtils.dateOnly(date)).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    final sameYear = date.year == today.year;
    return DateFormat(sameYear ? 'EEE, MMM d' : 'MMM d, yyyy').format(date);
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.surfaceLowest,
      shape: StadiumBorder(side: BorderSide(color: AppTheme.border)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.gutterMd, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.calendar_today_outlined,
                  size: 14, color: AppTheme.onSurfaceVariant),
              const SizedBox(width: AppTheme.gutterXs),
              Text(describe(date), style: AppTheme.labelMd),
              const Icon(Icons.expand_more, size: 16, color: AppTheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens the date picker. Returns the picked DAY combined with [keepTime]'s
/// time of day, so picking a date doesn't reset the time to midnight.
Future<DateTime?> pickTransactionDate(
  BuildContext context, {
  required DateTime initial,
  required DateTime keepTime,
}) async {
  final now = DateTime.now();
  final picked = await showDatePicker(
    context: context,
    initialDate: initial,
    firstDate: DateTime(2000),
    // Never earlier than `initial`, otherwise showDatePicker asserts
    lastDate: initial.isAfter(now) ? initial : now,
  );
  if (picked == null) return null;
  return DateTime(
    picked.year, picked.month, picked.day,
    keepTime.hour, keepTime.minute, keepTime.second,
  );
}

// ── LabeledField ──────────────────────────────────────────────────────────────
// SectionLabel above any field
class LabeledField extends StatelessWidget {
  final String label;
  final Widget child;
  const LabeledField({super.key, required this.label, required this.child});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionLabel(label),
          const SizedBox(height: AppTheme.gutterSm),
          child,
        ],
      );
}

// ── AppTextField ──────────────────────────────────────────────────────────────
// White outlined input; border turns primary on focus
class AppTextField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData? icon;
  final TextInputType keyboardType;
  final TextCapitalization capitalization;
  final List<TextInputFormatter>? inputFormatters;
  final int? maxLength;
  final FocusNode? focusNode;

  const AppTextField({
    super.key,
    required this.controller,
    required this.hint,
    this.icon,
    this.keyboardType = TextInputType.text,
    this.capitalization = TextCapitalization.sentences,
    this.inputFormatters,
    this.maxLength,
    this.focusNode,
  });

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color color, [double width = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          borderSide: BorderSide(color: color, width: width),
        );

    return TextField(
      controller: controller,
      focusNode: focusNode,
      keyboardType: keyboardType,
      textCapitalization: capitalization,
      inputFormatters: inputFormatters,
      maxLength: maxLength,
      style: AppTheme.bodyMd,
      cursorColor: AppTheme.primary,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: AppTheme.bodyMd.copyWith(
            color: AppTheme.onSurfaceVariant.withValues(alpha: 0.7)),
        prefixIcon: icon == null
            ? null
            : Icon(icon, size: 18, color: AppTheme.onSurfaceVariant),
        counterText: '', // hide "0/40"
        filled: true,
        fillColor: AppTheme.surfaceLowest,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
            horizontal: AppTheme.gutterLg, vertical: AppTheme.gutterMd),
        enabledBorder: border(AppTheme.border),
        border: border(AppTheme.border),
        focusedBorder: border(AppTheme.primary),
      ),
    );
  }
}

/// Allows only amounts like 1200, 1200.5, 1200.50
final amountInputFormatter =
    FilteringTextInputFormatter.allow(RegExp(r'^\d{0,7}(\.\d{0,2})?'));
