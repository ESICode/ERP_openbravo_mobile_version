import '../domain/entities/payslip.dart';

/// Dummy payroll rows used until the middleware exposes a payslip endpoint.
///
/// The figures mirror the product mock-up so the history, detail and generated
/// PDF can be exercised end to end without inventing a backend contract.
abstract final class PayslipFixtures {
  static final List<Payslip> payslips = [
    Payslip(
      id: 'SLP-2026-10-2601002',
      issuedAt: DateTime(2026, 11, 25),
      netAmount: 7850000,
      status: PayslipStatus.received,
      employeeName: 'Syelly Nawilna Imroatush Sholikha',
      sections: const [
        PayslipSection(
          title: 'Pendapatan',
          total: 8250000,
          lines: [
            PayslipLine(label: 'Gaji Pokok', amount: 7000000),
            PayslipLine(label: 'Tunjangan', isHeading: true),
            PayslipLine(label: 'Komunikasi', amount: 1000000, indent: true),
            PayslipLine(label: 'Lembur', amount: 250000),
          ],
        ),
        PayslipSection(
          title: 'Potongan',
          total: 400000,
          lines: [
            PayslipLine(
              label: 'BPJS Ketenagakerjaan',
              amount: 200000,
              indent: true,
            ),
            PayslipLine(label: 'BPJS Kesehatan', amount: 125000, indent: true),
            PayslipLine(label: 'PPN', amount: 75000, indent: true),
          ],
        ),
      ],
    ),
  ];

  static Payslip? findById(String id) {
    for (final payslip in payslips) {
      if (payslip.id == id) return payslip;
    }
    return null;
  }
}
