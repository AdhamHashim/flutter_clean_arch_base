import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../src/core/network/network_info.dart';
import '../../src/core/state/revalidation_signal.dart';

AppLifecycleListener? _lifecycle;
StreamSubscription<bool>? _connectivity;

/// Open screens refresh stale data when the app resumes or reconnects.
/// Both listeners live as long as the app; calling this twice adds nothing.
void listenForRevalidationTriggers() {
  final signal = RevalidationSignal.instance;
  _lifecycle ??= AppLifecycleListener(onResume: signal.notify);
  _connectivity ??= NetworkInfo().onStatusChange
      .where((online) => online)
      .listen((_) => signal.notify());
}
