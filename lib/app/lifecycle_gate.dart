import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/error/errors.dart';
import '../core/logging/app_log.dart';
import '../core/network/network_status.dart';
import '../core/runtime/app_runtime.dart';
import '../features/auth/presentation/state/auth_controller.dart';

/// Validates the restored session whenever the app returns to the foreground.
///
/// Nothing is flushed on pause: every durable value is written at the moment it
/// changes, because Android may kill the process without calling `detached`.
class LifecycleGate extends ConsumerStatefulWidget {
  const LifecycleGate({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<LifecycleGate> createState() => _LifecycleGateState();
}

class _LifecycleGateState extends ConsumerState<LifecycleGate> {
  late final AppLifecycleListener _listener;

  @override
  void initState() {
    super.initState();
    _listener = AppLifecycleListener(onResume: _onResume);

    // Validate the restored session once, after the first frame. Doing it in
    // `build` would re-run on every rebuild; doing it before the frame would
    // block startup on the network.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _onResume();
    });
  }

  void _onResume() {
    unawaited(_refreshNetworkThenSession());
  }

  Future<void> _refreshNetworkThenSession() async {
    final status = ref.read(appRuntimeProvider).networkStatus;
    if (status is NetworkStatusRefresher) {
      await status.refresh(force: true);
    }
    await _revalidateRestoredSession();
  }

  Future<void> _revalidateRestoredSession() async {
    try {
      // Bootstrap no longer waits for the local restore, so the post-frame
      // callback can run while it is still in flight. Waiting for it here keeps
      // the "validate once after launch" behaviour without delaying the frame.
      final session = await ref.read(authControllerProvider.future);
      if (!mounted || session == null) return;
      await ref.read(authControllerProvider.notifier).revalidate();
    } on Failure {
      // A rejected login or a failed restore leaves the provider in an error
      // state; the router already sends the user to login. Not a log-worthy
      // event, and logging it would bury real problems in noise.
    } on Object catch (error) {
      AppLog.of('lifecycle').warning('session unavailable', error);
    }
  }

  @override
  void dispose() {
    _listener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
