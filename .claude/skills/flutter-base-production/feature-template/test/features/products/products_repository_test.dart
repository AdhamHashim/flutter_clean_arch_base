import 'package:dartz/dartz.dart';
import 'package:flutter_base/src/core/storage/cached.dart';
import 'package:flutter_base/src/core/storage/local_cache.dart';
import 'package:flutter_base/src/features/products/data/datasources/products_local_data_source_impl.dart';
import 'package:flutter_base/src/features/products/data/repositories/products_repository_impl.dart';
import 'package:flutter_base/src/features/products/domain/datasources/products_remote_data_source.dart';
import 'package:flutter_base/src/features/products/domain/entities/product_entity.dart';
import 'package:flutter_base/src/features/products/domain/enums/product_status.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Remote extends Mock implements ProductsRemoteDataSource {}

final class _MemoryCache implements LocalCache {
  final Map<String, Cached<Object?>> entries = {};

  @override
  int revision = 0;

  @override
  Future<Cached<Object?>?> read(String key) async => entries[key];

  @override
  Future<void> write(String key, Object? json) async =>
      entries[key] = Cached(json, DateTime.now());

  @override
  Future<void> update(String key, Object? Function(Object?) change) async {
    revision++;
    final entry = entries[key];
    if (entry != null) {
      entries[key] = Cached(change(entry.data), entry.savedAt);
    }
  }

  @override
  Future<void> remove(String key) async {
    revision++;
    entries.remove(key);
  }

  @override
  Future<void> clear() async {
    revision++;
    entries.clear();
  }
}

const _product = ProductEntity(
  id: 7,
  name: 'p7',
  description: 'd',
  price: 10,
  status: ProductStatus.draft,
);

void main() {
  late _Remote remote;
  late ProductsRepositoryImpl repository;

  setUp(() {
    remote = _Remote();
    repository = ProductsRepositoryImpl(
      remote,
      ProductsLocalDataSourceImpl(_MemoryCache()),
    );
    when(
      () => remote.getProducts(
        page: any(named: 'page'),
        search: any(named: 'search'),
      ),
    ).thenAnswer((_) async => const Right([_product]));
  });

  Future<List<ProductEntity>> list() async =>
      (await repository.watchProducts().last).getOrElse(() => const []);

  test('the second visit reads the device instead of the server', () async {
    expect(await list(), [_product]);
    expect(await list(), [_product]);

    verify(() => remote.getProducts()).called(1);
  });

  test('searches are never served from the device', () async {
    await repository.watchProducts(search: 'p7').last;
    await repository.watchProducts(search: 'p7').last;

    verify(() => remote.getProducts(search: 'p7')).called(2);
  });

  test('a successful delete also leaves the stored list', () async {
    await list();
    when(() => remote.deleteProduct(7)).thenAnswer((_) async => Right(unit));

    await repository.deleteProduct(7);

    expect(await list(), isEmpty);
  });
}
