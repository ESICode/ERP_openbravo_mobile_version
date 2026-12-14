import 'package:flutter/services.dart';
import 'package:pdf/widgets.dart' as pw;

/// Loads and caches the Inter fonts used by the generated documents.
class PdfFonts {
  PdfFonts._();

  static (pw.Font, pw.Font, pw.Font)? _cache;

  static Future<(pw.Font, pw.Font, pw.Font)> load() async {
    final cached = _cache;
    if (cached != null) return cached;

    final regular = pw.Font.ttf(
      await rootBundle.load('assets/fonts/Inter-Regular.ttf'),
    );
    final medium = pw.Font.ttf(
      await rootBundle.load('assets/fonts/Inter-Medium.ttf'),
    );
    final bold = pw.Font.ttf(
      await rootBundle.load('assets/fonts/Inter-Bold.ttf'),
    );

    final fonts = (regular, medium, bold);
    _cache = fonts;
    return fonts;
  }
}
