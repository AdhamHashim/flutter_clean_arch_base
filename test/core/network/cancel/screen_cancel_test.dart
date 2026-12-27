import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_base/src/core/network/interceptors/screen_cancel_interceptor.dart';
import 'package:flutter_base/src/core/state/async/async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_base/src/core/network/error/failures.dart';

/// Never answers; records whether the client aborted the request.
final class _HangingAdapter implements HttpClientAdapter {
  final Completer<void> sent = Completer<void>();
  final List<String> aborted = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) {
    unawaited(cancelFuture?.then((_) => aborted.add(options.method)));
    if (!sent.isCompleted) sent.complete();
    return Completer<ResponseBody>().future;
  }

  @override
  void close({bool force = false}) {}
}

final class _Cubit extends AsyncCubit<String> {}

void main() {
  late _HangingAdapter adapter;
  late Dio dio;

  setUp(() {
    adapter = _HangingAdapter();
    dio = Dio()
      ..httpClientAdapter = adapter
      ..interceptors.add(ScreenCancelInterceptor());
  });

  Future<Either<Failure, String>> call(String method) async {
    try {
      await dio.request<String>(
        'https://test.invalid/',
        options: Options(method: method),
      );
      return const Right('ok');
    } on DioException catch (error) {
      expect(CancelToken.isCancel(error), isTrue);
      return const Left(CancelledFailure());
    }
  }

  test('closing the screen cubit aborts its GET', () async {
    final cubit = _Cubit();
    final run = cubit.execute(() => call('GET'));
    await adapter.sent.future;

    await cubit.close();
    await run;

    expect(adapter.aborted, ['GET']);
  });

  test('a write is never aborted by leaving the screen', () async {
    final cubit = _Cubit();
    unawaited(cubit.execute(() => call('POST')));
    await adapter.sent.future;

    await cubit.close();
    await pumpEventQueue();

    expect(adapter.aborted, isEmpty);
  });
}
