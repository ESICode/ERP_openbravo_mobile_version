import 'package:flutter/material.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/month_year_field.dart';
import '../../../../core/widgets/month_year_picker.dart';
import '../../domain/entities/opportunity.dart';

/// Status options in the opportunity filter, where [all] means no filter.
enum OpportunityStatusFilter { all, won, inProgress, cancelled }

extension OpportunityStatusFilterX on OpportunityStatusFilter {
  OpportunityStatus? get status => switch (this) {
    OpportunityStatusFilter.all => null,
    OpportunityStatusFilter.won => OpportunityStatus.won,
    OpportunityStatusFilter.inProgress => OpportunityStatus.inProgress,
    OpportunityStatusFilter.cancelled => OpportunityStatus.cancelled,
  };

  String get label => switch (this) {
    OpportunityStatusFilter.all => AppStrings.opportunityStatusAll,
    OpportunityStatusFilter.won => AppStrings.opportunityStatusWon,
    OpportunityStatusFilter.inProgress =>
      AppStrings.opportunityStatusInProgress,
    OpportunityStatusFilter.cancelled => AppStrings.opportunityStatusCancelled,
  };
}

extension OpportunityStatusX on OpportunityStatus {
  String get label => switch (this) {
    OpportunityStatus.draft => AppStrings.opportunityStatusDraft,
    OpportunityStatus.inProgress => AppStrings.opportunityStatusInProgress,
    OpportunityStatus.won => AppStrings.opportunityStatusWon,
    OpportunityStatus.cancelled => AppStrings.opportunityStatusCancelled,
  };

  Color get background => switch (this) {
    OpportunityStatus.draft => const Color(0xFFF1F5F9),
    OpportunityStatus.inProgress => AppPalette.infoSurface,
    OpportunityStatus.won => const Color(0xFFE3F6F3),
    OpportunityStatus.cancelled => AppPalette.dangerSurface,
  };

  Color get foreground => switch (this) {
    OpportunityStatus.draft => AppPalette.muted,
    OpportunityStatus.inProgress => AppPalette.accent,
    OpportunityStatus.won => const Color(0xFF1FA79B),
    OpportunityStatus.cancelled => AppPalette.danger,
  };
}

/// Small rounded label in the top-right corner of an [OpportunityCard].
class OpportunityStatusPill extends StatelessWidget {
  const OpportunityStatusPill({required this.status, super.key});

  final OpportunityStatus status;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: status.background,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: status.foreground,
        ),
      ),
    );
  }
}

/// One row of the "Riwayat peluang" list.
class OpportunityCard extends StatelessWidget {
  const OpportunityCard({required this.opportunity, this.onTap, super.key});

  final Opportunity opportunity;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppPalette.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    opportunity.code,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0.2,
                      color: AppPalette.faint,
                    ),
                  ),
                  const Spacer(),
                  OpportunityStatusPill(status: opportunity.status),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          opportunity.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: AppPalette.ink,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          opportunity.partnerName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppPalette.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (onTap != null) ...[
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 22,
                      color: AppPalette.faint,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 14),
              const Divider(height: 1, thickness: 1, color: Color(0xFFEFF3F9)),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          AppStrings.opportunityEstimatedRevenue,
                          style: TextStyle(
                            fontSize: 11,
                            color: AppPalette.faint,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Rp${AppStrings.formatAmount(opportunity.estimatedRevenue)}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppPalette.accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text(
                        AppStrings.opportunityCreated,
                        style: TextStyle(fontSize: 11, color: AppPalette.faint),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        AppStrings.formatDateShort(opportunity.createdAt),
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppPalette.muted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Search box at the top of the history list.
class OpportunitySearchInput extends StatelessWidget {
  const OpportunitySearchInput({
    required this.controller,
    required this.onChanged,
    super.key,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      style: const TextStyle(fontSize: 13.5, color: AppPalette.ink),
      decoration: InputDecoration(
        hintText: AppStrings.opportunitySearchHint,
        hintStyle: const TextStyle(fontSize: 13.5, color: AppPalette.faint),
        prefixIcon: const Icon(
          Icons.search_rounded,
          size: 20,
          color: AppPalette.muted,
        ),
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        contentPadding: const EdgeInsets.symmetric(vertical: 13),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppPalette.cardBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppPalette.accent),
        ),
      ),
    );
  }
}

/// Status and period filters above the history cards.
class OpportunityFilterBar extends StatelessWidget {
  const OpportunityFilterBar({
    required this.status,
    required this.month,
    required this.onStatusChanged,
    required this.onMonthChanged,
    super.key,
  });

  final OpportunityStatusFilter status;
  final DateTime month;
  final ValueChanged<OpportunityStatusFilter> onStatusChanged;
  final ValueChanged<DateTime> onMonthChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 4,
          child: _FilterColumn(
            label: AppStrings.opportunityStatusFilter,
            child: PopupMenuButton<OpportunityStatusFilter>(
              initialValue: status,
              onSelected: onStatusChanged,
              position: PopupMenuPosition.under,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              itemBuilder: (context) => [
                for (final filter in OpportunityStatusFilter.values)
                  PopupMenuItem(value: filter, child: Text(filter.label)),
              ],
              child: _FilterBox(display: status.label),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 5,
          child: _FilterColumn(
            label: AppStrings.opportunityPeriodFilter,
            child: MonthYearField(
              month: month,
              onTap: () async {
                final picked = await showMonthYearPicker(
                  context: context,
                  initial: month,
                );
                if (picked != null) onMonthChanged(picked);
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _FilterColumn extends StatelessWidget {
  const _FilterColumn({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: AppPalette.faint,
          ),
        ),
        const SizedBox(height: 7),
        child,
      ],
    );
  }
}

class _FilterBox extends StatelessWidget {
  const _FilterBox({required this.display});

  final String display;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppPalette.fieldBorder),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              display,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppPalette.ink,
              ),
            ),
          ),
          const SizedBox(width: 8),
          const Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 18,
            color: AppPalette.muted,
          ),
        ],
      ),
    );
  }
}
