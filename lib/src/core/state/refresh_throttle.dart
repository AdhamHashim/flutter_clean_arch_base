import 'dart:async';

/// Lets only the first and the last pull of a burst reach the server.
///
/// The first call runs at once. Calls made while it is running, or within
/// [quiet] of the previous call, are folded into one trailing run that starts
/// when the burst goes quiet.
final class RefreshThrottle {
  RefreshThrottle({this.quiet = const Duration(seconds: 3)});

  /// How long a folded call keeps the refresh indicator visible.
  static const Duration _acknowledge = Duration(milliseconds: 400);

  final Duration quiet;

  Timer? _burst;
  Future<void>? _running;
  Future<void> Function()? _trailing;

  Future<void> run(Future<void> Function() action) {
    final inBurst = _burst != null || _running != null;
    _burst?.cancel();
    _burst = Timer(quiet, () {
      _burst = null;
      _flush();
    });
    if (!inBurst) return _start(action);
    _trailing = action;
    return _running ?? Future<void>.delayed(_acknowledge);
  }

  Future<void> _start(Future<void> Function() action) {
    return _running = action().whenComplete(() {
      _running = null;
      _flush();
    });
  }

  void _flush() {
    final action = _trailing;
    if (action == null || _burst != null || _running != null) return;
    _trailing = null;
    unawaited(_start(action));
  }

  void dispose() {
    _burst?.cancel();
    _burst = null;
    _trailing = null;
  }
}
