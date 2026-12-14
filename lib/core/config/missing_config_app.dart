import 'package:flutter/material.dart';

import 'api_facade.dart';

/// Shown instead of the app when the build has no API configuration.
///
/// Endpoints are built from `ERP_BASE_URL` and the `API_*` values, which are
/// supplied with `--dart-define-from-file=.env`. Without them every request
/// would fail with an opaque network error, so startup stops here and explains
/// exactly what is missing.
class MissingConfigApp extends StatelessWidget {
  const MissingConfigApp({super.key});

  @override
  Widget build(BuildContext context) {
    final missing = ApiFacade.missingKeys;

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.settings_ethernet, size: 48),
                    const SizedBox(height: 16),
                    Text(
                      'Configuration missing',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'This build has no API addresses. Run it with an .env '
                      'file so the app knows which servers to call.',
                    ),
                    const SizedBox(height: 16),
                    if (missing.isNotEmpty) ...[
                      const Text('Missing:'),
                      const SizedBox(height: 4),
                      for (final key in missing) Text('• $key'),
                      const SizedBox(height: 16),
                    ],
                    const SelectableText(
                      'flutter run --dart-define-from-file=.env',
                      style: TextStyle(fontFamily: 'monospace'),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Copy .env.example to .env and fill in the hosts.',
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
