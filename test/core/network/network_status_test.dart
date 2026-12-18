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

  test('the reachability probe gates wifi connected without a route', () async {
    var reachable = false;
    var probes = 0;
    final status = ConnectivityNetworkStatus(
      check: () async => [ConnectivityResult.wifi],
      changes: () => const Stream<List<ConnectivityResult>>.empty(),
      probe: () async {
        probes++;
        return reachable;
      },
    );
    await status.start();
    addTearDown(status.dispose);

    expect(probes, 1);
    expect(status.isOnline, isFalse);

    reachable = true;
    await status.refresh(force: true);
    expect(probes, 2);
    expect(status.isOnline, isTrue);

    reachable = false;
    await status.refresh(force: true);
    expect(probes, 3);
    expect(status.isOnline, isFalse);
  });

  test('a connectivity change during the initial check wins over it', () async {
    final initialCheck = Completer<List<ConnectivityResult>>();
    final events = StreamController<List<ConnectivityResult>>();
    final status = ConnectivityNetworkStatus(
      check: () => initialCheck.future,
      changes: () => events.stream,
    );
    final starting = status.start();
    addTearDown(() async {
      status.dispose();
      await events.close();
    });

    await Future<void>.delayed(Duration.zero);
    events.add([ConnectivityResult.none]);
    await Future<void>.delayed(Duration.zero);
    expect(status.isOnline, isFalse);

    initialCheck.complete([ConnectivityResult.wifi]);
    await starting;
    expect(status.isOnline, isFalse);
  });

  test('refresh is throttled unless forced', () async {
    var now = DateTime(2026, 12, 18, 8);
    var checks = 0;
    var probes = 0;
    final status = ConnectivityNetworkStatus(
      check: () async {
        checks++;
        return [ConnectivityResult.wifi];
      },
      changes: () => const Stream<List<ConnectivityResult>>.empty(),
      probe: () async {
        probes++;
        return true;
      },
      recheckInterval: const Duration(seconds: 3),
      clock: () => now,
    );
    await status.start();
    addTearDown(status.dispose);

    expect((checks, probes), (1, 1));
    await status.refresh();
    expect((checks, probes), (1, 1));

    now = now.add(const Duration(seconds: 3));
    await status.refresh();
    expect((checks, probes), (2, 2));

    await status.refresh(force: true);
    expect((checks, probes), (3, 3));
  });

  test('connectivity returning re-probes and restores online state', () async {
    final controller = StreamController<List<ConnectivityResult>>();
    var reachable = false;
    var probes = 0;
    final status = ConnectivityNetworkStatus(
      check: () async => [ConnectivityResult.wifi],
      changes: () => controller.stream,
      probe: () async {
        probes++;
        return reachable;
      },
    );
    await status.start();
    addTearDown(() async {
      status.dispose();
      await controller.close();
    });

    expect(probes, 1);
    expect(status.isOnline, isFalse);

    reachable = true;
    controller.add([ConnectivityResult.mobile]);
    await Future<void>.delayed(const Duration(milliseconds: 1));
    expect(probes, 2);
    expect(status.isOnline, isTrue);

    controller.add([ConnectivityResult.none]);
    await Future<void>.delayed(Duration.zero);
    expect(status.isOnline, isFalse);
  });
}
