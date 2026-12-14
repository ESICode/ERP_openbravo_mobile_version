import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/app_page_header.dart';
import '../../../medical_claim/presentation/widgets/medical_claim_widgets.dart';
import '../../domain/entities/reimbursement_claim.dart';
import '../../reimbursement_providers.dart';

/// Employee and approver detail for one local reimbursement claim.
class ReimbursementDetailPage extends ConsumerStatefulWidget {
  const ReimbursementDetailPage({
    required this.id,
    this.approvalMode = false,
    this.readOnly = false,
    super.key,
  });

  final String id;
  final bool approvalMode;
  final bool readOnly;

  @override
  ConsumerState<ReimbursementDetailPage> createState() =>
      _ReimbursementDetailPageState();
}

class _ReimbursementDetailPageState
    extends ConsumerState<ReimbursementDetailPage> {
  late final TextEditingController _note;

  bool _noteMissing = false;
  bool _noteInitialized = false;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _note = TextEditingController();
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final claimsAsync = ref.watch(reimbursementClaimsProvider);
    final claims = claimsAsync.value;
    final claim = claims == null ? null : _findClaim(claims);

    if (claim == null) {
      if (claimsAsync.isLoading) {
        return _LoadingClaim(topInset: topInset, onBack: () => _back(context));
      }
      if (claimsAsync.hasError) {
        return _LoadErrorClaim(
          topInset: topInset,
          onBack: () => _back(context),
          onRetry: () => ref.invalidate(reimbursementClaimsProvider),
        );
      }
      return _MissingClaim(topInset: topInset, onBack: () => _back(context));
    }

    if (!_noteInitialized) {
      _noteInitialized = true;
      final note = claim.hrNote;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _note.text = note;
      });
    }

    final canDecide =
        widget.approvalMode && !widget.readOnly && claim.canDecide;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppPalette.page,
        body: Column(
          children: [
            AppPageHeader(
              title: AppStrings.reimbursementDetailTitle,
              subtitle: AppStrings.reimbursementDetailSubtitle,
              topInset: topInset,
              subtitleIndent: false,
              onBack: () => _back(context),
            ),
            Expanded(
              child: SafeArea(
                top: false,
                bottom: false,
                child: ListView(
                  padding: EdgeInsets.fromLTRB(16, 20, 16, bottomInset + 28),
                  children: [
                    Container(
                      padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppPalette.cardBorder),
                        boxShadow: AppPalette.softShadow,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            AppStrings.formatDate(claim.submittedAt),
                            textAlign: TextAlign.right,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              color: AppPalette.faint,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            widget.approvalMode
                                ? AppStrings.reimbursementApprovalDetailTitle
                                : AppStrings.reimbursementEmployeeDetailTitle,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppPalette.ink,
                            ),
                          ),
                          if (widget.approvalMode) ...[
                            const SizedBox(height: 8),
                            Text(
                              claim.employeeName,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: AppPalette.ink,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              claim.employeePosition,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppPalette.muted,
                              ),
                            ),
                          ],
                          const SizedBox(height: 18),
                          _AmountBox(claim: claim),
                          const SizedBox(height: 22),
                          const Text(
                            AppStrings.reimbursementDetailSection,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppPalette.ink,
                            ),
                          ),
                          const SizedBox(height: 6),
                          MedicalClaimDetailRow(
                            label: AppStrings.reimbursementTitleRowLabel,
                            value: claim.title,
                          ),
                          const Divider(
                            height: 20,
                            color: AppPalette.cardBorder,
                          ),
                          MedicalClaimDetailRow(
                            label: AppStrings.reimbursementDescriptionRowLabel,
                            value: claim.description,
                          ),
                          const Divider(
                            height: 20,
                            color: AppPalette.cardBorder,
                          ),
                          _AttachmentBlock(claim: claim),
                        ],
                      ),
                    ),
                    if (!widget.approvalMode) ...[
                      const SizedBox(height: 24),
                      const MedicalClaimSectionTitle(
                        AppStrings.reimbursementStatusSection,
                      ),
                      const SizedBox(height: 16),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: MedicalClaimTimeline(steps: claim.steps),
                      ),
                    ],
                    if (widget.approvalMode && !canDecide) ...[
                      const SizedBox(height: 22),
                      ClaimHrNoteSummary(note: claim.hrNote),
                    ],
                  ],
                ),
              ),
            ),
            if (canDecide)
              ClaimDecisionBar(
                controller: _note,
                noteMissing: _noteMissing,
                busy: _submitting,
                onChanged: _clearNoteError,
                onApprove: () => _decide(approve: true),
                onReject: () => _decide(approve: false),
              ),
          ],
        ),
      ),
    );
  }

  ReimbursementClaim? _findClaim(List<ReimbursementClaim> claims) {
    for (final claim in claims) {
      if (claim.id == widget.id) return claim;
    }
    return null;
  }

  void _clearNoteError() {
    if (_noteMissing) setState(() => _noteMissing = false);
  }

  Future<void> _decide({required bool approve}) async {
    if (_submitting) return;
    FocusScope.of(context).unfocus();

    final note = _note.text.trim();
    if (!approve && note.isEmpty) {
      setState(() => _noteMissing = true);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text(AppStrings.medicalClaimHrNoteMissing)),
        );
      return;
    }

    setState(() => _submitting = true);
    try {
      await ref
          .read(reimbursementClaimsProvider.notifier)
          .decide(widget.id, approve: approve, note: note);
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              approve
                  ? AppStrings.medicalClaimApproveSuccess
                  : AppStrings.medicalClaimRejectSuccess,
            ),
          ),
        );

      if (context.canPop()) {
        context.pop(true);
      } else {
        context.go(Routes.reimbursement);
      }
    } on Object {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text(AppStrings.medicalClaimDecisionFailed)),
        );
    }
  }

  static void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.reimbursement);
    }
  }
}

