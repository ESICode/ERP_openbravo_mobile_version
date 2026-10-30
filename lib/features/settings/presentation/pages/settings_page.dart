import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/theme_controller.dart';
import '../../../../core/config/env.dart';
import '../../../../core/l10n/app_strings.dart';

/// A normal pushed page: the dashboard stays underneath and back pops Settings.
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final mode = ref.watch(themeControllerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.settings)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          const _SectionHeader(title: AppStrings.appearance),
          SegmentedButton<ThemeMode>(
            segments: const [
              ButtonSegment(
                value: ThemeMode.system,
                label: Text(AppStrings.system),
              ),
              ButtonSegment(
                value: ThemeMode.light,
                label: Text(AppStrings.light),
              ),
              ButtonSegment(
                value: ThemeMode.dark,
                label: Text(AppStrings.dark),
              ),
            ],
            selected: {mode},
            onSelectionChanged: (selection) => ref
                .read(themeControllerProvider.notifier)
                .setMode(selection.first),
          ),
          const SizedBox(height: 24),
          const _SectionHeader(title: AppStrings.about),
          Text(
            '${AppStrings.authMode}: ${Env.authMode}',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 4),
          Text(AppStrings.version, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 4),
      child: Text(
        title.toUpperCase(),
        style: theme.textTheme.labelSmall?.copyWith(
          letterSpacing: 1.1,
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
