// ─────────────────────────────────────────────────────────────────────────────
// report_service.dart
// Builds the monthly PDF report, saves it, and opens it
// Uses: pdf + path_provider + open_filex
//
// The PDF uses the bundled Noto Sans font (assets/fonts) because the pdf
// package's built-in Helvetica has no ₹ glyph.
// ─────────────────────────────────────────────────────────────────────────────

import 'dart:io';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/transaction.dart';
import '../store/app_store.dart';

class ReportService {
  ReportService._();

  static const _navy = PdfColor.fromInt(0xFF022E1D);

  // Fonts are loaded once and reused
  static pw.ThemeData? _theme;

  static Future<pw.ThemeData> _loadTheme() async {
    if (_theme != null) return _theme!;
    final regular = await rootBundle.load('assets/fonts/NotoSans-Regular.ttf');
    final bold    = await rootBundle.load('assets/fonts/NotoSans-Bold.ttf');
    return _theme = pw.ThemeData.withFont(
      base: pw.Font.ttf(regular),
      bold: pw.Font.ttf(bold),
    );
  }

  // ── Generate Monthly PDF Report ───────────────────────────────────────────
  /// Returns the saved file path, or null if something went wrong.
  static Future<String?> generateMonthlyReport({
    required AppStore store,
    required int      year,
    required int      month,
  }) async {
    try {
      // Oldest first reads naturally in a report
      final transactions = store.transactionsForMonth(year, month).reversed.toList();
      final totalIncome  = store.incomeForMonth(year, month);
      final totalExpense = store.expensesForMonth(year, month);
      final netSavings   = totalIncome - totalExpense;
      final budget       = store.monthlyBudget;
      final budgetUsed   = budget > 0 ? (totalExpense / budget * 100).round() : 0;

      final monthName = DateFormat('MMMM yyyy').format(DateTime(year, month));
      final dateFmt   = DateFormat('MMM d, yyyy');

      final pdf = pw.Document(
        theme:  await _loadTheme(),
        title:  'FinTrack report – $monthName',
        author: 'FinTrack',
      );

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(36),
          header: (context) => _header(monthName),
          footer: (context) => _footer(context),
          build: (context) => [
            // ── Summary boxes ───────────────────────────────────────────
            pw.Row(
              children: [
                _summaryBox('Total Income', formatMoney(totalIncome),
                    PdfColors.green800),
                pw.SizedBox(width: 10),
                _summaryBox('Total Expenses', formatMoney(totalExpense),
                    PdfColors.red800),
                pw.SizedBox(width: 10),
                _summaryBox('Net Savings', formatMoney(netSavings),
                    netSavings >= 0 ? PdfColors.green800 : PdfColors.red800),
                pw.SizedBox(width: 10),
                _summaryBox(
                  'Budget Used',
                  '$budgetUsed% of ${formatMoney(budget, whole: true)}',
                  budgetUsed >= 100
                      ? PdfColors.red800
                      : budgetUsed >= 80
                          ? PdfColors.orange800
                          : PdfColors.blue800,
                ),
              ],
            ),
            pw.SizedBox(height: 24),

            // ── Category breakdown ──────────────────────────────────────
            _sectionTitle('Spending by Category'),
            pw.SizedBox(height: 10),
            ..._categoryRows(transactions, totalExpense),
            pw.SizedBox(height: 24),

            // ── Transaction table ───────────────────────────────────────
            _sectionTitle('All Transactions — $monthName'),
            pw.SizedBox(height: 10),
            if (transactions.isEmpty)
              pw.Container(
                padding: const pw.EdgeInsets.all(16),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey300),
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
                ),
                child: pw.Center(
                  child: pw.Text('No transactions for this month',
                      style: const pw.TextStyle(color: PdfColors.grey500)),
                ),
              )
            else
              pw.TableHelper.fromTextArray(
                headers: ['Date', 'Title', 'Category', 'Type', 'Amount'],
                headerStyle: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.white,
                  fontSize: 10,
                ),
                headerDecoration: const pw.BoxDecoration(color: _navy),
                cellStyle: const pw.TextStyle(fontSize: 9, color: PdfColors.grey800),
                oddRowDecoration: const pw.BoxDecoration(color: PdfColors.grey100),
                cellAlignments: {
                  0: pw.Alignment.centerLeft,
                  1: pw.Alignment.centerLeft,
                  2: pw.Alignment.centerLeft,
                  3: pw.Alignment.center,
                  4: pw.Alignment.centerRight,
                },
                data: [
                  for (final t in transactions)
                    [
                      dateFmt.format(t.dateTime),
                      t.title,
                      t.isIncome ? 'Income' : t.category.label,
                      t.type.label,
                      t.signedAmount,
                    ],
                ],
              ),
          ],
        ),
      );

      final directory = await getApplicationDocumentsDirectory();
      final fileName =
          'fintrack_report_${year}_${month.toString().padLeft(2, '0')}.pdf';
      final file = File('${directory.path}/$fileName');
      await file.writeAsBytes(await pdf.save());
      return file.path;
    } catch (e, stack) {
      debugPrint('PDF report failed: $e\n$stack');
      return null;
    }
  }

  // ── Open PDF ───────────────────────────────────────────────────────────────
  /// Returns false if no app could open the file.
  static Future<bool> openReport(String filePath) async {
    final result = await OpenFilex.open(filePath);
    return result.type == ResultType.done;
  }

  // ── PDF building blocks ───────────────────────────────────────────────────

  static pw.Widget _header(String monthName) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('FinTrack',
                  style: pw.TextStyle(
                      fontSize: 28, fontWeight: pw.FontWeight.bold, color: _navy)),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text('Monthly Report',
                      style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey600)),
                  pw.Text(monthName,
                      style: pw.TextStyle(
                          fontSize: 16, fontWeight: pw.FontWeight.bold, color: _navy)),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'Generated: ${DateFormat('MMM d, yyyy – hh:mm a').format(DateTime.now())}',
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey500),
          ),
          pw.SizedBox(height: 12),
          pw.Divider(color: PdfColors.grey300),
          pw.SizedBox(height: 8),
        ],
      );

  static pw.Widget _footer(pw.Context context) => pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text('FinTrack — Personal Finance Tracker',
              style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey400)),
          pw.Text('Page ${context.pageNumber} of ${context.pagesCount}',
              style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey400)),
        ],
      );

  static pw.Widget _sectionTitle(String text) => pw.Text(
        text,
        style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: _navy),
      );

  static pw.Widget _summaryBox(String label, String value, PdfColor color) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: PdfColors.grey200),
          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(label,
                style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
            pw.SizedBox(height: 6),
            pw.Text(value,
                style: pw.TextStyle(
                    fontSize: 11, fontWeight: pw.FontWeight.bold, color: color)),
          ],
        ),
      ),
    );
  }

  static List<pw.Widget> _categoryRows(
      List<Transaction> transactions, double totalExpense) {
    if (totalExpense <= 0) {
      return [
        pw.Text('No expense data for this month',
            style: const pw.TextStyle(color: PdfColors.grey500, fontSize: 11)),
      ];
    }

    final totals = <TransactionCategory, double>{};
    for (final t in transactions.where((t) => t.isExpense)) {
      totals[t.category] = (totals[t.category] ?? 0) + t.amount;
    }
    final sorted = totals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return [
      for (final e in sorted)
        pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 8),
          child: pw.Row(
            children: [
              pw.SizedBox(
                width: 120,
                child: pw.Text(e.key.label,
                    style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
              ),
              pw.SizedBox(width: 10),
              // Built-in progress bar — safe at 0% and 100%
              pw.Expanded(
                child: pw.LinearProgressIndicator(
                  value: (e.value / totalExpense).clamp(0.0, 1.0),
                  backgroundColor: PdfColors.grey200,
                  valueColor: _navy,
                  minHeight: 8,
                ),
              ),
              pw.SizedBox(width: 10),
              pw.SizedBox(
                width: 32,
                child: pw.Text('${(e.value / totalExpense * 100).round()}%',
                    textAlign: pw.TextAlign.right,
                    style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600)),
              ),
              pw.SizedBox(width: 8),
              pw.SizedBox(
                width: 80,
                child: pw.Text(formatMoney(e.value),
                    textAlign: pw.TextAlign.right,
                    style: pw.TextStyle(
                        fontSize: 10, fontWeight: pw.FontWeight.bold, color: _navy)),
              ),
            ],
          ),
        ),
    ];
  }
}
