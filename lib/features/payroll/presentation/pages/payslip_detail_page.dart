import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/services/document_saver.dart';
import '../../../../core/widgets/app_page_header.dart';
import '../../../profile/presentation/state/profile_controller.dart';
import '../../domain/entities/payslip.dart';
import '../../payroll_providers.dart';
import '../../services/payslip_document_service.dart';

/// Width of the base label column used by total rows, clamped between these
/// bounds. A section with longer labels may grow its own column.
const double _minLabelColumnWidth = 118;
const double _labelGap = 14;

/// Indent of the labels grouped under a section heading such as `Tunjangan`.
const double _labelIndent = 14;

/// Space between `Rp.` and the value, so the prefix never touches the digits.
const double _rpValueGap = 6;

/// Smallest space kept between the colon and the `Rp.` column.
const double _minColonToAmountGap = 8;

/// Inset of the amount's last digit from the card's content edge, shared by the
/// rows and the net-total box so every monetary unit ends on one line.
const double _amountRightInset = 12;

/// Horizontal padding inside the net-total box, so its `Rp.` column can be
/// placed on the same line as the table's.
const double _netTotalInset = 12;

/// Column positions for one table section. The amount block is shared by every
/// section, so `Rp.` and the value start on the same x everywhere; only the
/// label/colon column changes per section.
class _PayslipColumns {
  const _PayslipColumns({
    required this.labelWidth,
    required this.rpWidth,
    required this.valueWidth,
  });

  /// From the card content edge to the colon.
  final double labelWidth;

  /// Width reserved for `Rp.`, measured across both row weights, so the prefix
  /// starts on the same x everywhere.
  final double rpWidth;

  /// Width of the widest value, including the net total. Every row and the
  /// net-total box reserve this width, so their amount blocks share one start.
  final double valueWidth;
}

/// Base column used by every total row, plus one column per section.
///
/// The mock keeps the totals on the same narrow column as the shortest
/// section, while a section with a long label such as `BPJS Ketenagakerjaan`
/// pushes only its own rows to the right.
class _PayslipLayout {
  const _PayslipLayout({required this.base, required this.sections});

  final _PayslipColumns base;
  final List<_PayslipColumns> sections;
}

/// Measures the labels and the amount block once, so every row shares the same
/// amount start while each section aligns its own colon.
_PayslipLayout _measureLayout(
  BuildContext context, {
  required double contentWidth,
  required List<PayslipSection> sections,
  required int netAmount,
}) {
  final base = DefaultTextStyle.of(context).style;

  double measure(String text, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: base.merge(style)),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    return painter.width;
  }

  var widestValue = 0.0;
  for (final section in sections) {
    for (final line in section.lines) {
      if (line.isHeading) continue;
      final width = measure(
        AppStrings.formatAmount(line.amount),
        _valueStyle(isTotal: false),
      );
      if (width > widestValue) widestValue = width;
    }
    final totalWidth = measure(
      AppStrings.formatAmount(section.total),
      _valueStyle(isTotal: true),
    );
    if (totalWidth > widestValue) widestValue = totalWidth;
  }
  final netWidth = measure(
    AppStrings.formatAmount(netAmount),
    _valueStyle(isTotal: true),
  );
  if (netWidth > widestValue) widestValue = netWidth;

  final colonWidth = measure(':', _labelStyle(isTotal: false));
  final rpWidth = [
    measure('Rp.', _valueStyle(isTotal: false)),
    measure('Rp.', _valueStyle(isTotal: true)),
  ].reduce((a, b) => a > b ? a : b);

  // Keep the whole amount block on the right; the label column may then grow
  // only until it meets the colon-to-Rp gap.
  final amountBlockWidth = rpWidth + _rpValueGap + widestValue;
  final rpStart = contentWidth - _amountRightInset - amountBlockWidth;
  final maxLabelWidth = rpStart - colonWidth - _minColonToAmountGap;

  var baseLabelWidth = measure(
    AppStrings.payslipTotal,
    _labelStyle(isTotal: true),
  );
  baseLabelWidth += _labelGap;
  if (baseLabelWidth < _minLabelColumnWidth) {
    baseLabelWidth = _minLabelColumnWidth;
  }
  if (baseLabelWidth > maxLabelWidth) baseLabelWidth = maxLabelWidth;
  if (baseLabelWidth < 0) baseLabelWidth = 0;

  final sectionColumns = <_PayslipColumns>[];
  for (final section in sections) {
    var widestLabel = 0.0;
    for (final line in section.lines) {
      if (line.isHeading) continue;
      final width = measure(line.label, _labelStyle(isTotal: false));
      final total = width + (line.indent ? _labelIndent : 0);
      if (total > widestLabel) widestLabel = total;
    }

    var labelWidth = widestLabel + _labelGap;
    if (labelWidth < baseLabelWidth) labelWidth = baseLabelWidth;
    if (labelWidth > maxLabelWidth) labelWidth = maxLabelWidth;
    if (labelWidth < 0) labelWidth = 0;

    sectionColumns.add(
      _PayslipColumns(
        labelWidth: labelWidth,
        rpWidth: rpWidth,
        valueWidth: widestValue,
      ),
    );
  }

  return _PayslipLayout(
    base: _PayslipColumns(
      labelWidth: baseLabelWidth,
      rpWidth: rpWidth,
      valueWidth: widestValue,
    ),
    sections: sectionColumns,
  );
}

