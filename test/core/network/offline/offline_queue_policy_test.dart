import 'package:flutter_base/src/core/network/offline/offline_queue_policy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a 2xx PHP rejection is dropped, not reported as success', () {
    for (final key in ['fail', 'blocked', 'unauthorized', 'needActive']) {
      expect(OfflineQueuePolicy.isRejectedEnvelopeKey(key), isTrue);
      expect(OfflineQueuePolicy.isRetryableEnvelopeKey(key), isFalse);
    }
  });

  test('unauthenticated and exception are retried', () {
    for (final key in ['unauthenticated', 'exception']) {
      expect(OfflineQueuePolicy.isRetryableEnvelopeKey(key), isTrue);
      expect(OfflineQueuePolicy.isRejectedEnvelopeKey(key), isFalse);
    }
  });

  test('success and non-envelope bodies are neither', () {
    for (final key in ['success', null]) {
      expect(OfflineQueuePolicy.isRejectedEnvelopeKey(key), isFalse);
      expect(OfflineQueuePolicy.isRetryableEnvelopeKey(key), isFalse);
    }
  });
}