class _AmountBox extends StatelessWidget {
  const _AmountBox({required this.claim});

  final ReimbursementClaim claim;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(15, 14, 15, 16),
      decoration: BoxDecoration(
        color: AppPalette.field,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  claim.id,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: AppPalette.muted,
                  ),
                ),
              ),
              MedicalClaimStatusPill(status: claim.status),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            AppStrings.formatRupiah(claim.amount),
            style: const TextStyle(
              fontSize: 29,
              fontWeight: FontWeight.w700,
              height: 1.1,
              letterSpacing: -0.4,
              color: AppPalette.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _AttachmentBlock extends StatelessWidget {
  const _AttachmentBlock({required this.claim});

  final ReimbursementClaim claim;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              AppStrings.reimbursementAttachmentRowLabel,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: AppPalette.muted,
              ),
            ),
            SizedBox(width: 5),
            Flexible(
              child: Text(
                AppStrings.medicalClaimAttachmentOptional,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: AppPalette.faint,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 9),
        if (claim.hasAttachment)
          MedicalClaimAttachmentRow(
            name: claim.attachmentName,
            isPdf: claim.attachmentIsPdf,
            onDownload: () {
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  const SnackBar(
                    content: Text(AppStrings.medicalClaimAttachmentUnavailable),
                  ),
                );
            },
          )
        else
          const Text(
            '-',
            style: TextStyle(fontSize: 12.5, color: AppPalette.muted),
          ),
      ],
    );
  }
}

class _LoadingClaim extends StatelessWidget {
  const _LoadingClaim({required this.topInset, required this.onBack});

  final double topInset;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppPalette.page,
      body: Column(
        children: [
          AppPageHeader(
            title: AppStrings.reimbursementDetailTitle,
            subtitle: AppStrings.reimbursementDetailSubtitle,
            topInset: topInset,
            subtitleIndent: false,
            onBack: onBack,
          ),
          const Expanded(child: Center(child: CircularProgressIndicator())),
        ],
      ),
    );
  }
}

class _LoadErrorClaim extends StatelessWidget {
  const _LoadErrorClaim({
    required this.topInset,
    required this.onBack,
    required this.onRetry,
  });

  final double topInset;
  final VoidCallback onBack;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppPalette.page,
      body: Column(
        children: [
          AppPageHeader(
            title: AppStrings.reimbursementDetailTitle,
            subtitle: AppStrings.reimbursementDetailSubtitle,
            topInset: topInset,
            subtitleIndent: false,
            onBack: onBack,
          ),
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      AppStrings.reimbursementLoadFailed,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: AppPalette.muted),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: onRetry,
                      child: const Text(AppStrings.tryAgain),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MissingClaim extends StatelessWidget {
  const _MissingClaim({required this.topInset, required this.onBack});

  final double topInset;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppPalette.page,
      body: Column(
        children: [
          AppPageHeader(
            title: AppStrings.reimbursementDetailTitle,
            subtitle: AppStrings.reimbursementDetailSubtitle,
            topInset: topInset,
            subtitleIndent: false,
            onBack: onBack,
          ),
          const Expanded(
            child: Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  AppStrings.reimbursementNotFound,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: AppPalette.muted),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
