import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/core/network/network_status.dart';

void main() {
  test('start reports offline when the platform has no interface', () async {
    final status = ConnectivityNetworkStatus(
      check: () async => [ConnectivityResult.none],
      changes: () => const Stream<List<ConnectivityResult>>.empty(),
    );
    await status.start();
    addTearDown(status.dispose);

    expect(status.isOnline, isFalse);
  });

  test('start reports online for wifi and mobile interfaces', () async {
    final status = ConnectivityNetworkStatus(
      check: () async => [ConnectivityResult.wifi],
      changes: () => const Stream<List<ConnectivityResult>>.empty(),
    );
    await status.start();
    addTearDown(status.dispose);

    expect(status.isOnline, isTrue);
  });

  test(
    'a connection failure blocks requests until the cooldown ends',
    () async {
      var now = DateTime(2026, 12, 17, 8);
      final status = ConnectivityNetworkStatus(
        check: () async => [ConnectivityResult.mobile],
        changes: () => const Stream<List<ConnectivityResult>>.empty(),
        failureCooldown: const Duration(seconds: 5),
        clock: () => now,
      );
      await status.start();
      addTearDown(status.dispose);

      status.markOffline();
      expect(status.isOnline, isFalse);

      now = now.add(const Duration(seconds: 4));
      expect(status.isOnline, isFalse);

      now = now.add(const Duration(seconds: 2));
      expect(status.isOnline, isTrue);

      status.markOffline();
      expect(status.isOnline, isFalse);
      status.markOnline();
      expect(status.isOnline, isTrue);
    },
  );

  test('connectivity changes update the online state', () async {
    final controller = StreamController<List<ConnectivityResult>>();
    final status = ConnectivityNetworkStatus(
      check: () async => [ConnectivityResult.wifi],
      changes: () => controller.stream,
    );
    await status.start();
    addTearDown(() async {
      status.dispose();
      await controller.close();
    });

    expect(status.isOnline, isTrue);

    controller.add([ConnectivityResult.none]);
    await Future<void>.delayed(Duration.zero);
    expect(status.isOnline, isFalse);

    controller.add([ConnectivityResult.mobile]);
    await Future<void>.delayed(Duration.zero);
    expect(status.isOnline, isTrue);
  });
}
