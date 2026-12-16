import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/app_page_header.dart';
import '../../domain/entities/opportunity.dart';
import '../../opportunity_providers.dart';
import '../widgets/opportunity_task_widgets.dart';
import '../widgets/opportunity_widgets.dart';

/// Read-only detail of one opportunity and the tasks filed under it.
class OpportunityDetailPage extends ConsumerWidget {
  const OpportunityDetailPage({required this.id, super.key});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final topInset = MediaQuery.paddingOf(context).top;
    final detail = ref.watch(opportunityDetailProvider(id));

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
              title: AppStrings.opportunityDetailTitle,
              subtitle: AppStrings.opportunityDetailSubtitle,
              topInset: topInset,
              subtitleIndent: false,
              onBack: () => _back(context),
            ),
            Expanded(
              child: detail.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(color: AppPalette.accent),
                ),
                error: (error, _) => _MissingOpportunity(
                  message: error.toString(),
                  onBack: () => _back(context),
                ),
                data: (opportunity) => opportunity == null
                    ? _MissingOpportunity(
                        message: AppStrings.opportunityNotFound,
                        onBack: () => _back(context),
                      )
                    : SafeArea(
                        top: false,
                        child: _DetailBody(
                          opportunity: opportunity,
                          onAddTask: () => _openAddTask(context, ref),
                          onEdit: () => _openEdit(context, ref, opportunity),
                          onDelete: () =>
                              _deleteOpportunity(context, ref, opportunity),
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openAddTask(BuildContext context, WidgetRef ref) async {
    final saved = await context.push<bool>(
      Routes.opportunityTaskCreatePath(id),
    );
    if (!context.mounted || saved != true) return;

    ref.invalidate(opportunityTasksProvider(id));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text(AppStrings.opportunityTaskSaved)),
      );
  }

  Future<void> _openEdit(
    BuildContext context,
    WidgetRef ref,
    Opportunity opportunity,
  ) async {
    final saved = await context.push<bool>(
      Routes.opportunityEditPath(opportunity.id),
      extra: opportunity,
    );
    if (!context.mounted || saved != true) return;

    ref.invalidate(opportunityDetailProvider(opportunity.id));
    ref.invalidate(opportunityHistoryProvider);
    ref.invalidate(opportunityPartnersProvider);
    ref.invalidate(opportunityContactsProvider);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text(AppStrings.opportunityUpdated)),
      );
  }

  Future<void> _deleteOpportunity(
    BuildContext context,
    WidgetRef ref,
    Opportunity opportunity,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(AppStrings.opportunityDeleteConfirmTitle),
        content: const Text(AppStrings.opportunityDeleteConfirmMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(AppStrings.opportunityDeleteAction),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await ref
          .read(opportunityRepositoryProvider)
          .deleteOpportunity(opportunity.id);
      if (!context.mounted) return;
      ref.invalidate(opportunityHistoryProvider);
      ref.invalidate(opportunityDetailProvider(opportunity.id));
      ref.invalidate(opportunityTasksProvider(opportunity.id));
      final messenger = ScaffoldMessenger.of(context);
      _back(context);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text(AppStrings.opportunityDeleted)),
        );
    } on Object {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(content: Text(AppStrings.opportunityActionFailed)),
          );
      }
    }
  }

  static void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.opportunity);
    }
  }
}

class _DetailBody extends ConsumerWidget {
  const _DetailBody({
    required this.opportunity,
    required this.onAddTask,
    required this.onEdit,
    required this.onDelete,
  });

  final Opportunity opportunity;
  final VoidCallback onAddTask;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = ref.watch(opportunityTasksProvider(opportunity.id));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
      children: [
        _DetailCard(
          opportunity: opportunity,
          onEdit: onEdit,
          onDelete: onDelete,
        ),
        const SizedBox(height: 26),
        OpportunityTaskSection(
          opportunityId: opportunity.id,
          tasks: tasks.value ?? const [],
          onAddTask: onAddTask,
        ),
      ],
    );
  }
}

class _DetailCard extends StatelessWidget {
  const _DetailCard({
    required this.opportunity,
    required this.onEdit,
    required this.onDelete,
  });

  final Opportunity opportunity;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  String _value(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? AppStrings.unknownValue : trimmed;
  }

