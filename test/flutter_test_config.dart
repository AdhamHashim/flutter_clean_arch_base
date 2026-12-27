import 'dart:async';

import 'package:leak_tracker_flutter_testing/leak_tracker_flutter_testing.dart';

/// Every widget test fails when something is left undisposed
/// (.claude/rules/performance.md).
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  LeakTesting.enable();
  LeakTesting.settings = LeakTesting.settings.withIgnored(
    createdByTestHelpers: true,
    // The framework image cache keeps decoded images alive on purpose.
    classes: ['ImageStreamCompleterHandle', '_LiveImage'],
  );
  await testMain();
}
