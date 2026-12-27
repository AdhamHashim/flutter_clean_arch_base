import 'cached.dart';

/// On-device store for server answers, used by the local data source of every
/// feature. Values are JSON-encodable. Entries are kept per language because
/// the server localizes its answers; [update] and [remove] apply to all of them.
///
/// The cache is wiped when the session ends. It never throws: a device that
/// cannot store data behaves as if the cache were empty.
abstract interface class LocalCache {
  /// Changes on every [update], [remove] and [clear].
  int get revision;

  Future<Cached<Object?>?> read(String key);

  Future<void> write(String key, Object? json);

  /// Edits a stored value without renewing its age.
  Future<void> update(String key, Object? Function(Object? json) change);

  Future<void> remove(String key);

  Future<void> clear();
}
