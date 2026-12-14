import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/l10n/app_strings.dart';
import 'lifecycle_gate.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';

class HrApp extends ConsumerWidget {
  const HrApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return LifecycleGate(
      child: MaterialApp.router(
        title: AppStrings.appTitle,
        debugShowCheckedModeBanner: false,
        // The whole UI is Indonesian, including built-in Material widgets such
        // as back-button tooltips and dialogs.
        locale: const Locale('id'),
        supportedLocales: const [Locale('id')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        // Flutter saves the navigation stack (and every RestorableProperty in
        // the tree) to Android's saved instance state from here.
        restorationScopeId: 'hr_app',
        // Light only: no dark theme and no theme choice, so the UI is
        // independent of the phone's dark-mode setting.
        theme: AppTheme.light,
        routerConfig: ref.watch(routerProvider),
      ),
    );
  }
}
