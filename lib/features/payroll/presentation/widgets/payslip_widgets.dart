import 'package:flutter/material.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/month_year_field.dart';
import '../../domain/entities/payslip.dart';

/// Two month-year fields above the payslip history.
///
/// Both are labelled `Bulan tahun` like the mock and act as an inclusive
/// period: the left field is the start month, the right one the end month.
class PayslipFilterBar extends StatelessWidget {
  const PayslipFilterBar({
    required this.start,
    required this.end,
    required this.onStartTap,
    required this.onEndTap,
    super.key,
  });

  final DateTime start;
  final DateTime end;
  final VoidCallback onStartTap;
  final VoidCallback onEndTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: MonthYearField(
            label: AppStrings.payslipMonthFilter,
            month: start,
            onTap: onStartTap,
          ),
        ),
        const SizedBox(width: 20),
        Expanded(
          child: MonthYearField(
            label: AppStrings.payslipMonthFilter,
            month: end,
            onTap: onEndTap,
          ),
        ),
      ],
    );
  }
}

/// One payslip row with a left accent, code, amount, date and status pill.
///
/// The accent is a short rounded bar inset from the card edge, as in the mock;
/// the text starts further right than the bar so the two never touch.
class PayslipCard extends StatelessWidget {
  const PayslipCard({required this.payslip, required this.onTap, super.key});

  final Payslip payslip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppPalette.cardBorder),
        boxShadow: AppPalette.softShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 3,
                  margin: const EdgeInsets.symmetric(vertical: 11),
                  decoration: BoxDecoration(
                    color: AppPalette.accent,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(34, 21, 16, 21),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      payslip.id,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500,
                                        color: AppPalette.faint,
                                      ),
                                    ),
                                  ),
                                  PayslipStatusPill(status: payslip.status),
                                ],
                              ),
                              Text(
                                AppStrings.formatRupiah(payslip.netAmount),
                                style: const TextStyle(
                                  fontSize: 19.5,
                                  fontWeight: FontWeight.w700,
                                  height: 1.2,
                                  color: AppPalette.ink,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                AppStrings.formatDate(payslip.issuedAt),
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  height: 1.2,
                                  color: AppPalette.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: AppPalette.muted,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class PayslipStatusPill extends StatelessWidget {
  const PayslipStatusPill({required this.status, super.key});

  final PayslipStatus status;

  static const Color _receivedSurface = Color(0xFFEAF8F4);
  static const Color _receivedInk = Color(0xFF209B8E);

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (status) {
      PayslipStatus.received => (_receivedSurface, _receivedInk),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        AppStrings.payslipStatusReceived,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: foreground,
        ),
      ),
    );
  }
}
