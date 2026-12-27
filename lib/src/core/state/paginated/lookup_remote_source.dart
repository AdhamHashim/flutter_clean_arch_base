import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';

import '../../../config/res/config_imports.dart';
import '../../network/base/base_remote_source.dart';
import '../../network/error/failures.dart';
import '../../network/http_method.dart';
import '../../storage/cache_first.dart';
import '../../storage/local_cache.dart';
import 'paginated_data.dart';
import 'pagination_meta.dart';

/// Generic HTTP source for paginated lookup / dropdown endpoints.
///
/// A single injectable singleton shared by every [PaginatedLookupCubit]
/// subclass — keeps Dio wiring out of individual cubits.
///
/// Each call to [fetchPage] is self-contained: the caller supplies the
/// endpoint URL, page number, an optional extra-params map, and a parser
/// function that turns the raw `data` node into a typed list.
@lazySingleton
class LookupRemoteSource extends BaseRemoteSource {
  LookupRemoteSource(this._cache);

  final LocalCache _cache;

  /// Fetch one page of items for a paginated lookup endpoint.
  ///
  /// Pagination query params (`page`, `paginate`) come from
  /// [ConstantManager.paginateJson]. Extra filters can be merged via
  /// [extraParams] (e.g. `{'country_id': 3}`).
  ///
  /// The response is expected to follow the project standard:
  /// ```json
  /// { "data": [...], "pagination": { ... } }
  /// ```
  /// Both `pagination` and `meta` keys are accepted.
  Future<Either<Failure, PaginatedData<T>>> fetchPage<T>({
    required String endpoint,
    required int page,
    required List<T> Function(dynamic) itemsFromRoot,
    Map<String, dynamic> extraParams = const {},
  }) => request<PaginatedData<T>>(
    method: HttpMethod.get,
    endpoint: endpoint,
    queryParameters: _query(page, extraParams),
    fromJson: (json) => _parse(json, itemsFromRoot),
  );

  /// Page 1 through the local copy: a dropdown opens at once, works offline and
  /// does not ask the server again while the copy is fresh.
  Stream<Either<Failure, PaginatedData<T>>> watchFirstPage<T>({
    required String endpoint,
    required List<T> Function(dynamic) itemsFromRoot,
    Map<String, dynamic> extraParams = const {},
    bool forceRemote = false,
  }) {
    final cacheKey =
        'lookup:${Uri(path: endpoint, queryParameters: {for (final entry in extraParams.entries) entry.key: '${entry.value}'})}';
    return cacheFirst<Object?>(
      forceRemote: forceRemote,
      revision: () => _cache.revision,
      readLocal: () async {
        final cached = await _cache.read(cacheKey);
        if (cached == null) return null;
        try {
          _parse(cached.data, itemsFromRoot);
        } catch (_) {
          return null; // The entity changed since it was stored.
        }
        return cached;
      },
      fetchRemote: () => request<Object?>(
        method: HttpMethod.get,
        endpoint: endpoint,
        queryParameters: _query(1, extraParams),
        fromJson: (json) {
          _parse(json, itemsFromRoot); // Never store what cannot be parsed.
          return json;
        },
      ),
      saveLocal: (json) => _cache.write(cacheKey, json),
    ).map((result) => result.map((json) => _parse(json, itemsFromRoot)));
  }

  Map<String, dynamic> _query(int page, Map<String, dynamic> extraParams) => {
    ...ConstantManager.paginateJson(page)!,
    ...extraParams,
  };

  PaginatedData<T> _parse<T>(
    dynamic json,
    List<T> Function(dynamic) itemsFromRoot,
  ) {
    if (json is! Map<String, dynamic>) return PaginatedData<T>.initial();
    final rawData = json['data'];
    final items = itemsFromRoot(rawData is List ? rawData : (rawData ?? json));
    final pJson = json['pagination'] ?? json['meta'];
    final meta = pJson is Map<String, dynamic>
        ? PaginationMeta.fromJson(pJson)
        : const PaginationMeta.empty();
    return PaginatedData<T>(items: items, meta: meta);
  }
}
