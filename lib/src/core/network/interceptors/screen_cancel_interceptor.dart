import 'package:dio/dio.dart';

import '../cancel/request_scope.dart';

/// Ties every GET to the screen that asked for it, so leaving the screen
/// before the answer arrives aborts the request.
///
/// Writes are left alone on purpose: the server may already be processing them.
/// Must stay first in the chain, so a queued interceptor cannot change the zone
/// before the scope is read.
class ScreenCancelInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final scope = RequestScope.current;
    if (scope == null || options.method.toUpperCase() != 'GET') {
      return handler.next(options);
    }
    if (scope.isClosed) {
      return handler.reject(
        DioException.requestCancelled(
          requestOptions: options,
          reason: 'screen_closed',
        ),
      );
    }
    scope.attach(options.cancelToken ??= CancelToken());
    handler.next(options);
  }
}
