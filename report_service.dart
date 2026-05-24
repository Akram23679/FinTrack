// ─────────────────────────────────────────────────────────────────────────────
// report_service.dart
// Generates monthly PDF expense report and saves it to phone
// Uses: pdf package + path_provider + open_filex
// ─────────────────────────────────────────────────────────────────────────────

import 'dart:io';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:open_filex/open_filex.dart';

import '../models/transaction.dart';
import '../store/app_store.dart';

class ReportService {

  // ── Generate Monthly PDF Report ───────────────────────────────────────────
  // Returns the file path of saved PDF
  // Returns null if something goes wrong
  static Future<String?> generateMonthlyReport({
    required AppStore store,
    required int      year,
    required int      month,
  }) async {
    try {
      // ── Gather Data ───────────────────────────────────────────────────────
      final transactions = store.transactionsForMonth(year, month);
      final totalIncome  = store.incomeForMonth(year, month);
      final totalExpense = store.expensesForMonth(year, month);
      final netSavings   = totalIncome - totalExpense;
      final budget       = store.monthlyBudget;
      final budgetUsed   = budget > 0
          ? (totalExpense / budget * 100).toInt()
          : 0;

      // Month name — e.g. "October 2024"
      final monthName = DateFormat('MMMM yyyy')
          .format(DateTime(year, month));

      // Number formatter — e.g. "1,200.00"
      final fmt = NumberFormat('#,##0.00');

      // Date formatter — e.g. "Oct 24, 2024"
      final dateFmt = DateFormat('MMM d, yyyy');

      // ── Build PDF ─────────────────────────────────────────────────────────
      final pdf = pw.Document();

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(36),

          // ── Page Header ─────────────────────────────────────────────────
          header: (context) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // App name + report title row
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  // FinTrack title
                  pw.Text(
                    'FinTrack',
                    style: pw.TextStyle(
                      fontSize:   28,
                      fontWeight: pw.FontWeight.bold,
                      color:      const PdfColor.fromInt(0xFF0D1B6E),
                    ),
                  ),
                  // Month and year
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        'Monthly Report',
                        style: const pw.TextStyle(
                          fontSize: 14,
                          color:    PdfColors.grey600,
                        ),
                      ),
                      pw.Text(
                        monthName,
                        style: pw.TextStyle(
                          fontSize:   16,
                          fontWeight: pw.FontWeight.bold,
                          color:      const PdfColor.fromInt(0xFF0D1B6E),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              pw.SizedBox(height: 4),
              // Generated date
              pw.Text(
                'Generated: ${DateFormat('MMM d, yyyy – hh:mm a').format(DateTime.now())}',
                style: const pw.TextStyle(
                  fontSize: 10,
                  color:    PdfColors.grey500,
                ),
              ),
              pw.SizedBox(height: 12),
              // Horizontal divider line
              pw.Divider(color: PdfColors.grey300),
              pw.SizedBox(height: 8),
            ],
          ),

          // ── Page Footer ─────────────────────────────────────────────────
          footer: (context) => pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'FinTrack — Personal Finance Tracker',
                style:const  pw.TextStyle(
                  fontSize: 9,
                  color:    PdfColors.grey400,
                ),
              ),
              pw.Text(
                'Page ${context.pageNumber} of ${context.pagesCount}',
                style:const  pw.TextStyle(
                  fontSize: 9,
                  color:    PdfColors.grey400,
                ),
              ),
            ],
          ),

          // ── Page Content ─────────────────────────────────────────────────
          build: (context) => [

            // ── Summary Boxes Row ───────────────────────────────────────
            pw.Row(
              children: [
                _summaryBox(
                  label: 'Total Income',
                  value: '₹${fmt.format(totalIncome)}',
                  color: PdfColors.green800,
                ),
                pw.SizedBox(width: 10),
                _summaryBox(
                  label: 'Total Expenses',
                  value: '₹${fmt.format(totalExpense)}',
                  color: PdfColors.red800,
                ),
                pw.SizedBox(width: 10),
                _summaryBox(
                  label: 'Net Savings',
                  value: '₹${fmt.format(netSavings)}',
                  color: netSavings >= 0
                      ? PdfColors.green800
                      : PdfColors.red800,
                ),
                pw.SizedBox(width: 10),
                _summaryBox(
                  label: 'Budget Used',
                  value: '$budgetUsed% of ₹${fmt.format(budget)}',
                  color: budgetUsed >= 100
                      ? PdfColors.red800
                      : budgetUsed >= 80
                          ? PdfColors.orange800
                          : PdfColors.blue800,
                ),
              ],
            ),
            pw.SizedBox(height: 24),

            // ── Category Breakdown ───────────────────────────────────────
            pw.Text(
              'Spending by Category',
              style: pw.TextStyle(
                fontSize:   14,
                fontWeight: pw.FontWeight.bold,
                color:      const PdfColor.fromInt(0xFF0D1B6E),
              ),
            ),
            pw.SizedBox(height: 10),

            // Build category rows from store data
            ..._buildCategoryRows(
              transactions: transactions,
              totalExpense: totalExpense,
              fmt:          fmt,
            ),
            pw.SizedBox(height: 24),

            // ── Transaction Table ────────────────────────────────────────
            pw.Text(
              'All Transactions — $monthName',
              style: pw.TextStyle(
                fontSize:   14,
                fontWeight: pw.FontWeight.bold,
                color:      const PdfColor.fromInt(0xFF0D1B6E),
              ),
            ),
            pw.SizedBox(height: 10),

            transactions.isEmpty
                ? pw.Container(
                    padding: const pw.EdgeInsets.all(16),
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(color: PdfColors.grey300),
                      borderRadius: const pw.BorderRadius.all(
                        pw.Radius.circular(8),
                      ),
                    ),
                    child: pw.Center(
                      child: pw.Text(
                        'No transactions for this month',
                        style: const pw.TextStyle(
                          color: PdfColors.grey500,
                        ),
                      ),
                    ),
                  )
                : pw.TableHelper.fromTextArray(
                    // Table headers
                    headers: ['Date', 'Title', 'Category', 'Type', 'Amount'],

                    // Header styling
                    headerStyle: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      color:      PdfColors.white,
                      fontSize:   11,
                    ),
                    headerDecoration: const pw.BoxDecoration(
                      color: PdfColor.fromInt(0xFF0D1B6E),
                    ),

                    // Row styling
                    cellStyle:const  pw.TextStyle(
                      fontSize: 10,
                      color:    PdfColors.grey800,
                    ),
                    oddRowDecoration: const pw.BoxDecoration(
                      color: PdfColors.grey100,
                    ),

                    // Column alignments
                    cellAlignments: {
                      0: pw.Alignment.centerLeft,   // Date
                      1: pw.Alignment.centerLeft,   // Title
                      2: pw.Alignment.centerLeft,   // Category
                      3: pw.Alignment.center,       // Type
                      4: pw.Alignment.centerRight,  // Amount
                    },

                    // Table data — one row per transaction
                    data: transactions.map((t) => [
                      dateFmt.format(t.dateTime),
                      t.title,
                      t.subtitle,
                      t.isIncome ? 'Income' : 'Expense',
                      '${t.isIncome ? '+' : '-'}₹${fmt.format(t.amount)}',
                    ]).toList(),
                  ),
          ],
        ),
      );

      // ── Save PDF to Phone ─────────────────────────────────────────────────
      // Get the Documents directory on phone
      final directory = await getApplicationDocumentsDirectory();

      // File name: fintrack_report_2024_10.pdf
      final fileName = 'fintrack_report_${year}_${month.toString().padLeft(2, '0')}.pdf';
      final filePath = '${directory.path}/$fileName';

      // Write PDF bytes to file
      final file = File(filePath);
      await file.writeAsBytes(await pdf.save());

      return filePath;

    } catch (e) {
      // Return null if anything goes wrong
      return null;
    }
  }

  // ── Open PDF File ──────────────────────────────────────────────────────────
  // Opens the saved PDF using phone's default PDF viewer
  static Future<void> openReport(String filePath) async {
    await OpenFilex.open(filePath);
  }

  // ── Summary Box Widget ─────────────────────────────────────────────────────
  // Small colored box showing a key number
  static pw.Widget _summaryBox({
    required String   label,
    required String   value,
    required PdfColor color,
  }) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(12),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: PdfColors.grey200),
          borderRadius: const pw.BorderRadius.all(
            pw.Radius.circular(8),
          ),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              label,
              style:const  pw.TextStyle(
                fontSize: 9,
                color:    PdfColors.grey600,
              ),
            ),
            pw.SizedBox(height: 6),
            pw.Text(
              value,
              style: pw.TextStyle(
                fontSize:   12,
                fontWeight: pw.FontWeight.bold,
                color:      color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Category Rows ──────────────────────────────────────────────────────────
  // Builds a list of category rows for the PDF
  static List<pw.Widget> _buildCategoryRows({
    required List<Transaction> transactions,
    required double            totalExpense,
    required NumberFormat      fmt,
  }) {
    if (transactions.isEmpty || totalExpense <= 0) {
      return [
        pw.Text(
          'No expense data for this month',
          style: const pw.TextStyle(color: PdfColors.grey500, fontSize: 11),
        ),
      ];
    }

    // Group expenses by category
    final map = <TransactionCategory, double>{};
    for (final t in transactions.where((t) => t.isExpense)) {
      map[t.category] = (map[t.category] ?? 0) + t.amount;
    }

    // Sort by amount descending
    final sorted = map.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return sorted.map((e) {
      final pct = totalExpense > 0
          ? (e.value / totalExpense * 100).toInt()
          : 0;

      return pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 8),
        child: pw.Row(
          children: [
            // Category name
            pw.SizedBox(
              width: 140,
              child: pw.Text(
                '${Transaction.categoryIcon(e.key)}  ${Transaction.categoryName(e.key)}',
                style: pw.TextStyle(
                  fontSize:   11,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
            pw.SizedBox(width: 10),
            // Progress bar
            pw.Expanded(
              child: pw.Row(
                children: [
                  pw.Flexible(
                    flex: (pct.clamp(0, 100)).toInt(),
                    child: pw.Container(
                      height: 10,
                      decoration:const  pw.BoxDecoration(
                        color:  PdfColor.fromInt(0xFF0D1B6E),
                        borderRadius:  pw.BorderRadius.all(
                          pw.Radius.circular(5),
                        ),
                      ),
                    ),
                  ),
                  pw.Flexible(
                    flex: (100 - pct.clamp(0, 100)).toInt(),
                    child: pw.Container(
                      height: 10,
                      decoration:const  pw.BoxDecoration(
                        color: PdfColors.grey200,
                        borderRadius:  pw.BorderRadius.all(
                          pw.Radius.circular(5),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(width: 10),
            // Percentage
            pw.SizedBox(
              width: 35,
              child: pw.Text(
                '$pct%',
                style:const  pw.TextStyle(
                  fontSize: 10,
                  color:    PdfColors.grey600,
                ),
                textAlign: pw.TextAlign.right,
              ),
            ),
            pw.SizedBox(width: 8),
            // Amount
            pw.SizedBox(
              width: 70,
              child: pw.Text(
                '₹${fmt.format(e.value)}',
                style: pw.TextStyle(
                  fontSize:   11,
                  fontWeight: pw.FontWeight.bold,
                  color:      const PdfColor.fromInt(0xFF0D1B6E),
                ),
                textAlign: pw.TextAlign.right,
              ),
            ),
          ],
        ),
      );
    }).toList();
  }
}