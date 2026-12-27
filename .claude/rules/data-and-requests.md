# Local data and requests

Default behaviour of every screen. Build it without being asked.

## Data layer

`data/datasources/` holds a remote **and** a local data source per feature
(contracts in `domain/datasources/`). Only the repository talks to both.

- Screen reads are `watch...` streams built with `cacheFirst`
  (`core/storage/cache_first.dart`): local copy first, server only when the copy
  is missing or older than `LocalCachePolicy.staleAfter` (5 minutes).
- Store through `LocalCache` (`core/storage/local_cache.dart`): encrypted, per
  language, wiped at session end. Never open a feature-owned box for this.
- Successful writes update the local copy (add, replace, remove).
- Searches and pages after the first are live, not stored.
- Never store secrets or one-time answers (OTP, payment) in the cache.

## Cubits and widgets

- Screen reads: `AsyncCubit.load((...{required forceRemote}) => useCase(...))`.
  `execute` is only for one-off calls that are not the screen's content.
- Paginated: `PaginatedAsyncCubit`, overriding `watchPage` with a `cacheFirst`
  stream for page 1.
- `AsyncBlocBuilder` and `PaginatedListWidget` already give pull-to-refresh. Do
  not add `RefreshIndicator` in a feature. Keep vertical scroll physics unset
  and wrap a fixed body (empty state) in `AppScrollableFill`.

## What the core already does

Do not rebuild these in a feature.

- Repeated pulls send only the first and last request (`RefreshThrottle`).
- Closing a cubit aborts its GETs (`ScreenCancelInterceptor`). Writes are never
  aborted.
- Open screens revalidate on app resume and reconnect (`RevalidationSignal`).
- Offline, the last stored data stays on screen.

A screen owns its cubit and closes it (`BlocProvider(create:)` or `dispose`);
otherwise nothing is cancelled.
