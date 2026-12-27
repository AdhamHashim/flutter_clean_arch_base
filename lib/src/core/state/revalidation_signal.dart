import 'dart:async';

/// "Stored data may be old now": the app came back to the foreground or the
/// connection returned. Open screens reload; the age rule in `cacheFirst`
/// decides whether that costs a request.
final class RevalidationSignal {
  RevalidationSignal._();

  static final RevalidationSignal instance = RevalidationSignal._();

  final StreamController<void> _controller = StreamController<void>.broadcast();

  Stream<void> get stream => _controller.stream;

  void notify() => _controller.add(null);
}