/// Detail view for one payslip.
///
/// The card mirrors the mock: slip code, centered title and employee name, the
/// earnings and deductions sections, and the highlighted net amount. Download
/// builds a PDF with the same data.
class PayslipDetailPage extends ConsumerStatefulWidget {
  const PayslipDetailPage({required this.id, super.key});

  final String id;

  @override
  ConsumerState<PayslipDetailPage> createState() => _PayslipDetailPageState();
}

class _PayslipDetailPageState extends ConsumerState<PayslipDetailPage> {
  bool _downloading = false;

  Payslip? get _payslip => ref.read(payslipDetailProvider(widget.id)).value;

  /// `Nama lengkap` from Informasi pribadi, with the slip's own name only as a
  /// last resort when the profile is blank.
  String _employeeName(Payslip payslip, String profileName) {
    if (profileName.isNotEmpty) return profileName;

    final fallback = payslip.employeeName?.trim();
    if (fallback != null && fallback.isNotEmpty) return fallback;

    return AppStrings.unknownValue;
  }

  Future<void> _download() async {
    final payslip = _payslip;
    if (payslip == null || _downloading) return;
    setState(() => _downloading = true);

    try {
      final bytes = await PayslipDocumentService.instance.buildPdf(
        payslip,
        employeeName: _employeeName(payslip, ref.read(profileFullNameProvider)),
      );
      final saved = await DocumentSaver.instance.save(
        bytes: bytes,
        name: 'Slip_Gaji_${payslip.id}',
        extension: 'pdf',
      );
      if (!mounted) return;
      _showMessage(
        saved == null
            ? AppStrings.leaveDownloadFailed
            : AppStrings.leaveDownloadSuccess,
      );
    } on Object {
      if (mounted) _showMessage(AppStrings.leaveDownloadFailed);
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final payslipAsync = ref.watch(payslipDetailProvider(widget.id));
    final profileName = ref.watch(profileFullNameProvider);
    const notFound = Center(
      child: Text(
        AppStrings.payslipNotFound,
        style: TextStyle(fontSize: 13, color: AppPalette.muted),
      ),
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Column(
          children: [
            AppPageHeader(
              title: AppStrings.payslipDetailTitle,
              subtitle: AppStrings.payslipDetailSubtitle,
              topInset: topInset,
              subtitleIndent: false,
              onBack: () => _back(context),
            ),
            Expanded(
              child: payslipAsync.when(
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (_, _) => notFound,
                data: (payslip) => payslip == null
                    ? notFound
                    : SafeArea(
                        top: false,
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
                          children: [
                            _PayslipCard(
                              payslip: payslip,
                              employeeName: _employeeName(payslip, profileName),
                            ),
                            const SizedBox(height: 21),
                            _DownloadButton(
                              isDownloading: _downloading,
                              onPressed: _download,
                            ),
                          ],
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.payslip);
    }
  }
}

class _PayslipCard extends StatelessWidget {
  const _PayslipCard({required this.payslip, required this.employeeName});

  final Payslip payslip;
  final String employeeName;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(21, 21, 21, 26),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppPalette.cardBorder),
        boxShadow: AppPalette.softShadow,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final layout = _measureLayout(
            context,
            contentWidth: constraints.maxWidth,
            sections: payslip.sections,
            netAmount: payslip.netAmount,
          );

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  payslip.id,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                    height: 1.2,
                    color: AppPalette.faint,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                AppStrings.payslipPageTitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                  color: AppPalette.ink,
                ),
              ),
              const SizedBox(height: 9),
              Text(
                employeeName,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  height: 1.2,
                  color: AppPalette.muted,
                ),
              ),
              const SizedBox(height: 20),
              _PayslipSectionsTable(sections: payslip.sections, layout: layout),
              const SizedBox(height: 26),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: _netTotalInset,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: AppPalette.infoSurface,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        AppStrings.payslipNetTotal,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _netTotalLabelStyle,
                      ),
                    ),
                    SizedBox(
                      width: layout.base.rpWidth,
                      child: const Align(
                        alignment: Alignment.centerLeft,
                        child: Text('Rp.', style: _netTotalValueStyle),
                      ),
                    ),
                    const SizedBox(width: _rpValueGap),
                    SizedBox(
                      width: layout.base.valueWidth,
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Text(
                            AppStrings.formatAmount(payslip.netAmount),
                            maxLines: 1,
                            softWrap: false,
                            style: _netTotalValueStyle,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PayslipSectionsTable extends StatelessWidget {
  const _PayslipSectionsTable({required this.sections, required this.layout});

  final List<PayslipSection> sections;
  final _PayslipLayout layout;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var index = 0; index < sections.length; index++) ...[
          if (index > 0) const SizedBox(height: 13),
          Text(
            sections[index].title,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              height: 1.2,
              color: AppPalette.ink,
            ),
          ),
          const SizedBox(height: 4),
          for (final line in sections[index].lines)
            if (line.isHeading)
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 5),
                child: Text(
                  line.label,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    height: 1.2,
                    color: AppPalette.ink,
                  ),
                ),
              )
            else
              _PayslipRow(
                label: line.label,
                amount: line.amount,
                indent: line.indent,
                columns: layout.sections[index],
              ),
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Divider(height: 1, color: AppPalette.cardBorder),
          ),
          _PayslipRow(
            label: AppStrings.payslipTotal,
            amount: sections[index].total,
            isTotal: true,
            topPadding: 6,
            columns: layout.base,
          ),
          // Mirror of the line above, so every total sits between two rules
          // like the mock (30 dp between them).
          const Padding(
            padding: EdgeInsets.only(top: 7),
            child: Divider(height: 1, color: AppPalette.cardBorder),
          ),
        ],
      ],
    );
  }
}

