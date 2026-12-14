import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../core/error/error_mapper.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/services/attachment_downloader.dart';
import '../../../../core/widgets/app_page_header.dart';
import '../../activity_providers.dart';
import '../../domain/entities/activity_task.dart';
import '../widgets/activity_task_widgets.dart';

/// Full page with one task's information, description, attachments and the
/// complete/cancel actions.
class ActivityTaskDetailPage extends ConsumerStatefulWidget {
  const ActivityTaskDetailPage({
    required this.activityId,
    required this.taskId,
    this.preview,
    super.key,
  });

  final String activityId;
  final String taskId;

  /// Task passed with the route so the page can render before the refresh.
  final ActivityTask? preview;

  @override
  ConsumerState<ActivityTaskDetailPage> createState() =>
      _ActivityTaskDetailPageState();
}

class _ActivityTaskDetailPageState
    extends ConsumerState<ActivityTaskDetailPage> {
  bool _busy = false;
  String? _downloading;

  ActivityTask? _findTask(List<ActivityTask>? rows) {
    if (rows == null) return null;
    for (final task in rows) {
      if (task.id == widget.taskId) return task;
    }
    return null;
  }

  Future<void> _complete(ActivityTask task) async {
    if (_busy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(AppStrings.activityTaskCompleteConfirmTitle),
        content: const Text(AppStrings.activityTaskCompleteConfirmMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(AppStrings.activityTaskCompleteAction),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busy = true);
    try {
      await ref.read(activityRepositoryProvider).completeTask(task.id);
      ref.invalidate(activityDetailProvider(widget.activityId));
      ref.invalidate(activityListProvider);
      if (mounted) _showMessage(AppStrings.activityTaskCompleteSuccess);
    } on Object catch (error) {
      if (mounted) _showMessage(failureMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _cancel(ActivityTask task) async {
    if (_busy) return;
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => const _CancelTaskDialog(),
    );
    if (reason == null || !mounted) return;

    setState(() => _busy = true);
    try {
      await ref
          .read(activityRepositoryProvider)
          .cancelTask(task.id, reason: reason);
      ref.invalidate(activityDetailProvider(widget.activityId));
      ref.invalidate(activityListProvider);
      if (mounted) _showMessage(AppStrings.activityTaskCancelSuccess);
    } on Object catch (error) {
      if (mounted) _showMessage(failureMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _download(String name) async {
    if (_downloading != null) return;
    final fileName = AttachmentDownloader.resolveFileName(name: name);
    if (fileName.isEmpty) {
      _showMessage(AppStrings.activityAttachmentUnavailable);
      return;
    }

    setState(() => _downloading = name);
    try {
      final saved = await ref
          .read(activityAttachmentDownloaderProvider)
          .download(name: name);
      if (!mounted) return;
      _showMessage(
        saved
            ? AppStrings.activityDownloadSuccess
            : AppStrings.activityDownloadFailed,
      );
    } on Object {
      if (mounted) _showMessage(AppStrings.activityDownloadFailed);
    } finally {
      if (mounted) setState(() => _downloading = null);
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
    final detail = ref.watch(activityDetailProvider(widget.activityId));
    final resolved = _findTask(detail.value?.tasks);
    final task = resolved ?? widget.preview;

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
              title: AppStrings.activityTaskDetailTitle,
              subtitle: AppStrings.activityTaskDetailSubtitle,
              topInset: topInset,
              subtitleIndent: false,
              onBack: () => _back(context),
            ),
            Expanded(
              child: task == null
                  ? (detail.isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : _ErrorBlock(
                            message: detail.hasError
                                ? failureMessage(detail.error!)
                                : AppStrings.activityTaskNotFound,
                            onRetry: () => ref.invalidate(
                              activityDetailProvider(widget.activityId),
                            ),
                          ))
                  : SafeArea(
                      top: false,
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 22, 16, 28),
                        children: [
                          _TaskDetailCard(
                            task: task,
                            busy: _busy,
                            downloading: _downloading,
                            onDownload: _download,
                            onComplete: () => _complete(task),
                            onCancel: () => _cancel(task),
                          ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.activityDetailPath(widget.activityId));
    }
  }
}

class _TaskDetailCard extends StatelessWidget {
  const _TaskDetailCard({
    required this.task,
    required this.busy,
    required this.downloading,
    required this.onDownload,
    required this.onComplete,
    required this.onCancel,
  });

  final ActivityTask task;
  final bool busy;
  final String? downloading;
  final ValueChanged<String> onDownload;
  final VoidCallback onComplete;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final description = task.description.trim().isEmpty
        ? AppStrings.activityNoDescription
        : task.description;
    final attachments = task.attachmentNames;

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppPalette.cardBorder),
        boxShadow: AppPalette.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            AppStrings.activityTaskCardTitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppPalette.ink,
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            AppStrings.activityInfoSection,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppPalette.ink,
            ),
          ),
          const SizedBox(height: 10),
          _InfoRow(
            icon: Icons.assignment_outlined,
            label: AppStrings.activityTaskIdLabel,
            value: Text(task.id.isEmpty ? '-' : task.id, style: _valueStyle),
          ),
          _InfoRow(
            icon: Icons.calendar_today_outlined,
            label: AppStrings.activityTaskStartLabel,
            value: Text(_date(task.created), style: _valueStyle),
          ),
          _InfoRow(
            icon: Icons.calendar_today_outlined,
            label: AppStrings.activityTaskEndLabel,
            value: Text(_date(task.plannedDueDate), style: _valueStyle),
          ),
          _InfoRow(
            icon: Icons.access_time_rounded,
            label: AppStrings.activityStatusLabel,
            value: Align(
              alignment: Alignment.centerLeft,
              child: ActivityTaskStatusPill(status: task.status),
            ),
          ),
          _InfoRow(
            icon: Icons.person_outline_rounded,
            label: AppStrings.activityTaskTitleLabel,
            value: Text(
              task.title.trim().isEmpty
                  ? AppStrings.activityTaskUntitled
                  : task.title,
              style: _valueStyle,
            ),
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: AppPalette.cardBorder),
          const SizedBox(height: 14),
          const Text(
            AppStrings.activityTaskDescriptionLabel,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppPalette.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            description,
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.5,
              color: AppPalette.ink,
            ),
          ),
          if (task.cancellationReason.trim().isNotEmpty) ...[
            const SizedBox(height: 14),
            const Divider(height: 1, color: AppPalette.cardBorder),
            const SizedBox(height: 14),
            const Text(
              AppStrings.activityTaskCancellationReasonLabel,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppPalette.ink,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              task.cancellationReason,
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.5,
                color: AppPalette.danger,
              ),
            ),
          ],
          const SizedBox(height: 14),
          const Divider(height: 1, color: AppPalette.cardBorder),
          const SizedBox(height: 14),
          const Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                AppStrings.activityTaskAttachmentSection,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppPalette.ink,
                ),
              ),
              SizedBox(width: 6),
              Text(
                AppStrings.leaveOptional,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: AppPalette.faint,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (attachments.isEmpty)
            const Text(
              AppStrings.activityTaskNoAttachment,
              style: TextStyle(fontSize: 12.5, color: AppPalette.muted),
            )
          else
            for (var index = 0; index < attachments.length; index++) ...[
              if (index > 0) const SizedBox(height: 8),
              _AttachmentTile(
                name: attachments[index],
                busy: downloading == attachments[index],
                onDownload: () => onDownload(attachments[index]),
              ),
            ],
          if (task.canChangeStatus) ...[
            const SizedBox(height: 22),
            SizedBox(
              height: 48,
              child: FilledButton(
                onPressed: busy ? null : onComplete,
                style: FilledButton.styleFrom(
                  backgroundColor: AppPalette.accent,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: const Color(0x992F63FF),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                child: busy
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(AppStrings.activityTaskCompleteAction),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 48,
              child: OutlinedButton(
                onPressed: busy ? null : onCancel,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppPalette.danger,
                  side: const BorderSide(color: AppPalette.danger),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                child: const Text(AppStrings.activityTaskCancelAction),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

const _valueStyle = TextStyle(
  fontSize: 12.5,
  fontWeight: FontWeight.w600,
  height: 1.45,
  color: AppPalette.ink,
);

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final Widget value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppPalette.muted),
          const SizedBox(width: 10),
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                height: 1.45,
                color: AppPalette.ink,
              ),
            ),
          ),
          const Text(
            ': ',
            style: TextStyle(fontSize: 12.5, color: AppPalette.ink),
          ),
          Expanded(child: value),
        ],
      ),
    );
  }
}

