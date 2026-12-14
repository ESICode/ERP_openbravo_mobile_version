import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/l10n/app_strings.dart';

/// Branded first frame shown while the restored session is resolved.
///
/// The native Android and iOS launch screens use the same artwork: a pale blue
/// wash, a soft glow, two rings and the ESI ERP wordmark. The router keeps this
/// page up until AuthController resolves, so there is never a login flash.
class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  static const Color _backgroundTop = Color(0xFFF7FAFF);
  static const Color _backgroundMid = Color(0xFFFBFDFF);
  static const Color _backgroundBottom = Color(0xFFFFFFFF);

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: _backgroundBottom,
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [_backgroundTop, _backgroundMid, _backgroundBottom],
              stops: [0, 0.55, 1],
            ),
          ),
          child: Center(
            child: OverflowBox(
              minWidth: 414,
              maxWidth: 414,
              minHeight: 414,
              maxHeight: 414,
              child: Image.asset(
                'assets/branding/splash_art.png',
                fit: BoxFit.contain,
                filterQuality: FilterQuality.high,
                semanticLabel: AppStrings.appTitle,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