  @override
  Widget build(BuildContext context) {
    final targetDate = opportunity.targetDate;

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppPalette.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Spacer(),
              Text(
                AppStrings.formatDate(opportunity.createdAt),
                style: const TextStyle(fontSize: 11.5, color: AppPalette.faint),
              ),
              const SizedBox(width: 10),
              _DetailActionButton(
                icon: Icons.edit_outlined,
                tooltip: AppStrings.opportunityEdit,
                color: const Color(0xFF7C3AED),
                background: const Color(0xFFF1E9FF),
                onTap: onEdit,
              ),
              const SizedBox(width: 6),
              _DetailActionButton(
                icon: Icons.delete_outline_rounded,
                tooltip: AppStrings.opportunityDelete,
                color: AppPalette.danger,
                background: AppPalette.dangerSurface,
                onTap: onDelete,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                opportunity.code,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.2,
                  color: AppPalette.faint,
                ),
              ),
              const Spacer(),
              OpportunityStatusPill(status: opportunity.status),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            opportunity.name,
            style: const TextStyle(
              fontSize: 20.5,
              fontWeight: FontWeight.w700,
              height: 1.25,
              color: AppPalette.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            opportunity.partnerName,
            style: const TextStyle(fontSize: 13, color: AppPalette.muted),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            decoration: BoxDecoration(
              color: AppPalette.field,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  AppStrings.opportunityEstimatedRevenue,
                  style: TextStyle(fontSize: 11, color: AppPalette.faint),
                ),
                const SizedBox(height: 6),
                Text(
                  'Rp${AppStrings.formatAmount(opportunity.estimatedRevenue)}',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppPalette.accent,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const Divider(height: 1, thickness: 1, color: Color(0xFFEFF3F9)),
          const SizedBox(height: 18),
          const _SectionTitle(AppStrings.opportunityInfoSection),
          const SizedBox(height: 12),
          _InfoRow(
            label: AppStrings.opportunityDocumentLabel,
            value: _value(opportunity.documentNumber),
          ),
          _InfoRow(
            label: AppStrings.opportunityOrganizationLabel,
            value: _value(opportunity.organization),
          ),
          _InfoRow(
            label: AppStrings.opportunityCurrencyLabel,
            value: _value(opportunity.currency),
          ),
          _InfoRow(
            label: AppStrings.opportunityTargetDateLabel,
            value: targetDate == null
                ? AppStrings.unknownValue
                : AppStrings.formatDate(targetDate),
          ),
          const SizedBox(height: 18),
          const Divider(height: 1, thickness: 1, color: Color(0xFFEFF3F9)),
          const SizedBox(height: 18),
          const _SectionTitle(AppStrings.opportunityCustomerSection),
          const SizedBox(height: 12),
          _InfoRow(
            label: AppStrings.opportunityPartnerLabel,
            value: _value(opportunity.partnerName),
          ),
          _InfoRow(
            label: AppStrings.opportunityContactLabel,
            value: _value(opportunity.contactName),
          ),
          _InfoRow(
            label: AppStrings.opportunityPartnerCategoryLabel,
            value: _value(opportunity.partnerCategory),
          ),
          const SizedBox(height: 18),
          const Divider(height: 1, thickness: 1, color: Color(0xFFEFF3F9)),
          const SizedBox(height: 18),
          const _SectionTitle(AppStrings.opportunityOwnerSection),
          const SizedBox(height: 12),
          _InfoRow(
            label: AppStrings.opportunityOwnerLabel,
            value: _value(opportunity.owner),
          ),
          _InfoRow(
            label: AppStrings.opportunityCoOwnerLabel,
            value: _value(opportunity.coOwner),
          ),
          const SizedBox(height: 18),
          const Divider(height: 1, thickness: 1, color: Color(0xFFEFF3F9)),
          const SizedBox(height: 18),
          const _SectionTitle(AppStrings.opportunityNotesSection),
          const SizedBox(height: 10),
          Text(
            _value(opportunity.notes),
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.6,
              color: AppPalette.muted,
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailActionButton extends StatelessWidget {
  const _DetailActionButton({
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.background,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final Color color;
  final Color background;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: SizedBox.square(
        dimension: 32,
        child: Material(
          color: background,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(8),
            child: Icon(icon, size: 17, color: color),
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: AppPalette.ink,
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 5,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.45,
                color: AppPalette.muted,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 6,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.45,
                fontWeight: FontWeight.w600,
                color: AppPalette.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MissingOpportunity extends StatelessWidget {
  const _MissingOpportunity({required this.message, required this.onBack});

  final String message;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.work_outline_rounded,
              size: 44,
              color: AppPalette.faint,
            ),
            const SizedBox(height: 14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: AppPalette.muted),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: onBack,
              child: const Text(AppStrings.opportunityBackToHistory),
            ),
          ],
        ),
      ),
    );
  }
}
