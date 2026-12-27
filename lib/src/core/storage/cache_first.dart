import 'package:dartz/dartz.dart';

import '../network/error/failures.dart';
import 'cached.dart';
import 'local_cache_policy.dart';

/// The read path of every repository: show what is stored, then ask the server
/// only when the stored copy is missing or old.
///
/// Emits the local copy first (if any), then the server answer (if a request
/// was needed). Offline, the local copy stays on screen and the failure follows
/// it. [forceRemote] is pull-to-refresh and retry: it goes straight to the
/// server.
///
/// [revision] changes whenever the local data is edited or wiped. An answer
/// requested before such a change is shown but not stored, so it cannot bring
/// back a deleted row or a signed-out user's data.
Stream<Either<Failure, T>> cacheFirst<T>({
  required Future<Cached<T>?> Function() readLocal,
  required Future<Either<Failure, T>> Function() fetchRemote,
  required Future<void> Function(T data) saveLocal,
  required int Function() revision,
  bool forceRemote = false,
  Duration staleAfter = LocalCachePolicy.staleAfter,
}) async* {
  if (!forceRemote) {
    final cached = await readLocal();
    if (cached != null) {
      yield Right(cached.data);
      if (!cached.isOlderThan(staleAfter)) return;
    }
  }

  final requestedAt = revision();
  final result = await fetchRemote();
  await result.fold((_) async {}, (data) async {
    if (revision() == requestedAt) await saveLocal(data);
  });
  yield result;
}
