import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/app/theme/app_theme.dart';
import 'package:hr_app/core/widgets/app_bottom_bar.dart';

void main() {
  testWidgets('scan button uses the attendance button image', (tester) async {
    var scans = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          bottomNavigationBar: AppBottomBar(
            selected: AppTab.home,
            onHome: () {},
            onApplications: () {},
            onScan: () => scans++,
            onActivity: () {},
            onProfile: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final icon = find.byWidgetPredicate(
      (widget) =>
          widget is Image &&
          widget.image is AssetImage &&
          (widget.image as AssetImage).assetName ==
              'assets/icons/tombol_presensi.png',
    );

    expect(icon, findsOneWidget);
    expect(find.byIcon(Icons.qr_code_scanner_rounded), findsNothing);

    await tester.tap(icon);
    expect(scans, 1);
  });
}
