import 'dart:async';

import 'package:dio/dio.dart';

/// The reads started on behalf of one screen. Cubits run their calls inside
/// [run]; `ScreenCancelInterceptor` finds the scope there, so repositories and
/// data sources never pass cancel tokens around.
final class RequestScope {
  static const Symbol _zoneKey = #requestScope;

  static RequestScope? get current => Zone.current[_zoneKey] as RequestScope?;

  final Set<CancelToken> _tokens = {};
  bool _closed = false;

  bool get isClosed => _closed;

  R run<R>(R Function() body) => runZoned(body, zoneValues: {_zoneKey: this});

  void attach(CancelToken token) => _tokens.add(token);

  void close() {
    _closed = true;
    for (final token in _tokens) {
      if (!token.isCancelled) token.cancel('screen_closed');
    }
    _tokens.clear();
  }
}
