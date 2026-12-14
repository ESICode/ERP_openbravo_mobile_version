import 'package:flutter/material.dart';

/// Eye toggle glyph drawn from the supplied ESI ERP assets.
///
/// The PNGs are white on transparent, so [color] tints them through
/// [BlendMode.srcIn] and the icon follows the surrounding palette instead of a
/// hard-coded colour. Used by password fields and by dashboard cards that hide
/// sensitive amounts.
class AppVisibilityIcon extends StatelessWidget {
  const AppVisibilityIcon({
    required this.obscured,
    required this.color,
    this.size = 20,
    super.key,
  });

  /// `true` while the value is masked, so the plain eye is shown.
  final bool obscured;

  final Color color;
  final double size;

  static const String _maskedAsset = 'assets/icons/eye.png';
  static const String _visibleAsset = 'assets/icons/eye_off.png';

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      obscured ? _maskedAsset : _visibleAsset,
      width: size,
      height: size,
      color: color,
      colorBlendMode: BlendMode.srcIn,
      filterQuality: FilterQuality.high,
      gaplessPlayback: true,
      excludeFromSemantics: true,
    );
  }
}
