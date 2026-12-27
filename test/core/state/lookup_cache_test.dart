import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter_base/src/core/network/error/failures.dart';
import 'package:flutter_base/src/core/network/http_method.dart';
import 'package:flutter_base/src/core/state/paginated/lookup_remote_source.dart';
import 'package:flutter_base/src/core/storage/cached.dart';
import 'package:flutter_base/src/core/storage/local_cache.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemoryCache implements LocalCache {
  final values = <String, Cached<Object?>>{};

  @override
  int get revision => 0;
  @override
  Future<Cached<Object?>?> read(String key) async => values[key];
  @override
  Future<void> write(String key, Object? json) async =>
      values[key] = Cached(json, DateTime.now());
  @override
  Future<void> update(String key, Object? Function(Object?) change) async {}
  @override
  Future<void> remove(String key) async => values.remove(key);
  @override
  Future<void> clear() async => values.clear();
}

class _Source extends LookupRemoteSource {
  _Source(super.cache);
  int calls = 0;

  @override
  Future<Either<Failure, T>> request<T>({
    required HttpMethod method,
    required String endpoint,
    required T Function(dynamic json) fromJson,
    Map<String, dynamic>? queryParameters,
    Object? body,
    Map<String, dynamic>? headers,
    bool skipAuth = false,
    bool asFormData = false,
    bool normalizeArabicDigits = true,
    String? cancelKey,
    bool? cancelPrevious,
    ResponseType? responseType,
  }) async {
    calls++;
    return Right(
      fromJson(<String, dynamic>{
        'data': ['Cairo'],
      }),
    );
  }
}

void main() {
  test('page 1 is stored and not requested again while fresh', () async {
    final source = _Source(_MemoryCache());
    Future<List<String>> open({bool force = false}) async {
      final result = await source
          .watchFirstPage<String>(
            endpoint: 'cities',
            forceRemote: force,
            itemsFromRoot: (data) => (data as List).cast<String>(),
          )
          .last;
      return result.fold((_) => const [], (page) => page.items);
    }

    expect(await open(), ['Cairo']);
    expect(await open(), ['Cairo']);
    expect(source.calls, 1);
    await open(force: true);
    expect(source.calls, 2);
  });
}
