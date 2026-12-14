import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../core/l10n/app_strings.dart';

/// Custom "Gagal" dialog shared by all profile forms.
Future<void> showProfileSaveError(
  BuildContext context, {
  required String message,
}) {
  return showDialog<void>(
    context: context,
    barrierColor: const Color(0x140F172A),
    builder: (_) => _ProfileSaveErrorDialog(message: message),
  );
}

class _ProfileSaveErrorDialog extends StatelessWidget {
  const _ProfileSaveErrorDialog({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: DefaultTextStyle(
        style: const TextStyle(
          fontFamily: 'Inter',
          color: AppPalette.dialogInk,
          decoration: TextDecoration.none,
        ),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 26),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(maxWidth: 342),
                  padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x1A0F172A),
                        blurRadius: 30,
                        offset: Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(
                        width: 148,
                        height: 124,
                        child: CustomPaint(painter: _ErrorTargetPainter()),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        AppStrings.saveErrorTitle,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          color: AppPalette.dialogInk,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          decoration: TextDecoration.none,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        message,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          color: AppPalette.muted,
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                          height: 1.5,
                          decoration: TextDecoration.none,
                        ),
                      ),
                      const SizedBox(height: 22),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: FilledButton(
                          onPressed: () => Navigator.of(context).pop(),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppPalette.accent,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(26),
                            ),
                            textStyle: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 15.5,
                              fontWeight: FontWeight.w600,
                              decoration: TextDecoration.none,
                            ),
                          ),
                          child: const Text(AppStrings.close),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                const SizedBox(
                  width: 58,
                  height: 22,
                  child: CustomPaint(painter: _ScatterPainter()),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Pale-pink concentric target with a red X, matching the mock illustration.
class _ErrorTargetPainter extends CustomPainter {
  const _ErrorTargetPainter();

  static const Color _pink = Color(0xFFFCE7EA);
  static const Color _pinkEdge = Color(0xFFF6D3D9);
  static const Color _red = Color(0xFFF04A5F);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 - 2);
    final radius = math.min(size.width, size.height) / 2;

    for (final ring in [
      (radius * 0.96, const Color(0x66F3DDE2), 1.0),
      (radius * 0.80, const Color(0x99F4DCE1), 1.0),
    ]) {
      canvas.drawCircle(
        center,
        ring.$1,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = ring.$3
          ..color = ring.$2,
      );
    }

    canvas.drawCircle(
      center,
      radius * 0.62,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xFFFDEFF1), _pink, Color(0x00FCE7EA)],
          stops: [0.0, 0.72, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: radius * 0.62)),
    );

    final xPaint = Paint()
      ..color = _red
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;
    final arm = radius * 0.17;
    canvas
      ..drawLine(
        center.translate(-arm, -arm),
        center.translate(arm, arm),
        xPaint,
      )
      ..drawLine(
        center.translate(arm, -arm),
        center.translate(-arm, arm),
        xPaint,
      );

    final dotPaint = Paint()..color = _red;
    final edgePaint = Paint()..color = _pinkEdge;
    canvas
      ..drawCircle(
        center.translate(-radius * 0.70, -radius * 0.44),
        2.0,
        dotPaint,
      )
      ..drawCircle(
        center.translate(radius * 0.66, radius * 0.10),
        1.8,
        dotPaint,
      )
      ..drawCircle(
        center.translate(-radius * 0.18, radius * 0.72),
        1.6,
        edgePaint,
      )
      ..drawCircle(
        center.translate(radius * 0.38, -radius * 0.70),
        1.4,
        edgePaint,
      );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Tiny red dots below the card, like the illustration in the mock.
class _ScatterPainter extends CustomPainter {
  const _ScatterPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFFF04A5F);
    final soft = Paint()..color = const Color(0x99F6A6B0);
    canvas
      ..drawCircle(Offset(size.width * 0.42, size.height * 0.30), 1.7, paint)
      ..drawCircle(Offset(size.width * 0.58, size.height * 0.46), 1.4, paint)
      ..drawCircle(Offset(size.width * 0.48, size.height * 0.72), 1.2, paint)
      ..drawCircle(Offset(size.width * 0.66, size.height * 0.76), 1.0, soft)
      ..drawCircle(Offset(size.width * 0.33, size.height * 0.58), 1.0, soft);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
