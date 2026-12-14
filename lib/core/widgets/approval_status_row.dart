import 'package:flutter/material.dart';

import '../../app/theme/app_palette.dart';
import '../l10n/app_strings.dart';

/// One approval step, laid out as icon → approver → time.
///
/// ```text
/// (check)  Sambal Mitra      10:00 - 28 Nov 2026
/// (clock)  Sarah Aisyawa     Menunggu persetujuan
/// ```
///
/// The tinted circle carries the status, so the decision itself does not need
/// a separate headline. A real approver note, when present, sits under the row.
class ApprovalStatusRow extends StatelessWidget {
  const ApprovalStatusRow({
    required this.icon,
    required this.statusLabel,
    required this.statusColor,
    this.statusBackground,
    this.decidedAt,
    this.approverName,
    this.note,
    this.iconSize = 8,
    this.showNote = true,
    super.key,
  });

  final IconData icon;
  final String statusLabel;
  final Color statusColor;

  /// Fill of the circular icon badge; defaults to a pale [statusColor].
  final Color? statusBackground;

  final DateTime? decidedAt;
  final String? approverName;
  final String? note;

  /// Size of the status glyph inside the fixed 20 px circle.
  final double iconSize;

  /// Whether a real approver note is printed under the row.
  final bool showNote;

  @override
  Widget build(BuildContext context) {
    const badgeSize = 20.0;
    // The filled clock is the “menunggu” glyph: draw it at the badge's own
    // diameter so the clock circle matches the outer circle instead of sitting
    // tiny inside it. Check/close glyphs keep the caller's size.
    final glyphSize = icon == Icons.access_time_filled_rounded
        ? badgeSize
        : iconSize;
    final name = approverName?.trim() ?? '';
    final noteText = note?.trim() ?? '';
    final showNoteText =
        showNote && noteText.isNotEmpty && !isAutomaticApprovalNote(noteText);
    final timeLabel = decidedAt == null
        ? statusLabel
        : AppStrings.formatTimeDateShort(decidedAt!);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Semantics(
                label: statusLabel,
                child: Container(
                  width: badgeSize,
                  height: badgeSize,
                  decoration: BoxDecoration(
                    color: statusBackground ?? statusColor.withAlpha(31),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: glyphSize, color: statusColor),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    height: 1.3,
                    color: AppPalette.ink,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                timeLabel,
                maxLines: 1,
                softWrap: false,
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w500,
                  height: 1.3,
                  color: AppPalette.muted,
                ),
              ),
            ],
          ),
          if (showNoteText) ...[
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.only(left: 28),
              child: Text(
                noteText,
                style: const TextStyle(
                  fontSize: 11,
                  height: 1.4,
                  color: AppPalette.muted,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The backend prefixes its automatic notes with the decision, so they only
/// repeat the status. Anything else is a real approver note.
bool isAutomaticApprovalNote(String text) {
  return text.startsWith('Disetujui oleh ') ||
      text.startsWith('Ditolak oleh ') ||
      text.startsWith('Menunggu persetujuan ');
}