TextStyle _labelStyle({required bool isTotal}) {
  return TextStyle(
    fontSize: isTotal ? 12.5 : 12,
    fontWeight: isTotal ? FontWeight.w700 : FontWeight.w500,
    height: 1.2,
    color: isTotal ? AppPalette.ink : AppPalette.muted,
  );
}

/// Amount style: tabular figures give every digit the same advance width, so a
/// Amount style: tabular figures keep every digit the same width; the value is
/// left-aligned at the shared amount start so `50.000`, `250.000` and
/// `7,000,000` all begin on the same x.
TextStyle _valueStyle({required bool isTotal}) {
  return _labelStyle(isTotal: isTotal)
      .copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
}

const _netTotalLabelStyle = TextStyle(
  fontSize: 12.5,
  fontWeight: FontWeight.w600,
  height: 1.2,
  color: AppPalette.accent,
);

/// The `Rp.` prefix uses the same tabular figures so its width and position stay
/// identical on every row and in the net-total box.
const _netTotalValueStyle = TextStyle(
  fontSize: 12.5,
  fontWeight: FontWeight.w700,
  height: 1.2,
  color: AppPalette.accent,
  fontFeatures: [FontFeature.tabularFigures()],
);

/// Label, `:` and the amount block: `Rp.` then the left-aligned value.
///
/// Each section has its own label-column width, so a long label such as
/// `BPJS Ketenagakerjaan` moves only that section's colon. Total rows use the
/// shorter base column. `Rp.` and the value are separate widgets: the prefix
/// and the value start at the same x on every row, and the value is left-aligned
/// so the first digit lines up across sections. Long values shrink instead of
/// pushing that line out.
class _PayslipRow extends StatelessWidget {
  const _PayslipRow({
    required this.label,
    required this.amount,
    required this.columns,
    this.indent = false,
    this.isTotal = false,
    this.topPadding = 4,
  });

  final String label;
  final int amount;
  final _PayslipColumns columns;
  final bool indent;
  final bool isTotal;
  final double topPadding;

  @override
  Widget build(BuildContext context) {
    final labelStyle = _labelStyle(isTotal: isTotal);
    final valueStyle = _valueStyle(isTotal: isTotal);

    return Padding(
      padding: EdgeInsets.only(top: topPadding, bottom: isTotal ? 2 : 4),
      child: Row(
        children: [
          SizedBox(
            width: columns.labelWidth,
            child: Padding(
              padding: EdgeInsets.only(left: indent ? _labelIndent : 0),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: labelStyle,
              ),
            ),
          ),
          Text(':', style: labelStyle),
          const Expanded(child: SizedBox()),
          SizedBox(
            width: columns.rpWidth,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Rp.', style: valueStyle),
            ),
          ),
          const SizedBox(width: _rpValueGap),
          SizedBox(
            width: columns.valueWidth,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                AppStrings.formatAmount(amount),
                maxLines: 1,
                softWrap: false,
                style: valueStyle,
              ),
            ),
          ),
          const SizedBox(width: _amountRightInset),
        ],
      ),
    );
  }
}

class _DownloadButton extends StatelessWidget {
  const _DownloadButton({required this.isDownloading, required this.onPressed});

  final bool isDownloading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: FilledButton(
        onPressed: isDownloading ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: AppPalette.accent,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: Theme.of(context).textTheme.labelLarge
              ?.copyWith(fontSize: 15),
        ),
        child: isDownloading
            ? const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Text(AppStrings.payslipDownload),
      ),
    );
  }
}