class _AttachmentTile extends StatelessWidget {
  const _AttachmentTile({
    required this.name,
    required this.busy,
    required this.onDownload,
  });

  final String name;
  final bool busy;
  final VoidCallback onDownload;

  bool get _isPdf => name.toLowerCase().endsWith('.pdf');

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 9, 8, 9),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppPalette.cardBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: _isPdf ? AppPalette.dangerSurface : AppPalette.infoSurface,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              _isPdf ? Icons.picture_as_pdf_rounded : Icons.image_outlined,
              size: 20,
              color: _isPdf ? AppPalette.danger : AppPalette.accent,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                height: 1.4,
                color: AppPalette.ink,
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox.square(
            dimension: 36,
            child: Material(
              color: AppPalette.infoSurface,
              shape: const CircleBorder(),
              child: InkWell(
                onTap: busy ? null : onDownload,
                customBorder: const CircleBorder(),
                child: Center(
                  child: busy
                      ? const SizedBox.square(
                          dimension: 15,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppPalette.accent,
                          ),
                        )
                      : const Icon(
                          Icons.download_rounded,
                          size: 19,
                          color: AppPalette.accent,
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CancelTaskDialog extends StatefulWidget {
  const _CancelTaskDialog();

  @override
  State<_CancelTaskDialog> createState() => _CancelTaskDialogState();
}

class _CancelTaskDialogState extends State<_CancelTaskDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(AppStrings.activityTaskCancelConfirmTitle),
      content: TextField(
        controller: _controller,
        autofocus: true,
        minLines: 2,
        maxLines: 4,
        decoration: const InputDecoration(
          hintText: AppStrings.activityTaskCancelReasonHint,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(AppStrings.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
          child: const Text(AppStrings.activityTaskCancelAction),
        ),
      ],
    );
  }
}

class _ErrorBlock extends StatelessWidget {
  const _ErrorBlock({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 42,
              color: AppPalette.faint,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: AppPalette.muted),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: onRetry,
              child: const Text(AppStrings.tryAgain),
            ),
          ],
        ),
      ),
    );
  }
}

String _date(DateTime? value) =>
    value == null ? '-' : AppStrings.formatDate(value);
