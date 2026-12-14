import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/l10n/app_strings.dart';
import '../../../core/services/pdf_fonts.dart';
import '../domain/entities/overtime_request.dart';

/// Builds the PDF document for an overtime request.
///
/// The PDF contains the same data as the detail card: the request information,
/// the approval block and the attachment names.
class OvertimeDocumentService {
  OvertimeDocumentService._();

  static final OvertimeDocumentService instance = OvertimeDocumentService._();

  static const PdfColor _accent = PdfColor.fromInt(0xFF2F63FF);
  static const PdfColor _ink = PdfColor.fromInt(0xFF0F172A);
  static const PdfColor _muted = PdfColor.fromInt(0xFF64748B);
  static const PdfColor _border = PdfColor.fromInt(0xFFE9EEF6);

  Future<Uint8List> buildDetailPdf(
    OvertimeRequest request, {
    List<OvertimeApproval>? approvals,
    String? employeeName,
  }) async {
    final chain = approvals ?? request.approvals;
    final (regular, medium, bold) = await PdfFonts.load();
    final document = pw.Document();

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(36, 36, 36, 42),
        theme: pw.ThemeData.withFont(base: regular, bold: bold),
        footer: (_) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            '${AppStrings.leavePdfGenerated} '
            '${AppStrings.formatDate(DateTime.now())}',
            style: pw.TextStyle(font: medium, fontSize: 8, color: _muted),
          ),
        ),
        build: (_) => [
          _header(
            title: AppStrings.overtimePdfTitle,
            subtitle: employeeName ?? '',
            medium: medium,
            bold: bold,
          ),
          pw.SizedBox(height: 16),
          pw.Container(
            padding: const pw.EdgeInsets.all(18),
            decoration: pw.BoxDecoration(
              color: PdfColors.white,
              border: pw.Border.all(color: _border),
              borderRadius: pw.BorderRadius.circular(12),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                pw.Center(
                  child: pw.Text(
                    AppStrings.overtimeDetailCardTitle,
                    style: pw.TextStyle(font: bold, fontSize: 18, color: _ink),
                  ),
                ),
                pw.SizedBox(height: 16),
                _sectionTitle(AppStrings.overtimeInfoSection, bold),
                pw.SizedBox(height: 6),
                _infoRow(
                  AppStrings.overtimeDateRowLabel,
                  AppStrings.formatDate(request.date),
                  medium: medium,
                  bold: bold,
                ),
                _infoRow(
                  AppStrings.overtimeAfterScheduleRowLabel,
                  request.afterWorkLabel,
                  medium: medium,
                  bold: bold,
                ),
                _infoRow(
                  AppStrings.overtimeBreakLabel,
                  request.afterBreakLabel,
                  medium: medium,
                  bold: bold,
                ),
                _infoRow(
                  AppStrings.overtimeBeforeScheduleRowLabel,
                  request.beforeWorkLabel,
                  medium: medium,
                  bold: bold,
                ),
                _infoRow(
                  AppStrings.overtimeBreakLabel,
                  request.beforeBreakLabel,
                  medium: medium,
                  bold: bold,
                ),
                _infoRow(
                  AppStrings.overtimeTitleLabel,
                  request.title,
                  medium: medium,
                  bold: bold,
                ),
                _infoRow(
                  AppStrings.overtimeReasonRowLabel,
                  request.reason,
                  medium: medium,
                  bold: bold,
                ),
                pw.SizedBox(height: 14),
                _sectionTitle(AppStrings.overtimeApprovalSection, bold),
                pw.SizedBox(height: 6),
                _approvalBlock(chain, medium: medium, bold: bold),
                if (request.attachments.isNotEmpty) ...[
                  pw.SizedBox(height: 14),
                  _sectionTitle(
                    '${AppStrings.overtimeAttachmentSection} '
                    '${AppStrings.leaveOptional}',
                    bold,
                  ),
                  pw.SizedBox(height: 6),
                  for (final attachment in request.attachments)
                    pw.Padding(
                      padding: const pw.EdgeInsets.only(bottom: 3),
                      child: pw.Text(
                        attachment.sizeLabel.isEmpty
                            ? attachment.name
                            : '${attachment.name} (${attachment.sizeLabel})',
                        style: pw.TextStyle(
                          font: medium,
                          fontSize: 9.5,
                          color: _muted,
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );

    return document.save();
  }

  pw.Widget _header({
    required String title,
    required String subtitle,
    required pw.Font medium,
    required pw.Font bold,
  }) {
    return pw.Container(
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
            title,
            style: pw.TextStyle(
              font: bold,
              fontSize: 18,
              color: PdfColors.white,
              letterSpacing: 0.6,
            ),
          ),
          if (subtitle.isNotEmpty) ...[
            pw.SizedBox(height: 4),
            pw.Text(
              subtitle,
              style: pw.TextStyle(
                font: medium,
                fontSize: 10,
                color: PdfColors.white,
              ),
            ),
          ],
        ],
      ),
    );
  }

  pw.Widget _sectionTitle(String title, pw.Font bold) {
    return pw.Text(
      title,
      style: pw.TextStyle(font: bold, fontSize: 12, color: _ink),
    );
  }

  pw.Widget _infoRow(
    String label,
    String value, {
    required pw.Font medium,
    required pw.Font bold,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 4),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 120,
            child: pw.Text(
              label,
              style: pw.TextStyle(font: medium, fontSize: 9.5, color: _muted),
            ),
          ),
          pw.Text(
            ': ',
            style: pw.TextStyle(font: medium, fontSize: 9.5, color: _muted),
          ),
          pw.Expanded(
            child: pw.Text(
              value,
              style: pw.TextStyle(
                font: bold,
                fontSize: 9.5,
                color: _ink,
                lineSpacing: 3,
              ),
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _approvalBlock(
    List<OvertimeApproval> approvals, {
    required pw.Font medium,
    required pw.Font bold,
  }) {
    if (approvals.isEmpty) {
      return pw.Text(
        AppStrings.leaveApprovalPending,
        style: pw.TextStyle(font: medium, fontSize: 9.5, color: _muted),
      );
    }

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        for (final approval in approvals) ...[
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: pw.Text(
                  '${approval.approverName} : '
                  '${approval.decidedAt == null ? AppStrings.leaveApprovalPending : AppStrings.formatTimeDate(approval.decidedAt!)}',
                  style: pw.TextStyle(font: medium, fontSize: 9.5, color: _ink),
                ),
              ),
              pw.SizedBox(width: 12),
              _statusPill(approval.status, bold),
            ],
          ),
          pw.SizedBox(height: 8),
        ],
      ],
    );
  }

  pw.Widget _statusPill(OvertimeStatus status, pw.Font bold) {
    final (background, foreground) = switch (status) {
      OvertimeStatus.approved => (
        const PdfColor.fromInt(0xFFEAF8F4),
        const PdfColor.fromInt(0xFF209B8E),
      ),
      OvertimeStatus.rejected => (
        const PdfColor.fromInt(0xFFFFE7E7),
        const PdfColor.fromInt(0xFFEF4444),
      ),
      OvertimeStatus.pending => (
        const PdfColor.fromInt(0xFFFFF4E5),
        const PdfColor.fromInt(0xFFC97A00),
      ),
      OvertimeStatus.cancelled => (
        const PdfColor.fromInt(0xFFF1F5F9),
        const PdfColor.fromInt(0xFF64748B),
      ),
    };

    final label = switch (status) {
      OvertimeStatus.approved => AppStrings.leaveStatusApproved,
      OvertimeStatus.rejected => AppStrings.leaveStatusRejected,
      OvertimeStatus.pending => AppStrings.leaveStatusPending,
      OvertimeStatus.cancelled => AppStrings.leaveStatusCancelled,
    };

    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: pw.BoxDecoration(
        color: background,
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Text(
        label,
        style: pw.TextStyle(font: bold, fontSize: 8.5, color: foreground),
      ),
    );
  }
}
