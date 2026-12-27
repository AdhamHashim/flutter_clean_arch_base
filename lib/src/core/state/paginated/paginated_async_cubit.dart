import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../shared/extensions/base_state.dart';
import '../../network/error/failures.dart';
import '../screen_data.dart';
import 'paginated_data.dart';
import 'paginated_state.dart';

/// Base cubit for paginated lists.
///
/// Subclasses implement [fetchPage] — "given a page number (and optional
/// filter key), hit the API and return a [PaginatedData] with the items
/// and the meta". This class wires:
///   - first-page load → `BaseStatus.loading`
///   - subsequent pages → `BaseStatus.loadingMore` (list stays visible)
///   - pull-to-refresh → reloads page 1 keeping the items on screen; repeated
///     pulls send only the first and last request
///   - local copy first → override [watchPage] with a `cacheFirst` repository
///     stream so page 1 shows offline and is not re-requested while fresh
///   - closing the cubit cancels its requests
///   - failure during load-more → keeps the items, marks state as error
///     so the UI can show an inline retry tile
///   - silent cancellation → ignores [CancelledFailure]
///   - filter key support → e.g. order status, category tab. Stored
///     across loadMore so we don't fetch the wrong slice mid-scroll.
///
/// Usage
///   ```dart
///   @injectable
///   class ProductsListCubit extends PaginatedAsyncCubit<ProductEntity> {
///     ProductsListCubit(this._repo);
///     final ProductsRepository _repo;
///
///     @override
///     Future<Either<Failure, PaginatedData<ProductEntity>>> fetchPage(
///       int page, {
///       String? filterKey,
///     }) {
///       return _repo.getProductsPaginated(page: page, status: filterKey);
///     }
///   }
///   ```
abstract class PaginatedAsyncCubit<T> extends Cubit<PaginatedState<T>>
    with ScreenData<PaginatedState<T>> {
  PaginatedAsyncCubit() : super(PaginatedState<T>.initial()) {
    listenForRevalidation();
  }

  String? _filterKey;
  bool _isFetching = false;
  int _operation = 0;
  bool _hasRequested = false;
  bool _hasLoaded = false;
  bool _firstPageFailed = false;

  // ── Read-only sugar ───────────────────────────────────────────────

  String? get filterKey => _filterKey;
  int get currentPage => state.data.meta.currentPage;
  bool get hasMore => !state.data.meta.isLastPage;
  bool get canLoadMore =>
      hasMore && !state.isLoadingMore && !state.isFirstLoad && !_isFetching;

  // ── Subclass contract ─────────────────────────────────────────────

  /// Fetch a single page. Must return the items for that page plus the
  /// pagination meta so the cubit knows whether to allow [loadMore].
  Future<Either<Failure, PaginatedData<T>>> fetchPage(
    int page, {
    String? filterKey,
  });

  /// The page as this screen should see it: by default the server answer only.
  Stream<Either<Failure, PaginatedData<T>>> watchPage(
    int page, {
    String? filterKey,
    bool forceRemote = false,
  }) => Stream.fromFuture(fetchPage(page, filterKey: filterKey));

  // ── Public API ────────────────────────────────────────────────────

  /// Initial fetch or full reset. Items of the same filter stay on screen.
  Future<void> fetchInitialData({
    String? filterKey,
    bool forceRemote = false,
  }) async {
    if (isClosed) return;
    final operation = ++_operation;
    bool isStale() => isClosed || operation != _operation;
    final keepItems = _hasLoaded && filterKey == _filterKey;
    _isFetching = true;
    _hasRequested = true;
    _firstPageFailed = false;
    _filterKey = filterKey;

    emit(
      state.copyWith(
        status: BaseStatus.loading,
        data: keepItems ? null : PaginatedData<T>.initial(),
        clearFailure: true,
      ),
    );

    try {
      await requestScope.run(() async {
        await for (final result in watchPage(
          1,
          filterKey: filterKey,
          forceRemote: forceRemote,
        )) {
          if (isStale()) break;
          _applyFirstPage(result);
        }
      });
    } catch (error) {
      if (!isStale()) {
        _applyFirstPage(
          Left(UnknownFailure(technical: 'Unexpected ${error.runtimeType}')),
        );
      }
    }
    if (isStale()) return;
    _isFetching = false;
    // Rebuilds the list once loading more is allowed again.
    if (state.isRefreshing) emit(state.copyWith(isRefreshing: false));
  }

  void _applyFirstPage(Either<Failure, PaginatedData<T>> result) {
    result.fold(
      (failure) {
        if (failure is CancelledFailure) {
          emit(
            state.copyWith(
              status: state.data.items.isEmpty
                  ? BaseStatus.initial
                  : BaseStatus.success,
              isRefreshing: false,
              clearFailure: true,
            ),
          );
          return;
        }
        _firstPageFailed = true;
        emit(
          state.copyWith(
            status: BaseStatus.error,
            failure: failure,
            isRefreshing: false,
          ),
        );
      },
      (page) {
        _hasLoaded = true;
        emit(
          PaginatedState<T>(
            data: page,
            status: BaseStatus.success,
            isRefreshing: true,
          ),
        );
      },
    );
  }

  /// Append the next page. No-op when:
  ///   - the API said there are no more pages,
  ///   - or another fetch is already in flight.
  Future<void> loadMore() async {
    if (!canLoadMore) return;
    if (isClosed) return;
    final operation = ++_operation;
    _isFetching = true;
    _firstPageFailed = false;

    emit(state.copyWith(status: BaseStatus.loadingMore, clearFailure: true));

    final nextPage = state.data.meta.currentPage + 1;
    late final Either<Failure, PaginatedData<T>> result;
    try {
      result = await requestScope.run(
        () => fetchPage(nextPage, filterKey: _filterKey),
      );
    } catch (error) {
      result = Left(
        UnknownFailure(technical: 'Unexpected ${error.runtimeType}'),
      );
    }
    if (isClosed || operation != _operation) return;
    _isFetching = false;

    result.fold(
      (failure) {
        if (failure is CancelledFailure) {
          emit(state.copyWith(status: BaseStatus.success));
          return;
        }
        // Keep the list visible — the UI shows a footer error tile so the
        // user can retry without losing scroll position.
        emit(state.copyWith(status: BaseStatus.error, failure: failure));
      },
      (page) => emit(
        state.copyWith(
          data: state.data.addItems(page.items, page.meta),
          status: BaseStatus.success,
        ),
      ),
    );
  }

  /// Pull-to-refresh — ask the server for page 1, preserving the filter key.
  Future<void> refresh() => refreshThrottle.run(reload);

  Future<void> reload() =>
      fetchInitialData(filterKey: _filterKey, forceRemote: true);

  /// Retries whatever failed last: page 1 or the next page.
  Future<void> retry() => _firstPageFailed ? reload() : loadMore();

  /// Leaves a reader who is past page 1 where they are.
  @override
  Future<void> revalidate() async {
    if (!_hasRequested || _isFetching || currentPage > 1) return;
    await fetchInitialData(filterKey: _filterKey);
  }

  // ── Local list mutations (optimistic flows) ───────────────────────

  /// A local mutation supersedes any fetch still in flight: its result is
  /// discarded (see the `operation` guards above), so it can never emit the
  /// state that would end a loading phase. The mutation therefore settles the
  /// loading status itself; otherwise `loading` (skeleton) or `loadingMore`
  /// (footer spinner, which also blocks [canLoadMore]) would last forever.
  BaseStatus _statusAfterLocalMutation() {
    _operation++;
    _isFetching = false;
    final status = state.status;
    return status.isLoading || status.isLoadingMore
        ? BaseStatus.success
        : status;
  }

  void insertLocal(T item, {int at = 0}) {
    if (isClosed) return;
    final status = _statusAfterLocalMutation();
    final items = [...state.data.items]..insert(at, item);
    emit(
      state.copyWith(
        data: state.data.copyWith(items: items),
        status: status,
        isRefreshing: false,
      ),
    );
  }

  void updateLocal(bool Function(T) where, T Function(T) update) {
    if (isClosed) return;
    final status = _statusAfterLocalMutation();
    final items = state.data.items
        .map((e) => where(e) ? update(e) : e)
        .toList();
    emit(
      state.copyWith(
        data: state.data.copyWith(items: items),
        status: status,
        isRefreshing: false,
      ),
    );
  }

  void removeLocal(bool Function(T) where) {
    if (isClosed) return;
    final status = _statusAfterLocalMutation();
    final items = state.data.items.where((e) => !where(e)).toList();
    emit(
      state.copyWith(
        data: state.data.copyWith(items: items),
        status: status,
        isRefreshing: false,
      ),
    );
  }
}
