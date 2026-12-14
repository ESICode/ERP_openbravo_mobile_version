import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/l10n/app_strings.dart';
import '../../../core/services/document_saver.dart';
import '../../../core/services/pdf_fonts.dart';
import '../domain/entities/leave_request.dart';

/// Builds and saves the PDF documents for the leave flow.
///
/// The detail-card PDF contains the same data as the on-screen card. A document
/// picked by the user or served by the middleware is saved with its original
/// bytes instead.
class LeaveDocumentService {
  LeaveDocumentService._();

  static final LeaveDocumentService instance = LeaveDocumentService._();

  static const PdfColor _accent = PdfColor.fromInt(0xFF2F63FF);
  static const PdfColor _ink = PdfColor.fromInt(0xFF0F172A);
  static const PdfColor _muted = PdfColor.fromInt(0xFF64748B);
  static const PdfColor _border = PdfColor.fromInt(0xFFE9EEF6);

  Future<Uint8List> buildDetailPdf(
    LeaveRequest request, {
    String? employeeName,
  }) async {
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
            title: AppStrings.leavePdfTitle,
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
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Expanded(
                      child: pw.Text(
                        request.title,
                        style: pw.TextStyle(
                          font: bold,
                          fontSize: 17,
                          color: _ink,
                        ),
                      ),
                    ),
                    pw.SizedBox(width: 12),
                    pw.Text(
                      AppStrings.formatDate(request.submittedAt),
                      style: pw.TextStyle(
                        font: medium,
                        fontSize: 9,
                        color: _muted,
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 14),
                pw.Divider(color: _border, height: 1),
                pw.SizedBox(height: 12),
                _sectionTitle(AppStrings.leaveInfoSection, bold),
                pw.SizedBox(height: 6),
                _infoRow(
                  AppStrings.leaveStartDateLabel,
                  AppStrings.formatDate(request.startDate),
                  medium: medium,
                  bold: bold,
                ),
                _infoRow(
                  AppStrings.leaveEndDateLabel,
                  AppStrings.formatDate(request.endDate),
                  medium: medium,
                  bold: bold,
                ),
                _infoRow(
                  AppStrings.leaveTotalDaysLabel,
                  '${request.totalDays} ${AppStrings.leaveDaysUnit}',
                  medium: medium,
                  bold: bold,
                ),
                _infoRow(
                  AppStrings.leaveDelegationLabel,
                  request.hasDelegation
                      ? request.delegation!
                      : AppStrings.leaveDelegationEmpty,
                  medium: medium,
                  bold: bold,
                ),
                _infoRow(
                  AppStrings.leaveReasonLabel,
                  request.reason,
                  medium: medium,
                  bold: bold,
                ),
                pw.SizedBox(height: 14),
                pw.Divider(color: _border, height: 1),
                pw.SizedBox(height: 12),
                _sectionTitle(AppStrings.leaveApprovalSection, bold),
                pw.SizedBox(height: 8),
                _approvalBlock(
                  request,
                  regular: regular,
                  medium: medium,
                  bold: bold,
                ),
                if (request.allAttachments.isNotEmpty) ...[
                  pw.SizedBox(height: 14),
                  pw.Divider(color: _border, height: 1),
                  pw.SizedBox(height: 12),
                  _sectionTitle(AppStrings.leaveAttachmentSection, bold),
                  pw.SizedBox(height: 6),
                  for (final attachment in request.allAttachments)
                    pw.Padding(
                      padding: const pw.EdgeInsets.only(bottom: 3),
                      child: pw.Text(
                        attachment.sizeLabel.isEmpty
                            ? attachment.name
                            : '${attachment.name} (${attachment.sizeLabel})',
                        style: pw.TextStyle(
                          font: medium,
                          fontSize: 9.5,
                          color: _ink,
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

  /// Saves [bytes] and returns the saved path or content URI.
  Future<String?> saveDocument({
    required Uint8List bytes,
    required String name,
    required String extension,
  }) {
    return DocumentSaver.instance.save(
      bytes: bytes,
      name: name,
      extension: extension,
    );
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
    LeaveRequest request, {
    required pw.Font regular,
    required pw.Font medium,
    required pw.Font bold,
  }) {
    final approvals = request.approvals;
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
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      '${approval.approverName} : '
                      '${approval.decidedAt == null ? AppStrings.leaveApprovalPending : AppStrings.formatTimeDate(approval.decidedAt!)}',
                      style: pw.TextStyle(
                        font: medium,
                        fontSize: 9.5,
                        color: _ink,
                      ),
                    ),
                    if (approval.note != null) ...[
                      pw.SizedBox(height: 3),
                      pw.Text(
                        approval.note!,
                        style: pw.TextStyle(
                          font: regular,
                          fontSize: 9,
                          color: _muted,
                          lineSpacing: 3,
                        ),
                      ),
                    ],
                  ],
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

  pw.Widget _statusPill(LeaveStatus status, pw.Font bold) {
    final (background, foreground) = switch (status) {
      LeaveStatus.approved => (
        const PdfColor.fromInt(0xFFE7F7EE),
        const PdfColor.fromInt(0xFF17A05A),
      ),
      LeaveStatus.rejected => (
        const PdfColor.fromInt(0xFFFFE7E7),
        const PdfColor.fromInt(0xFFEF4444),
      ),
      LeaveStatus.pending => (
        const PdfColor.fromInt(0xFFFFF4E4),
        const PdfColor.fromInt(0xFFD98A1F),
      ),
      LeaveStatus.cancelled => (
        const PdfColor.fromInt(0xFFF1F5F9),
        const PdfColor.fromInt(0xFF64748B),
      ),
    };

    final label = switch (status) {
      LeaveStatus.approved => AppStrings.leaveStatusApproved,
      LeaveStatus.rejected => AppStrings.leaveStatusRejected,
      LeaveStatus.pending => AppStrings.leaveStatusPending,
      LeaveStatus.cancelled => AppStrings.leaveStatusCancelled,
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
