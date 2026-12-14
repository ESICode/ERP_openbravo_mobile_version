import 'package:flutter/material.dart';

/// Light-only palette shared by the dashboard and the profile screens.
///
/// The app has no dark theme, so these are plain constants rather than a
/// [ThemeExtension].
abstract final class AppPalette {
  static const Color accent = Color(0xFF2F63FF);
  static const Color accentDeep = Color(0xFF1B57E0);
  static const Color headerTop = Color(0xFF2F7BFF);

  static const Color ink = Color(0xFF0F172A);
  static const Color muted = Color(0xFF64748B);
  static const Color faint = Color(0xFF94A3B8);

  static const Color tile = Color(0xFFE9EEFE);
  static const Color border = Color(0xFFE6EDF9);
  static const Color field = Color(0xFFF4F7FD);
  static const Color pill = Color(0xFFE8EEFF);

  static const Color completeBackground = Color(0xFFDCF5E6);
  static const Color completeText = Color(0xFF17A05A);

  // Profile
  static const Color page = Colors.white;
  static const Color iconTile = Color(0xFFEAF0FF);
  static const Color cardBorder = Color(0xFFE9EEF6);
  static const Color fieldBorder = Color(0xFFDDE5F2);
  static const Color infoSurface = Color(0xFFEEF4FF);
  static const Color successSurface = Color(0xFFE7F7EE);
  static const Color success = Color(0xFF17A05A);
  static const Color dangerSurface = Color(0xFFFFE7E7);
  static const Color danger = Color(0xFFEF4444);
  static const Color dialogInk = Color(0xFF1E293B);

  // Activity priority
  static const Color priorityHigh = Color(0xFF7C3AED);
  static const Color priorityHighSurface = Color(0xFFF3E8FF);
  static const Color priorityMedium = Color(0xFFD98A1F);
  static const Color priorityMediumSurface = Color(0xFFFFF4E4);

  static const Gradient headerGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [headerTop, accentDeep],
  );

  static const List<BoxShadow> cardShadow = [
    BoxShadow(color: Color(0x140F172A), blurRadius: 18, offset: Offset(0, 8)),
  ];

  static const List<BoxShadow> softShadow = [
    BoxShadow(color: Color(0x0A0F172A), blurRadius: 12, offset: Offset(0, 4)),
  ];
}
