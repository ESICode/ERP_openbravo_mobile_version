/// Status shown on a payslip card.
enum PayslipStatus { received }

/// One amount line inside a payslip section.
///
/// [isHeading] renders a sub-heading such as `Tunjangan` with no amount.
/// [indent] shifts the label right for lines grouped under that heading.
class PayslipLine {
  const PayslipLine({
    required this.label,
    this.amount = 0,
    this.indent = false,
    this.isHeading = false,
  });

  final String label;
  final int amount;
  final bool indent;
  final bool isHeading;
}

/// A group of lines (`Pendapatan` or `Potongan`) and its subtotal.
class PayslipSection {
  const PayslipSection({
    required this.title,
    required this.lines,
    required this.total,
  });

  final String title;
  final List<PayslipLine> lines;
  final int total;
}

/// One monthly payslip.
///
/// There is no payroll endpoint yet, so the pages read the per-account SQLite
/// `payslips` table. A server-backed version only needs to replace how rows are
/// written into that table.
class Payslip {
  const Payslip({
    required this.id,
    required this.issuedAt,
    required this.netAmount,
    required this.status,
    required this.sections,
    this.employeeName,
  });

  final String id;
  final DateTime issuedAt;
  final int netAmount;
  final PayslipStatus status;
  final List<PayslipSection> sections;

  /// Name printed on the payslip; the signed-in user's name is used first.
  final String? employeeName;

  /// First section is earnings, so its subtotal is the gross amount.
  int get grossAmount => sections.isEmpty ? 0 : sections.first.total;

  /// Last section is deductions.
  int get deductionAmount => sections.isEmpty ? 0 : sections.last.total;
}
