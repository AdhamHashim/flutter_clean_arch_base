import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../network/error/failures.dart';
import '../screen_data.dart';
import 'async_state.dart';

/// Reads one screen's data. [forceRemote] asks for a server answer even if the
/// local copy is still fresh.
typedef AsyncLoader<T> = Stream<Either<Failure, T>> Function({
  required bool forceRemote,
});

/// Base cubit for one-shot async data (GET single / GET list / mutation).
///
/// Screen reads go through [load] with a repository stream built on
/// `cacheFirst`: the local copy shows at once and the server is asked only when
/// needed. That also gives the screen pull-to-refresh ([refresh]), reload on
/// resume/reconnect, and request cancellation when the cubit closes.
///
/// Workflow
///   ```dart
///   @injectable
///   class XCubit extends AsyncCubit<List<X>> {
///     XCubit(this._watchXList);
///     final GetXListUseCase _watchXList;
///
///     Future<void> fetch() => load(
///       ({required forceRemote}) => _watchXList(forceRemote: forceRemote),
///     );
///   }
///   ```
abstract class AsyncCubit<T> extends Cubit<AsyncState<T>>
    with ScreenData<AsyncState<T>> {
  AsyncCubit() : super(const AsyncInitial()) {
    listenForRevalidation();
  }

  /// Last successful payload — kept across loading/error states so the UI
  /// can render the old data while refreshing.
  T? _last;
  bool _hasLast = false;
  int _operation = 0;
  int _running = 0;
  AsyncLoader<T>? _loader;
  T? get lastData => _last;

  /// True once [load] was called, so there is something to refresh.
  bool get canRefresh => _loader != null;

  /// Loads the screen and remembers how, for later refreshes.
  Future<void> load(AsyncLoader<T> loader) {
    _loader = loader;
    return _reload(forceRemote: false);
  }

  /// Asks the server again now (retry button).
  Future<void> reload() => _reload(forceRemote: true);

  /// Pull-to-refresh: repeated pulls send only the first and last request.
  Future<void> refresh() =>
      canRefresh ? refreshThrottle.run(reload) : Future<void>.value();

  @override
  Future<void> revalidate() =>
      _running > 0 ? Future<void>.value() : _reload(forceRemote: false);

  Future<void> _reload({required bool forceRemote}) {
    final loader = _loader;
    if (loader == null) return Future<void>.value();
    return _consume(() => loader(forceRemote: forceRemote));
  }

  /// Run a single call, emit Loading → Success/Failure based on the [Either].
  Future<void> execute(Future<Either<Failure, T>> Function() call) =>
      _consume(() => Stream.fromFuture(call()));

  Future<void> _consume(Stream<Either<Failure, T>> Function() open) async {
    if (isClosed) return;
    final operation = ++_operation;
    bool isStale() => isClosed || operation != _operation;
    emit(AsyncLoading<T>(previous: _last));
    _running++;
    try {
      await requestScope.run(() async {
        await for (final result in open()) {
          if (isStale()) break;
          _apply(result);
        }
      });
    } catch (error) {
      if (!isStale()) {
        _apply(
          Left(UnknownFailure(technical: 'Unexpected ${error.runtimeType}')),
        );
      }
    } finally {
      _running--;
    }
  }

  /// `CancelledFailure` is silent — it means a newer call superseded this
  /// one, so the cubit keeps its current state instead of flashing an error.
  void _apply(Either<Failure, T> result) {
    result.fold(
      (failure) {
        if (failure is CancelledFailure) {
          emit(!_hasLast ? AsyncInitial<T>() : AsyncSuccess<T>(_last as T));
          return;
        }
        emit(AsyncFailure<T>(failure, previous: _last));
      },
      (data) {
        _last = data;
        _hasLast = true;
        emit(AsyncSuccess<T>(data));
      },
    );
  }

  /// Local update without re-fetching (the CRUD rule: never re-fetch when
  /// you already know the new value — add/edit/delete locally).
  void setData(T data) {
    if (isClosed) return;
    _operation++;
    _last = data;
    _hasLast = true;
    emit(AsyncSuccess<T>(data));
  }

  /// Force a failure state (e.g. a validation error the cubit composes
  /// itself, with no API call behind it).
  void setFailure(Failure failure) {
    if (isClosed) return;
    _operation++;
    emit(AsyncFailure<T>(failure, previous: _last));
  }
}
