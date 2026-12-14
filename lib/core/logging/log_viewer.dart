import 'dart:convert';
import 'dart:typed_data';

import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/app_strings.dart';
import 'log_store.dart';

/// Opens the in-app log viewer.
///
/// The log file lives in the app sandbox. On a release build
/// `adb shell run-as` refuses to read it, so the app itself has to be able to
/// show and export it — that is what this dialog is for.
Future<void> showLogViewer(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (_) => const _LogViewerDialog(),
  );
}

class _LogViewerDialog extends StatefulWidget {
  const _LogViewerDialog();

  @override
  State<_LogViewerDialog> createState() => _LogViewerDialogState();
}

class _LogViewerDialogState extends State<_LogViewerDialog> {
  late Future<String> _content = _load();
  bool _busy = false;

  Future<String> _load() async {
    await LogStore.instance.flush();
    final text = await LogStore.instance.readAll();
    if (text.trim().isEmpty) return AppStrings.logEmpty;
    return text;
  }

  Future<void> _copy(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    _toast(AppStrings.logCopied);
  }

  Future<void> _export() async {
    setState(() => _busy = true);
    try {
      await LogStore.instance.flush();
      final text = await LogStore.instance.readAll();
      await FileSaver.instance.saveAs(
        name: 'hr_app_log',
        bytes: Uint8List.fromList(utf8.encode(text)),
        fileExtension: 'log',
        mimeType: MimeType.other,
      );
      _toast(AppStrings.logExported);
    } on Object {
      _toast(AppStrings.logExportFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _clear() async {
    setState(() => _busy = true);
    try {
      await LogStore.instance.clear();
      if (mounted) {
        setState(() => _content = _load());
        _toast(AppStrings.logCleared);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)
        ?.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final path = LogStore.instance.currentFilePath ?? AppStrings.logUnavailable;

    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640, maxHeight: 620),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                AppStrings.logTitle,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              SelectableText(
                path,
                style: const TextStyle(fontSize: 11, color: Colors.black54),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: FutureBuilder<String>(
                  future: _content,
                  builder: (context, snapshot) {
                    final text = snapshot.data;
                    if (text == null) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: CircularProgressIndicator(),
                        ),
                      );
                    }
                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF4F6FA),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: SingleChildScrollView(
                        child: SelectableText(
                          text,
                          style: const TextStyle(
                            fontSize: 11,
                            height: 1.35,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 8,
                children: [
                  TextButton(
                    onPressed: _busy ? null : _clear,
                    child: const Text(AppStrings.logClear),
                  ),
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () async {
                            final text = await _content;
                            await _copy(text);
                          },
                    child: const Text(AppStrings.logCopy),
                  ),
                  TextButton(
                    onPressed: _busy ? null : _export,
                    child: const Text(AppStrings.logExport),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text(AppStrings.close),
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
