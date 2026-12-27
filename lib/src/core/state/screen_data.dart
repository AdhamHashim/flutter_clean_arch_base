import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../network/cancel/request_scope.dart';
import 'refresh_throttle.dart';
import 'revalidation_signal.dart';

/// What every data cubit owes its screen: its reads are cancelled when it
/// closes, repeated pulls are throttled, and it reloads stale data when the app
/// resumes or reconnects.
mixin ScreenData<S> on BlocBase<S> {
  final RequestScope requestScope = RequestScope();
  final RefreshThrottle refreshThrottle = RefreshThrottle();
  StreamSubscription<void>? _revalidation;

  /// Reloads without forcing a request. Must do nothing before the first load.
  Future<void> revalidate();

  void listenForRevalidation() {
    _revalidation = RevalidationSignal.instance.stream.listen(
      (_) => unawaited(revalidate()),
    );
  }

  @override
  Future<void> close() {
    requestScope.close();
    refreshThrottle.dispose();
    unawaited(_revalidation?.cancel());
    return super.close();
  }
}
