import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/app/theme/app_theme.dart';
import 'package:hr_app/core/widgets/app_button.dart';

void main() {
  testWidgets('AppButton reports taps and blocks them while busy', (
    tester,
  ) async {
    var taps = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: AppButton(label: 'Sign in', onPressed: () => taps++),
        ),
      ),
    );

    await tester.tap(find.text('Sign in'));
    expect(taps, 1);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: AppButton(
            label: 'Sign in',
            isLoading: true,
            onPressed: () => taps++,
          ),
        ),
      ),
    );

    await tester.tap(find.byType(AppButton));
    expect(taps, 1, reason: 'busy buttons must ignore taps');
  });
}
