import 'package:flutter/material.dart';

import '../../app/theme/app_palette.dart';
import '../l10n/app_strings.dart';

/// The five destinations of the signed-in shell.
enum AppTab { home, applications, activity, profile }

/// White bottom bar with four destinations and the floating scan button.
///
/// Shared by the dashboard and the profile screens so the selected tab can
/// follow the user through both.
class AppBottomBar extends StatelessWidget {
  const AppBottomBar({
    required this.selected,
    required this.onHome,
    required this.onApplications,
    required this.onScan,
    required this.onActivity,
    required this.onProfile,
    super.key,
  });

  final AppTab selected;
  final VoidCallback onHome;
  final VoidCallback onApplications;
  final VoidCallback onScan;
  final VoidCallback onActivity;
  final VoidCallback onProfile;

  static const double _barHeight = 66;

  /// The attendance button image includes its own shadow padding, so the box
  /// is larger than the visible circle and keeps the same floating position.
  static const double _scanSize = 82;

  /// How much of the scan button floats above the bar.
  static const double _scanLift = 33;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return SizedBox(
      height: _scanLift + _barHeight + bottomInset,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              height: _barHeight + bottomInset,
              padding: EdgeInsets.only(bottom: bottomInset),
              decoration: const BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Color(0x140F172A),
                    blurRadius: 20,
                    offset: Offset(0, -4),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: Row(
                  children: [
                    Expanded(
                      child: _BarItem(
                        icon: Icons.grid_view_rounded,
                        selectedIcon: Icons.grid_view_rounded,
                        label: AppStrings.home,
                        selected: selected == AppTab.home,
                        onTap: onHome,
                      ),
                    ),
                    Expanded(
                      child: _BarItem(
                        icon: Icons.work_outline_rounded,
                        selectedIcon: Icons.work_rounded,
                        label: AppStrings.applications,
                        selected: selected == AppTab.applications,
                        onTap: onApplications,
                      ),
                    ),
                    const Expanded(child: SizedBox.shrink()),
                    Expanded(
                      child: _BarItem(
                        icon: Icons.favorite_border_rounded,
                        selectedIcon: Icons.favorite_rounded,
                        label: AppStrings.activity,
                        selected: selected == AppTab.activity,
                        onTap: onActivity,
                      ),
                    ),
                    Expanded(
                      child: _BarItem(
                        icon: Icons.person_outline_rounded,
                        selectedIcon: Icons.person_rounded,
                        label: AppStrings.profile,
                        selected: selected == AppTab.profile,
                        onTap: onProfile,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Center(
              child: SizedBox(
                width: _scanSize,
                height: _scanSize,
                child: _ScanButton(onTap: onScan),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BarItem extends StatelessWidget {
  const _BarItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.onTap,
    required this.selected,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppPalette.accent : AppPalette.faint;

    return InkResponse(
      onTap: onTap,
      radius: 34,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(selected ? selectedIcon : icon, size: 21, color: color),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _ScanButton extends StatelessWidget {
  const _ScanButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Image.asset(
          'assets/icons/tombol_presensi.png',
          width: AppBottomBar._scanSize,
          height: AppBottomBar._scanSize,
          fit: BoxFit.contain,
        ),
      ),
    );
  }
}
