import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/services/download_history.dart';
import '../../../../core/widgets/app_page_header.dart';
import '../../downloads_providers.dart';

/// Files the user saved from the app, newest first.
///
/// The list is local-only: `file_saver` already wrote the bytes, so this page
/// never touches the network. Tapping a row asks the platform to open the
/// saved `content://` URI in whatever app can handle its MIME type.
class DownloadsPage extends ConsumerWidget {
  const DownloadsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final topInset = MediaQuery.paddingOf(context).top;
    final downloads = ref.watch(downloadsProvider);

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
              title: AppStrings.downloadsTitle,
              subtitle: AppStrings.downloadsSubtitle,
              topInset: topInset,
              subtitleIndent: false,
              onBack: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  // Reached directly from a notification tap on a cold start:
                  // there is no dashboard below, so send the user home (the
                  // router redirects to login when no session is restored).
                  context.go(Routes.dashboard);
                }
              },
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(downloadsProvider);
                  await ref.read(downloadsProvider.future);
                },
                child: downloads.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (_, _) => const _EmptyDownloads(),
                  data: (files) => files.isEmpty
                      ? const _EmptyDownloads()
                      : ListView.separated(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
                          itemCount: files.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) => _DownloadRow(
                            file: files[index],
                            onTap: () => _open(context, ref, files[index]),
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _open(
    BuildContext context,
    WidgetRef ref,
    DownloadedFile file,
  ) async {
    final opened = await ref
        .read(fileOpenerProvider)
        .open(location: file.location, extension: file.extension);
    if (opened || !context.mounted) return;
    // The platform falls back to the Downloads screen itself; only a total
    // failure reaches this message.
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text(AppStrings.downloadsOpenFailed)),
      );
  }
}

class _DownloadRow extends StatelessWidget {
  const _DownloadRow({required this.file, required this.onTap});

  final DownloadedFile file;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final savedAt = AppStrings.formatDate(file.savedAt);
    final size = file.sizeBytes;
    final subtitle = size == null || size <= 0
        ? '${AppStrings.downloadsSavedAt} $savedAt'
        : '${AppStrings.downloadsSavedAt} $savedAt • ${_formatSize(size)}';

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppPalette.tile,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  _iconFor(file.extension),
                  size: 22,
                  color: AppPalette.accent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      file.displayName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.25,
                        fontWeight: FontWeight.w600,
                        color: AppPalette.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.chevron_right_rounded,
                size: 22,
                color: Color(0xFF94A3B8),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static IconData _iconFor(String extension) {
    return switch (extension.toLowerCase()) {
      'pdf' => Icons.picture_as_pdf_rounded,
      'png' || 'jpg' || 'jpeg' || 'webp' || 'gif' => Icons.image_rounded,
      'doc' || 'docx' => Icons.description_rounded,
      'xls' || 'xlsx' => Icons.table_chart_rounded,
      _ => Icons.insert_drive_file_rounded,
    };
  }

  static String _formatSize(int bytes) {
    if (bytes >= 1024 * 1024) {
      final mb = bytes / (1024 * 1024);
      return '${mb.toStringAsFixed(mb >= 10 ? 0 : 1)} MB';
    }
    if (bytes >= 1024) {
      final kb = bytes / 1024;
      return '${kb.toStringAsFixed(kb >= 10 ? 0 : 1)} KB';
    }
    return '$bytes B';
  }
}

class _EmptyDownloads extends StatelessWidget {
  const _EmptyDownloads();

  @override
  Widget build(BuildContext context) {
    // The list stays scrollable so pull-to-refresh works on an empty page.
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(28, 72, 28, 28),
      children: [
        const Icon(
          Icons.download_done_rounded,
          size: 54,
          color: Color(0xFF94A3B8),
        ),
        const SizedBox(height: 14),
        const Text(
          AppStrings.downloadsEmpty,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AppPalette.ink,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          AppStrings.downloadsEmptyHint,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, height: 1.4, color: Color(0xFF64748B)),
        ),
      ],
    );
  }
}
