import '../php/php_response_keys.dart';

/// Retry rules of the offline queue.
abstract final class OfflineQueuePolicy {
  /// A write that failed this many times is dropped and reported.
  static const int maxRetries = 5;

  /// 4xx responses that will not succeed on replay. 408 (timeout), 425 (too
  /// early) and 429 (rate limited) describe the moment, not the request, so
  /// the user's offline write must be kept and retried instead of lost.
  static bool isPermanentClientError(int code) =>
      code >= 400 && code < 500 && code != 408 && code != 425 && code != 429;

  /// PHP envelope keys that reject this exact write although the status is 2xx.
  static bool isRejectedEnvelopeKey(String? key) => const {
    PhpResponseKeys.fail,
    PhpResponseKeys.blocked,
    PhpResponseKeys.unauthorized,
    PhpResponseKeys.needActive,
  }.contains(key);

  /// PHP envelope keys that may succeed on a later attempt.
  static bool isRetryableEnvelopeKey(String? key) =>
      key == PhpResponseKeys.unauthenticated ||
      key == PhpResponseKeys.exception;
}
