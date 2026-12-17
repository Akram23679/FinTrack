// ─────────────────────────────────────────────────────────────────────────────
// ui.dart
// Building blocks from the design: page header, pill buttons, outlined card,
// dashed empty state, section labels and category icons.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:material_ui/material_ui.dart';

import '../models/transaction.dart';
import '../screens/add_screen.dart';
import '../store/app_store.dart';
import '../theme/app_theme.dart';
import 'settings_sheet.dart';

// ── Category icons (Material Symbols "outlined" look) ─────────────────────────
extension CategoryIcon on TransactionCategory {
  IconData get icon => switch (this) {
        TransactionCategory.food          => Icons.restaurant_outlined,
        TransactionCategory.transport     => Icons.directions_car_outlined,
        TransactionCategory.housing       => Icons.home_outlined,
        TransactionCategory.entertainment => Icons.movie_outlined,
        TransactionCategory.electronics   => Icons.smartphone_outlined,
        TransactionCategory.shop          => Icons.shopping_bag_outlined,
        TransactionCategory.bills         => Icons.receipt_outlined,
        TransactionCategory.income        => Icons.payments_outlined,
        TransactionCategory.other         => Icons.category_outlined,
      };
}

// ── PageHeader ────────────────────────────────────────────────────────────────
// "FinTrack" / "History" / "Stats" + Add pill + account button
class PageHeader extends StatelessWidget {
  final String   title;
  final AppStore store;
  final bool     brand; // true → smaller "FinTrack" wordmark (headline-md)

  const PageHeader({
    super.key,
    required this.title,
    required this.store,
    this.brand = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppTheme.pageMargin, AppTheme.gutterXl, AppTheme.pageMargin, AppTheme.gutterMd),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(title,
                  style: brand ? AppTheme.headlineMd : AppTheme.headlineLg),
            ),
          ),
          PillButton(
            label: 'Add',
            icon: Icons.add,
            small: true,
            onPressed: () => openAddScreen(context, store),
          ),
          const SizedBox(width: AppTheme.gutterSm),
          CircleIconButton(
            icon: Icons.person_outline,
            tooltip: 'Account settings',
            onPressed: () => showSettingsSheet(context, store),
          ),
        ],
      ),
    );
  }
}

// ── PillButton ────────────────────────────────────────────────────────────────
// Rounded-full button. Filled (primary) by default, or outlined.
class PillButton extends StatelessWidget {
  final String        label;
  final IconData?     icon;
  final VoidCallback? onPressed;
  final bool          outlined;
  final bool          small;    // header "Add" size
  final bool          expand;   // full width
  final bool          loading;

  const PillButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.outlined = false,
    this.small = false,
    this.expand = false,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    final fg = outlined ? AppTheme.primary : AppTheme.onPrimary;
    final textStyle = (small ? AppTheme.labelMd : AppTheme.labelLg).copyWith(color: fg);
    final padding = small
        ? const EdgeInsets.symmetric(horizontal: AppTheme.gutterLg, vertical: AppTheme.gutterSm)
        : const EdgeInsets.symmetric(horizontal: AppTheme.gutterXl, vertical: AppTheme.gutterMd);

    final child = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (loading)
          SizedBox(
            width: 16, height: 16,
            child: CircularProgressIndicator(strokeWidth: 2, color: fg),
          )
        else if (icon != null)
          Icon(icon, size: small ? 16 : 18, color: fg),
        if (loading || icon != null)
          SizedBox(width: small ? AppTheme.gutterXs : AppTheme.gutterSm),
        Text(label, style: textStyle),
      ],
    );

    final style = ButtonStyle(
      padding: WidgetStatePropertyAll(padding),
      minimumSize: const WidgetStatePropertyAll(Size(0, 0)),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      shape: const WidgetStatePropertyAll(StadiumBorder()),
      elevation: const WidgetStatePropertyAll(0),
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (outlined) {
          return states.contains(WidgetState.pressed)
              ? AppTheme.surfaceLow
              : AppTheme.surfaceLowest;
        }
        if (states.contains(WidgetState.disabled)) {
          return AppTheme.primary.withValues(alpha: 0.6);
        }
        return states.contains(WidgetState.pressed)
            ? AppTheme.primaryContainer
            : AppTheme.primary;
      }),
      side: WidgetStatePropertyAll(
          outlined ? const BorderSide(color: AppTheme.outlineVariant) : BorderSide.none),
      overlayColor: WidgetStatePropertyAll(fg.withValues(alpha: 0.08)),
    );

    final button = TextButton(
      onPressed: loading ? null : onPressed,
      style: style,
      child: child,
    );
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

// ── CircleIconButton ──────────────────────────────────────────────────────────
// 36×36 round outlined icon button (account, close)
class CircleIconButton extends StatelessWidget {
  final IconData     icon;
  final String       tooltip;
  final VoidCallback onPressed;

  const CircleIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppTheme.surfaceLow,
        shape: CircleBorder(side: BorderSide(color: AppTheme.borderSubtle)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 36, height: 36,
            child: Icon(icon, size: 18, color: AppTheme.primary,
                semanticLabel: tooltip),
          ),
        ),
      ),
    );
  }
}

// ── OutlinedCard ──────────────────────────────────────────────────────────────
class OutlinedCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const OutlinedCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppTheme.gutterLg),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppTheme.surfaceLowest,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: AppTheme.border),
      ),
      child: child,
    );
  }
}

// ── SectionLabel ──────────────────────────────────────────────────────────────
// Uppercase small label: "TOTAL BALANCE", "CATEGORY"
class SectionLabel extends StatelessWidget {
  final String text;
  const SectionLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) =>
      Text(text.toUpperCase(), style: AppTheme.overline);
}

// ── DashedEmptyState ──────────────────────────────────────────────────────────
// Calm dashed box with optional icon, title, body and one action
class DashedEmptyState extends StatelessWidget {
  final IconData?     icon;
  final String        title;
  final String        body;
  final String?       actionLabel;
  final VoidCallback? onAction;

  const DashedEmptyState({
    super.key,
    this.icon,
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedRRectPainter(color: AppTheme.outlineVariant),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppTheme.gutterXl),
        decoration: BoxDecoration(
          color: AppTheme.surfaceLow.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 28, color: AppTheme.primary),
              const SizedBox(height: AppTheme.gutterMd),
            ],
            Text(title, style: AppTheme.titleMd, textAlign: TextAlign.center),
            const SizedBox(height: AppTheme.gutterXs),
            Text(body,
                style: AppTheme.bodyMd.copyWith(color: AppTheme.onSurfaceVariant),
                textAlign: TextAlign.center),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: AppTheme.gutterMd),
              PillButton(label: actionLabel!, onPressed: onAction),
            ],
          ],
        ),
      ),
    );
  }
}

class _DashedRRectPainter extends CustomPainter {
  final Color color;
  const _DashedRRectPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size, const Radius.circular(AppTheme.radiusLg));
    final path = Path()..addRRect(rrect.deflate(0.5));
    const dash = 5.0, gap = 4.0;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + dash), paint);
        distance += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedRRectPainter old) => old.color != color;
}
