import 'package:flutter/material.dart';

import '../../app/theme/app_palette.dart';

/// Blue gradient header shared by the profile screens and full-screen features.
///
/// The main profile page uses [roundedBottom] and a fixed [height] so the
/// identity card can overlap it; the hub, form and leave pages let the header
/// size itself and keep a straight bottom edge.
class AppPageHeader extends StatelessWidget {
  const AppPageHeader({
    required this.title,
    required this.subtitle,
    required this.topInset,
    this.showBack = true,
    this.onBack,
    this.roundedBottom = false,
    this.height,
    this.titleSize = 21,
    this.subtitleIndent = true,
    super.key,
  });

  final String title;
  final String subtitle;
  final double topInset;
  final bool showBack;
  final VoidCallback? onBack;
  final bool roundedBottom;
  final double? height;
  final double titleSize;

  /// Aligns the subtitle under the title. When false it starts at the content
  /// edge, matching the leave-request mock.
  final bool subtitleIndent;

  @override
  Widget build(BuildContext context) {
    final horizontal = showBack ? 16.0 : 20.0;

    return Container(
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        gradient: AppPalette.headerGradient,
        borderRadius: roundedBottom
            ? const BorderRadius.vertical(bottom: Radius.circular(34))
            : null,
      ),
      padding: EdgeInsets.fromLTRB(horizontal, topInset + 12, 20, 22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (showBack) ...[
                _BackButton(onTap: onBack),
                const SizedBox(width: 6),
              ],
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: titleSize,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: showBack ? 8 : 6),
          Padding(
            padding: EdgeInsets.only(left: showBack && subtitleIndent ? 38 : 0),
            child: Text(
              subtitle,
              style: const TextStyle(
                color: Color(0xD9FFFFFF),
                fontSize: 13,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  const _BackButton({required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 32,
      height: 32,
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.white,
            size: 18,
          ),
        ),
      ),
    );
  }
}
