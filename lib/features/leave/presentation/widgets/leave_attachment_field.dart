import 'package:flutter/material.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../domain/entities/leave_request.dart';

/// Upload area for the optional supporting documents.
///
/// Shows every picked file plus the drop zone, which stays available so the
/// user can add more than one attachment. The page owns picking and uploading;
/// this widget only renders the state.
class LeaveAttachmentField extends StatelessWidget {
  const LeaveAttachmentField({
    required this.attachments,
    required this.onPick,
    required this.onRemove,
    this.hasError = false,
    super.key,
  });

  final List<LeaveAttachment> attachments;
  final VoidCallback onPick;
  final ValueChanged<LeaveAttachment> onRemove;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final attachment in attachments) ...[
          _SelectedAttachment(
            attachment: attachment,
            onPick: onPick,
            onRemove: () => onRemove(attachment),
            hasError: hasError,
          ),
          const SizedBox(height: 10),
        ],
        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            onTap: onPick,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: hasError ? AppPalette.danger : AppPalette.fieldBorder,
                ),
              ),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.cloud_download_rounded,
                    size: 38,
                    color: AppPalette.faint,
                  ),
                  SizedBox(height: 8),
                  Text(
                    AppStrings.leaveAttachmentPick,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppPalette.muted,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    AppStrings.leaveAttachmentTypes,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500,
                      color: AppPalette.faint,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SelectedAttachment extends StatelessWidget {
  const _SelectedAttachment({
    required this.attachment,
    required this.onPick,
    required this.onRemove,
    required this.hasError,
  });

  final LeaveAttachment attachment;
  final VoidCallback onPick;
  final VoidCallback onRemove;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final isPdf = attachment.isPdf;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: hasError ? AppPalette.danger : AppPalette.fieldBorder,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: isPdf ? AppPalette.dangerSurface : AppPalette.infoSurface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isPdf ? Icons.picture_as_pdf_rounded : Icons.image_outlined,
              size: 22,
              color: isPdf ? AppPalette.danger : AppPalette.accent,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: InkWell(
              onTap: onPick,
              borderRadius: BorderRadius.circular(8),
              child: Text(
                attachment.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                  color: AppPalette.ink,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 40,
            height: 40,
            child: Material(
              color: AppPalette.field,
              shape: const CircleBorder(),
              child: InkWell(
                onTap: onRemove,
                customBorder: const CircleBorder(),
                child: const Center(
                  child: Icon(
                    Icons.close_rounded,
                    size: 20,
                    color: AppPalette.muted,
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
