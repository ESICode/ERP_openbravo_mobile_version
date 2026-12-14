import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/l10n/app_strings.dart';
import '../../../core/services/pdf_fonts.dart';
import '../domain/entities/payslip.dart';

/// Builds the payslip PDF shown by the Download button.
class PayslipDocumentService {
  PayslipDocumentService._();

  static final PayslipDocumentService instance = PayslipDocumentService._();

  static const PdfColor _accent = PdfColor.fromInt(0xFF2F63FF);
  static const PdfColor _ink = PdfColor.fromInt(0xFF0F172A);
  static const PdfColor _muted = PdfColor.fromInt(0xFF64748B);
  static const PdfColor _border = PdfColor.fromInt(0xFFE9EEF6);
  static const PdfColor _surface = PdfColor.fromInt(0xFFEEF4FF);

  /// Matches the in-app table prefix (`Rp.` with a period).
  static String _rupiah(int amount) => 'Rp. ${AppStrings.formatAmount(amount)}';

  Future<Uint8List> buildPdf(
    Payslip payslip, {
    required String employeeName,
  }) async {
    final (regular, medium, bold) = await PdfFonts.load();
    final document = pw.Document();

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(36, 36, 36, 42),
        theme: pw.ThemeData.withFont(base: regular, bold: bold),
        build: (context) => [
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(18),
            decoration: pw.BoxDecoration(
              color: _accent,
              borderRadius: pw.BorderRadius.circular(12),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'SLIP GAJI',
                  style: pw.TextStyle(
                    font: bold,
                    fontSize: 16,
                    color: PdfColors.white,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  employeeName,
                  style: pw.TextStyle(
                    font: medium,
                    fontSize: 10.5,
                    color: PdfColors.white,
                  ),
                ),
                pw.SizedBox(height: 6),
                pw.Text(
                  '${payslip.id}  •  '
                  '${AppStrings.formatDate(payslip.issuedAt)}',
                  style: pw.TextStyle(
                    font: regular,
                    fontSize: 9,
                    color: PdfColors.white,
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 18),
          for (final section in payslip.sections) ...[
            pw.Text(
              section.title,
              style: pw.TextStyle(font: bold, fontSize: 11, color: _ink),
            ),
            pw.SizedBox(height: 6),
            for (final line in section.lines)
              if (line.isHeading)
                pw.Padding(
                  padding: const pw.EdgeInsets.only(top: 3, bottom: 3),
                  child: pw.Text(
                    line.label,
                    style: pw.TextStyle(
                      font: bold,
                      fontSize: 9.5,
                      color: _muted,
                    ),
                  ),
                )
              else
                _row(
                  label: line.label,
                  amount: _rupiah(line.amount),
                  regular: regular,
                  medium: medium,
                  bold: bold,
                  indent: line.indent,
                ),
            pw.SizedBox(height: 4),
            pw.Divider(color: _border, thickness: 0.8, height: 12),
            _row(
              label: AppStrings.payslipTotal,
              amount: _rupiah(section.total),
              regular: regular,
              medium: medium,
              bold: bold,
              isTotal: true,
            ),
            pw.SizedBox(height: 16),
          ],
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            decoration: pw.BoxDecoration(
              color: _surface,
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  AppStrings.payslipNetTotal,
                  style: pw.TextStyle(
                    font: bold,
                    fontSize: 10.5,
                    color: _accent,
                  ),
                ),
                pw.Text(
                  _rupiah(payslip.netAmount),
                  style: pw.TextStyle(
                    font: bold,
                    fontSize: 10.5,
                    color: _accent,
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 18),
          pw.Text(
            '${AppStrings.leavePdfGenerated} '
            '${AppStrings.formatDate(DateTime.now())}',
            style: pw.TextStyle(font: regular, fontSize: 8.5, color: _muted),
          ),
        ],
      ),
    );

    return document.save();
  }

  pw.Widget _row({
    required String label,
    required String amount,
    required pw.Font regular,
    required pw.Font medium,
    required pw.Font bold,
    bool indent = false,
    bool isTotal = false,
  }) {
    final labelStyle = pw.TextStyle(
      font: isTotal ? bold : regular,
      fontSize: isTotal ? 10 : 9.5,
      color: isTotal ? _ink : _muted,
    );
    final amountStyle = pw.TextStyle(
      font: isTotal ? bold : medium,
      fontSize: isTotal ? 10 : 9.5,
      color: _ink,
    );

    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 3),
      child: pw.Row(
        children: [
          pw.Expanded(
            flex: 3,
            child: pw.Padding(
              padding: pw.EdgeInsets.only(left: indent ? 14 : 0),
              child: pw.Text(label, style: labelStyle),
            ),
          ),
          pw.Text(':', style: labelStyle),
          pw.SizedBox(width: 10),
          pw.Expanded(
            flex: 2,
            child: pw.Text(
              amount,
              textAlign: pw.TextAlign.right,
              style: amountStyle,
            ),
          ),
        ],
      ),
    );
  }
}
