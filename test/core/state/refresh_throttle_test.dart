import 'dart:async';

import 'package:flutter_base/src/core/state/refresh_throttle.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a burst of pulls sends only the first and the last', (
    tester,
  ) async {
    final throttle = RefreshThrottle(quiet: const Duration(seconds: 2));
    addTearDown(throttle.dispose);
    final sent = <int>[];
    Future<void> pull(int n) => throttle.run(() async => sent.add(n));

    unawaited(pull(1));
    await tester.pump(const Duration(seconds: 1));
    unawaited(pull(2));
    await tester.pump(const Duration(seconds: 1));
    unawaited(pull(3));
    await tester.pump(const Duration(seconds: 1));
    expect(sent, [1]);
    await tester.pump(const Duration(seconds: 2));

    expect(sent, [1, 3]);
  });

  testWidgets('a pull during a slow request runs once after it', (
    tester,
  ) async {
    final throttle = RefreshThrottle(quiet: const Duration(seconds: 2));
    addTearDown(throttle.dispose);
    final first = Completer<void>();
    var trailing = 0;

    unawaited(throttle.run(() => first.future));
    unawaited(throttle.run(() async => trailing++));
    unawaited(throttle.run(() async => trailing++));
    await tester.pump(const Duration(seconds: 3));
    expect(trailing, 0);
    first.complete();
    await tester.pump(const Duration(seconds: 1));

    expect(trailing, 1);
  });

  testWidgets('a pull after a quiet period runs at once', (tester) async {
    final throttle = RefreshThrottle(quiet: const Duration(seconds: 2));
    addTearDown(throttle.dispose);
    var sent = 0;

    await throttle.run(() async => sent++);
    await tester.pump(const Duration(seconds: 3));
    unawaited(throttle.run(() async => sent++));

    expect(sent, 2);
    await tester.pump(const Duration(seconds: 3));
  });
}
