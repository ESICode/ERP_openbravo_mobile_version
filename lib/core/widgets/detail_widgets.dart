import 'package:flutter/material.dart';

import '../../app/theme/app_palette.dart';

/// White rounded card shared by the detail screens.
///
/// Matches the Detail pengajuan cuti mock: 20 px radius, 18 px padding, a thin
/// border and the soft card shadow. Sections inside are separated by dividers.
class DetailCard extends StatelessWidget {
  const DetailCard({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppPalette.cardBorder),
        boxShadow: AppPalette.softShadow,
      ),
      child: child,
    );
  }
}

/// Small bold heading used between the sections of a [DetailCard].
class DetailSectionTitle extends StatelessWidget {
  const DetailSectionTitle(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: AppPalette.ink,
      ),
    );
  }
}

/// One row of a [DetailInfoTable].
class DetailInfoEntry {
  const DetailInfoEntry({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;
}

/// The "Informasi pengajuan" block: one row per field with an icon, a muted
/// label, an aligned colon and the value.
///
/// A `Table` keeps every colon on the same x-position even though the labels
/// differ in width, which is what the mock shows.
class DetailInfoTable extends StatelessWidget {
  const DetailInfoTable({required this.entries, super.key});

  final List<DetailInfoEntry> entries;

  @override
  Widget build(BuildContext context) {
    return Table(
      columnWidths: const {
        0: IntrinsicColumnWidth(),
        1: IntrinsicColumnWidth(),
        2: IntrinsicColumnWidth(),
        3: FlexColumnWidth(),
      },
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        for (final entry in entries)
          TableRow(
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8, top: 5, bottom: 5),
                child: Icon(entry.icon, size: 16, color: AppPalette.muted),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 6, top: 5, bottom: 5),
                child: Text(
                  entry.label,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: AppPalette.ink,
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(right: 8, top: 5, bottom: 5),
                child: Text(
                  ':',
                  style: TextStyle(fontSize: 12.5, color: AppPalette.ink),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Text(
                  entry.value,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    height: 1.45,
                    color: AppPalette.ink,
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

/// Attachment row with a 44 px icon tile and a circular download action,
/// shared by the employee and approver detail screens.
class DetailAttachmentRow extends StatelessWidget {
  const DetailAttachmentRow({
    required this.name,
    required this.isPdf,
    required this.isDownloading,
    required this.onDownload,
    super.key,
  });

  final String name;
  final bool isPdf;
  final bool isDownloading;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    return Row(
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
          child: Text(
            name,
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
        const SizedBox(width: 12),
        SizedBox(
          width: 44,
          height: 44,
          child: Material(
            color: AppPalette.infoSurface,
            shape: const CircleBorder(),
            child: InkWell(
              onTap: isDownloading ? null : onDownload,
              customBorder: const CircleBorder(),
              child: Center(
                child: isDownloading
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(
                        Icons.download_rounded,
                        size: 22,
                        color: AppPalette.accent,
                      ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
